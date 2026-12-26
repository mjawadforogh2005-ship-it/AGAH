import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';

import '../../core/storage/backup_cipher.dart';
import 'native_files.dart'
    if (dart.library.js_interop) 'web_files.dart'
    as platform;

const backupTypes = [
  XTypeGroup(label: 'AGAH', extensions: ['agah']),
];

class BackupFiles {
  const BackupFiles();
  Future<Uint8List?> pick() async {
    if (platform.useDocuments) return platform.openDocument();
    final file = await openFile(acceptedTypeGroups: backupTypes);
    if (file == null) return null;
    if (await file.length() > backupLimit) throw BackupProblem.limit;
    final bytes = await file.readAsBytes();
    if (bytes.length > backupLimit) throw BackupProblem.limit;
    return bytes;
  }

  Future<bool> save(String name, Uint8List bytes) => platform.save(name, bytes);
}
