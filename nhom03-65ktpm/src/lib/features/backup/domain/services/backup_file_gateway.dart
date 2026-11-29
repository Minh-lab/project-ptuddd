import 'dart:typed_data';

abstract interface class BackupFileGateway {
  Future<Uri?> saveBackup(Uint8List bytes);

  Future<Uint8List?> pickBackup();
}
