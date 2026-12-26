import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/helpers.dart' show constantTimeBytesEquality;
import 'package:flutter/foundation.dart' show compute;

import 'database.dart';

String asciiPin(String input) => input.replaceAllMapped(
  RegExp('[۰-۹٠-٩]'),
  (m) => (m[0]!.codeUnitAt(0) & 15).toString(),
);

bool validPin(String input) =>
    RegExp(r'^[0-9]{4}$').hasMatch(asciiPin(input)) && input.length == 4;

typedef DerivePin = Future<Uint8List> Function(String, Uint8List);

Future<Uint8List> _derive((String, Uint8List) request) async {
  final secret = SecretKey(utf8.encode(request.$1));
  try {
    final key = await Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: 600000,
      bits: 256,
    ).deriveKey(secretKey: secret, nonce: request.$2);
    try {
      return Uint8List.fromList(await key.extractBytes());
    } finally {
      key.destroy();
    }
  } finally {
    secret.destroy();
  }
}

Future<Uint8List> deriveDevicePin(String code, Uint8List salt) =>
    compute(_derive, (code, salt));

/// Device-local screen lock, separate from the encrypted backup passphrase.
/// The verifier is deliberately excluded from BackupStore's allowlist.
class PinVault {
  PinVault(this.db, {this.derive = deriveDevicePin, DateTime Function()? now})
    : now = now ?? DateTime.now;
  final AgahDatabase db;
  final DerivePin derive;
  final DateTime Function() now;
  Future<void> _install() => db.customStatement(
    '''CREATE TABLE IF NOT EXISTS local_pin_v1(
    id INTEGER PRIMARY KEY CHECK(id=1),salt TEXT NOT NULL,verifier TEXT NOT NULL,
    attempts INTEGER NOT NULL DEFAULT 0, until_ms INTEGER NOT NULL DEFAULT 0)''',
  );
  Future<Map<String, dynamic>?> _row() async {
    await _install();
    return (await db
            .customSelect('SELECT * FROM local_pin_v1 WHERE id=1')
            .getSingleOrNull())
        ?.data;
  }

  Future<bool> exists() async => (await _row()) != null;
  int _remaining(Map<String, dynamic> row) => max(
    0,
    ((row['until_ms'] as int) - now().millisecondsSinceEpoch + 999) ~/ 1000,
  );
  Future<int> remaining() async {
    final r = await _row();
    if (r == null) throw StateError('Missing device lock');
    return _remaining(r);
  }

  Future<(String, String)> _credentials(String code) async {
    if (!validPin(code)) throw const FormatException('Four digits required');
    final rng = Random.secure();
    final salt = Uint8List.fromList(List.generate(16, (_) => rng.nextInt(256)));
    final verification = await derive(asciiPin(code), salt);
    return (base64Encode(salt), base64Encode(verification));
  }

  Future<void> enroll(
    String code, {
    Future<void> Function()? saveProfile,
  }) async {
    final pair = await _credentials(code);
    await db.transaction(() async {
      await _install();
      // Never replace credentials during profile creation or migration.
      await db.customStatement(
        'INSERT INTO local_pin_v1(id,salt,verifier) VALUES(1,?,?)',
        [pair.$1, pair.$2],
      );
      if (saveProfile != null) await saveProfile();
    });
  }

  Future<bool> verify(String code, {String? replaceWith}) async {
    final before = await _row();
    if (before == null) throw StateError('Missing device lock');
    if (!validPin(code) || _remaining(before) > 0) return false;
    final candidate = await derive(
      asciiPin(code),
      base64Decode(before['salt'] as String),
    );
    final ok = constantTimeBytesEquality.equals(
      candidate,
      base64Decode(before['verifier'] as String),
    );
    final next = (ok && replaceWith != null)
        ? await _credentials(replaceWith)
        : null;
    return db.transaction(() async {
      final current = await _row();
      if (current == null ||
          current['salt'] != before['salt'] ||
          _remaining(current) > 0) {
        return false;
      }
      if (!ok) {
        final n = (current['attempts'] as int) + 1;
        // Persist waiting time across restarts, without deleting user data.
        final wait = n < 5 ? 0 : min(900, 30 << min(5, n - 5));
        await db.customStatement(
          'UPDATE local_pin_v1 SET attempts=?,until_ms=? WHERE id=1',
          [n, wait == 0 ? 0 : now().millisecondsSinceEpoch + wait * 1000],
        );
        return false;
      }
      if (next != null) {
        await db.customStatement(
          'UPDATE local_pin_v1 SET salt=?,verifier=? WHERE id=1',
          [next.$1, next.$2],
        );
      }
      await db.customStatement(
        'UPDATE local_pin_v1 SET attempts=0,until_ms=0 WHERE id=1',
      );
      return true;
    });
  }
}
