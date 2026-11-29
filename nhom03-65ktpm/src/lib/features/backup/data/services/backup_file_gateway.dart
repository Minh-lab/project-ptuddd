import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../../domain/services/backup_file_gateway.dart';
import 'backup_archive_codec.dart';

class FilePickerBackupFileGateway implements BackupFileGateway {
  @override
  Future<Uri?> saveBackup(Uint8List bytes) {
    return FilePicker.saveFile(
      fileName: 'SmartNote_backup_${DateTime.now().millisecondsSinceEpoch}.zip',
      bytes: bytes,
      mimeType: 'application/zip',
      dialogTitle: 'Lưu bản sao lưu SmartNote',
    );
  }

  @override
  Future<Uint8List?> pickBackup() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const <String>['zip'],
      dialogTitle: 'Chọn bản sao lưu SmartNote',
    );
    if (file == null) return null;
    if (!file.name.toLowerCase().endsWith('.zip')) {
      throw const FormatException('Vui lòng chọn tệp ZIP SmartNote.');
    }
    final length = await file.length();
    if (length == null || length > BackupArchiveCodec.maxArchiveBytes) {
      throw const FormatException('Tệp sao lưu vượt quá giới hạn 100 MB.');
    }
    final bytes = await file.readAsBytes();
    if (bytes.length > BackupArchiveCodec.maxArchiveBytes) {
      throw const FormatException('Tệp sao lưu vượt quá giới hạn 100 MB.');
    }
    return bytes;
  }
}
