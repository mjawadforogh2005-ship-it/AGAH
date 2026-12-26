import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart' show compute, listEquals;

enum BackupProblem { invalid, version, locked, limit, password, stale, empty }

const backupLimit = 128 * 1024 * 1024;
const backupOverhead = 52;
const passwordMinimum = 10;
const passwordMaximum = 128;

bool validPassphrase(String s) =>
    s.trim().runes.length >= passwordMinimum &&
    s.runes.length <= passwordMaximum &&
    !s.contains(RegExp(r'[\r\n]'));

// Version 1: signature + version (8), salt (16), IV (12), encrypted
// snapshot, authentication tag (16). Authenticate all 36 header bytes.
// No profile, timestamp or counts are exposed in the header.
const _prefix = [65, 71, 65, 72, 66, 75, 80, 1];

void checkHeader(Uint8List input) {
  if (input.length > backupLimit) throw BackupProblem.limit;
  if (input.length <= backupOverhead ||
      !listEquals(input.sublist(0, 7), _prefix.sublist(0, 7))) {
    throw BackupProblem.invalid;
  }
  if (input[7] != _prefix[7]) throw BackupProblem.version;
}

Future<SecretKey> _derive(String pass, Uint8List header) async {
  final secret = SecretKey(utf8.encode(pass));
  try {
    return await Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: 600000,
      bits: 256,
    ).deriveKey(secretKey: secret, nonce: Uint8List.sublistView(header, 8, 24));
  } finally {
    secret.destroy();
  }
}

typedef _Job = (Uint8List, String);

Future<Uint8List> _seal(_Job job) async {
  final (data, pass) = job;
  final cipher = AesGcm.with256bits();
  final random = Random.secure();
  final header = Uint8List.fromList([
    ..._prefix,
    for (var i = 0; i < 16; i++) random.nextInt(256),
    ...cipher.newNonce(),
  ]);
  final key = await _derive(pass, header);
  try {
    final box = await cipher.encrypt(
      data,
      secretKey: key,
      nonce: header.sublist(24),
      aad: header,
    );
    return Uint8List(data.length + backupOverhead)
      ..setAll(0, header)
      ..setAll(36, box.cipherText)
      ..setAll(data.length + 36, box.mac.bytes);
  } finally {
    key.destroy();
  }
}

Future<Uint8List> _unseal(_Job job) async {
  final (data, pass) = job;
  final header = data.sublist(0, 36);
  final tag = data.length - 16;
  final box = SecretBox(
    Uint8List.sublistView(data, 36, tag),
    nonce: header.sublist(24),
    mac: Mac(data.sublist(tag)),
  );
  final key = await _derive(pass, header);
  try {
    final bytes = await AesGcm.with256bits().decrypt(
      box,
      secretKey: key,
      aad: header,
    );
    return bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
  } on SecretBoxAuthenticationError {
    throw BackupProblem.locked;
  } finally {
    key.destroy();
  }
}

Future<Uint8List> sealSnapshot(Uint8List data, String password) {
  if (!validPassphrase(password)) throw BackupProblem.password;
  if (data.length + backupOverhead > backupLimit) throw BackupProblem.limit;
  return compute(_seal, (data, password));
}

Future<Uint8List> unlockSnapshot(Uint8List data, String password) {
  checkHeader(data);
  if (password.isEmpty || password.runes.length > passwordMaximum) {
    throw BackupProblem.password;
  }
  return compute(_unseal, (data, password));
}
