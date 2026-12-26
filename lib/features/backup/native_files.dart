import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart' show MethodChannel, PlatformException;

import '../../core/storage/backup_cipher.dart';
import 'files.dart' show backupTypes;

const _channel = MethodChannel('com.agah.agah/documents');
bool get useDocuments => Platform.isAndroid;

// Backups are encrypted. CSV is explicitly requested and unencrypted.
// The Android host requires this private temporary filename for both formats.
Future<T> _document<T>(Future<T> Function(File) run) async {
  final root = await _channel.invokeMethod<String>('cache');
  final directory = await Directory(root!).createTemp('agah-');
  try {
    return await run(File('${directory.path}/transfer.agah'));
  } on PlatformException catch (e) {
    if (e.code == 'limit') throw BackupProblem.limit;
    rethrow;
  } finally {
    await directory.delete(recursive: true);
  }
}

Future<Uint8List?> openDocument() => _document<Uint8List?>((file) async {
  final success = await _channel.invokeMethod<bool>('read', {
    'path': file.path,
    'limit': backupLimit,
  });
  if (success != true) return null;
  if (await file.length() > backupLimit) throw BackupProblem.limit;
  return file.readAsBytes();
});

Future<bool> save(String name, Uint8List bytes) async {
  if (useDocuments) {
    return _document<bool>((file) async {
      await file.writeAsBytes(bytes, flush: true);
      return await _channel.invokeMethod<bool>('save', {
            'path': file.path,
            'name': name,
          }) ==
          true;
    });
  }
  final location = await getSaveLocation(
    suggestedName: name,
    acceptedTypeGroups: name.endsWith(".csv")
        ? const [
            XTypeGroup(label: "CSV", extensions: ["csv"]),
          ]
        : backupTypes,
  );
  if (location == null) return false;
  await File(location.path).writeAsBytes(bytes, flush: true);
  return true;
}
