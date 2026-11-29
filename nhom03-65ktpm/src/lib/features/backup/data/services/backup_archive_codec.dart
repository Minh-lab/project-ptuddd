import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../../domain/entities/backup_data.dart';

class BackupArchiveCodec {
  const BackupArchiveCodec._();

  static const int formatVersion = 1;
  static const int maxArchiveBytes = 100 * 1024 * 1024;
  static const int maxArchiveEntries = 10001;

  static Uint8List encode(BackupSnapshot snapshot) {
    _validateSnapshot(snapshot);
    if (snapshot.attachments.length + 1 > maxArchiveEntries) {
      throw const FormatException('Bản sao lưu có quá nhiều mục.');
    }
    final archive = Archive();
    final manifest = <String, Object?>{
      'formatVersion': formatVersion,
      'userId': snapshot.userId,
      'exportedAt': snapshot.exportedAt.toUtc().toIso8601String(),
      'subjects': snapshot.subjects.map(_subjectToJson).toList(),
      'remoteNotes': snapshot.remoteNotes.map(_noteToJson).toList(),
      'localNotes': snapshot.localNotes.map(_noteToJson).toList(),
      'attachments': snapshot.attachments.map((attachment) {
        final fileName = 'attachments/${attachment.id}.bin';
        archive.addFile(
          ArchiveFile(fileName, attachment.bytes.length, attachment.bytes),
        );
        return <String, Object?>{
          'id': attachment.id,
          'noteId': attachment.noteId,
          'pageOrder': attachment.pageOrder,
          'createdAt': attachment.createdAt.toUtc().toIso8601String(),
          'fileExtension': attachment.fileExtension,
          'ocrText': attachment.ocrText,
          'file': fileName,
        };
      }).toList(),
    };
    final manifestBytes = utf8.encode(jsonEncode(manifest));
    final uncompressedBytes =
        manifestBytes.length +
        snapshot.attachments.fold<int>(
          0,
          (int total, BackupAttachment attachment) =>
              total + attachment.bytes.length,
        );
    if (uncompressedBytes > maxArchiveBytes) {
      throw const FormatException(
        'Dung lượng bản sao lưu vượt quá giới hạn 100 MB.',
      );
    }
    archive.addFile(
      ArchiveFile('manifest.json', manifestBytes.length, manifestBytes),
    );
    final bytes = ZipEncoder().encode(archive);
    if (bytes.length > maxArchiveBytes) {
      throw const FormatException(
        'Tệp sao lưu vượt quá giới hạn 100 MB. Hãy sao lưu ít dữ liệu hơn.',
      );
    }
    return Uint8List.fromList(bytes);
  }

  static Uint8List encodeInWorker(BackupSnapshot snapshot) => encode(snapshot);
  static BackupSnapshot decodeInWorker(Uint8List bytes) => decode(bytes);

  static BackupSnapshot decode(Uint8List bytes) {
    if (bytes.isEmpty || bytes.length > maxArchiveBytes) {
      throw const FormatException('Tệp sao lưu rỗng hoặc vượt quá 100 MB.');
    }

    _validateZipDirectory(bytes);
    final archive = ZipDecoder().decodeBytes(bytes);
    if (archive.files.length > maxArchiveEntries) {
      throw const FormatException('Tệp sao lưu chứa quá nhiều mục.');
    }
    if (archive.files.fold<int>(
          0,
          (int total, ArchiveFile file) => total + file.size,
        ) >
        maxArchiveBytes) {
      throw const FormatException(
        'Dung lượng giải nén của bản sao lưu vượt quá 100 MB.',
      );
    }

    final manifestFiles = archive.files
        .where((ArchiveFile file) => file.name == 'manifest.json')
        .toList();
    if (manifestFiles.length != 1 || !manifestFiles.single.isFile) {
      throw const FormatException('Tệp sao lưu thiếu manifest hợp lệ.');
    }

    final manifest = _decodeJsonMap(_fileBytes(manifestFiles.single));
    if (_requiredInt(manifest, 'formatVersion') != formatVersion) {
      throw const FormatException(
        'Phiên bản tệp sao lưu không được ứng dụng này hỗ trợ.',
      );
    }

    final attachmentsJson = _requiredList(manifest, 'attachments');
    final attachments = <BackupAttachment>[];
    final expectedNames = <String>{'manifest.json'};
    for (final value in attachmentsJson) {
      final row = _asMap(value, 'tệp đính kèm');
      final id = _requiredString(row, 'id');
      final fileName = _requiredString(row, 'file');
      final expectedName = 'attachments/$id.bin';
      if (fileName != expectedName || !expectedNames.add(fileName)) {
        throw const FormatException('Đường dẫn tệp đính kèm không hợp lệ.');
      }
      final matches = archive.files
          .where((ArchiveFile file) => file.name == fileName)
          .toList();
      if (matches.length != 1 || !matches.single.isFile) {
        throw FormatException('Thiếu nội dung tệp đính kèm "$id".');
      }
      attachments.add(
        BackupAttachment(
          id: id,
          noteId: _requiredString(row, 'noteId'),
          pageOrder: _requiredInt(row, 'pageOrder'),
          createdAt: _requiredDateTime(row, 'createdAt'),
          fileExtension: _validatedExtension(
            _requiredString(row, 'fileExtension'),
          ),
          bytes: _fileBytes(matches.single),
          ocrText: _optionalString(row, 'ocrText'),
        ),
      );
    }
    if (archive.files.any(
      (ArchiveFile file) => !expectedNames.contains(file.name),
    )) {
      throw const FormatException('Tệp sao lưu chứa mục không được hỗ trợ.');
    }

    final snapshot = BackupSnapshot(
      userId: _requiredString(manifest, 'userId'),
      exportedAt: _requiredDateTime(manifest, 'exportedAt'),
      subjects: _requiredList(
        manifest,
        'subjects',
      ).map((Object? row) => _subjectFromJson(_asMap(row, 'môn học'))).toList(),
      remoteNotes: _requiredList(
        manifest,
        'remoteNotes',
      ).map((Object? row) => _noteFromJson(_asMap(row, 'ghi chú'))).toList(),
      localNotes: _requiredList(manifest, 'localNotes')
          .map((Object? row) => _noteFromJson(_asMap(row, 'ghi chú local')))
          .toList(),
      attachments: attachments,
    );
    _validateSnapshot(snapshot);
    return snapshot;
  }

  static BackupPreview preview(BackupSnapshot snapshot) => BackupPreview(
    subjectCount: snapshot.subjects.length,
    remoteNoteCount: snapshot.remoteNotes.length,
    localNoteCount: snapshot.localNotes.length,
    attachmentCount: snapshot.attachments.length,
  );

  static Map<String, Object?> _subjectToJson(BackupSubject subject) =>
      <String, Object?>{
        'id': subject.id,
        'name': subject.name,
        'color': subject.color,
        'createdAt': subject.createdAt.toUtc().toIso8601String(),
        'updatedAt': subject.updatedAt.toUtc().toIso8601String(),
        'deletedAt': subject.deletedAt?.toUtc().toIso8601String(),
      };

  static BackupSubject _subjectFromJson(Map<String, Object?> row) =>
      BackupSubject(
        id: _requiredString(row, 'id'),
        name: _requiredText(row, 'name'),
        color: _optionalString(row, 'color'),
        createdAt: _requiredDateTime(row, 'createdAt'),
        updatedAt: _requiredDateTime(row, 'updatedAt'),
        deletedAt: _optionalDateTime(row, 'deletedAt'),
      );

  static Map<String, Object?> _noteToJson(BackupNote note) => <String, Object?>{
    'id': note.id,
    'title': note.title,
    'content': note.content,
    'kind': note.kind,
    'subjectId': note.subjectId,
    'tags': note.tags,
    'createdAt': note.createdAt.toUtc().toIso8601String(),
    'updatedAt': note.updatedAt.toUtc().toIso8601String(),
    'deletedAt': note.deletedAt?.toUtc().toIso8601String(),
  };

  static BackupNote _noteFromJson(Map<String, Object?> row) {
    final rawTags = _requiredList(row, 'tags');
    if (rawTags.any((Object? tag) => tag is! String)) {
      throw const FormatException('Tệp sao lưu có tag không hợp lệ.');
    }
    return BackupNote(
      id: _requiredString(row, 'id'),
      title: _requiredText(row, 'title'),
      content: _requiredText(row, 'content'),
      kind: _requiredString(row, 'kind'),
      subjectId: _optionalString(row, 'subjectId'),
      tags: rawTags.cast<String>(),
      createdAt: _requiredDateTime(row, 'createdAt'),
      updatedAt: _requiredDateTime(row, 'updatedAt'),
      deletedAt: _optionalDateTime(row, 'deletedAt'),
    );
  }

  static Map<String, Object?> _decodeJsonMap(Uint8List bytes) {
    final value = jsonDecode(utf8.decode(bytes));
    return _asMap(value, 'manifest');
  }

  static Map<String, Object?> _asMap(Object? value, String label) {
    if (value is Map<String, dynamic>) {
      return value.map((String key, dynamic value) => MapEntry(key, value));
    }
    throw FormatException('Tệp sao lưu có $label không hợp lệ.');
  }

  static List<Object?> _requiredList(Map<String, Object?> row, String name) {
    final value = row[name];
    if (value is List<Object?>) return value;
    throw FormatException('Tệp sao lưu thiếu danh sách "$name".');
  }

  static String _requiredString(Map<String, Object?> row, String name) {
    final value = row[name];
    if (value is String && value.isNotEmpty) return value;
    throw FormatException('Tệp sao lưu thiếu trường "$name".');
  }

  static String _requiredText(Map<String, Object?> row, String name) {
    final value = row[name];
    if (value is String) return value;
    throw FormatException('Tệp sao lưu thiếu trường "$name".');
  }

  static String? _optionalString(Map<String, Object?> row, String name) {
    final value = row[name];
    if (value == null || value is String) return value as String?;
    throw FormatException('Tệp sao lưu có trường "$name" không hợp lệ.');
  }

  static int _requiredInt(Map<String, Object?> row, String name) {
    final value = row[name];
    if (value is int) return value;
    throw FormatException('Tệp sao lưu có trường "$name" không hợp lệ.');
  }

  static DateTime _requiredDateTime(Map<String, Object?> row, String name) {
    final value = row[name];
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed;
    }
    throw FormatException('Tệp sao lưu có thời gian "$name" không hợp lệ.');
  }

  static DateTime? _optionalDateTime(Map<String, Object?> row, String name) {
    final value = row[name];
    if (value == null) return null;
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed;
    }
    throw FormatException('Tệp sao lưu có thời gian "$name" không hợp lệ.');
  }

  static Uint8List _fileBytes(ArchiveFile file) {
    return Uint8List.fromList(file.content);
  }

  static String _validatedExtension(String extension) {
    if (!RegExp(r'^\.[a-zA-Z0-9]{1,8}$').hasMatch(extension)) {
      throw const FormatException(
        'Tệp sao lưu có phần mở rộng đính kèm không hợp lệ.',
      );
    }
    return extension.toLowerCase();
  }

  static void _validateSnapshot(BackupSnapshot snapshot) {
    if (snapshot.userId.trim().isEmpty) {
      throw const FormatException('Tệp sao lưu thiếu mã tài khoản Supabase.');
    }
    if (snapshot.subjects.length > 10000 ||
        snapshot.remoteNotes.length > 100000 ||
        snapshot.localNotes.length > 100000 ||
        snapshot.attachments.length > 10000) {
      throw const FormatException('Tệp sao lưu chứa quá nhiều dữ liệu.');
    }
    final subjectIds = <String>{};
    for (final subject in snapshot.subjects) {
      if (!_isUuid(subject.id) || !subjectIds.add(subject.id)) {
        throw const FormatException(
          'Tệp sao lưu có môn học trùng hoặc sai ID.',
        );
      }
    }

    final remoteIds = <String>{};
    for (final note in snapshot.remoteNotes) {
      if (!_isUuid(note.id) || !remoteIds.add(note.id)) {
        throw const FormatException('Tệp sao lưu có ghi chú remote sai ID.');
      }
      if (note.kind != 'note' && note.kind != 'diary') {
        throw const FormatException(
          'Tệp sao lưu có loại ghi chú không hợp lệ.',
        );
      }
      if (note.subjectId != null && !subjectIds.contains(note.subjectId)) {
        throw const FormatException('Tệp sao lưu có môn học liên kết sai.');
      }
    }

    final localIds = <String>{};
    for (final note in snapshot.localNotes) {
      if (note.id.trim().isEmpty || !localIds.add(note.id)) {
        throw const FormatException('Tệp sao lưu có ghi chú local sai ID.');
      }
      if (note.kind != 'note' && note.kind != 'diary') {
        throw const FormatException(
          'Tệp sao lưu có loại ghi chú không hợp lệ.',
        );
      }
    }

    final attachmentIds = <String>{};
    for (final attachment in snapshot.attachments) {
      if (!_isUuid(attachment.id) ||
          !attachmentIds.add(attachment.id) ||
          !remoteIds.contains(attachment.noteId) ||
          attachment.pageOrder < 0) {
        throw const FormatException(
          'Tệp sao lưu có tệp đính kèm không hợp lệ.',
        );
      }
      _validatedExtension(attachment.fileExtension);
    }
  }

  static bool _isUuid(String value) => RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
  ).hasMatch(value);

  static void _validateZipDirectory(Uint8List bytes) {
    if (bytes.length < 22) {
      throw const FormatException('Cấu trúc ZIP không hợp lệ.');
    }
    final data = ByteData.sublistView(bytes);
    final searchStart = bytes.length - 22;
    final searchEnd = (bytes.length - 65557).clamp(0, searchStart);
    var endOffset = -1;
    for (var offset = searchStart; offset >= searchEnd; offset--) {
      if (data.getUint32(offset, Endian.little) == 0x06054b50) {
        endOffset = offset;
        break;
      }
    }
    if (endOffset < 0 ||
        endOffset + 22 > bytes.length ||
        endOffset + 22 + data.getUint16(endOffset + 20, Endian.little) !=
            bytes.length) {
      throw const FormatException('Cấu trúc ZIP không hợp lệ.');
    }

    final diskNumber = data.getUint16(endOffset + 4, Endian.little);
    final centralDisk = data.getUint16(endOffset + 6, Endian.little);
    final diskEntryCount = data.getUint16(endOffset + 8, Endian.little);
    final entryCount = data.getUint16(endOffset + 10, Endian.little);
    final centralSize = data.getUint32(endOffset + 12, Endian.little);
    final centralOffset = data.getUint32(endOffset + 16, Endian.little);
    if (diskNumber != 0 ||
        centralDisk != 0 ||
        diskEntryCount != entryCount ||
        entryCount == 0 ||
        entryCount > maxArchiveEntries ||
        entryCount == 0xffff ||
        centralSize == 0xffffffff ||
        centralOffset == 0xffffffff ||
        centralOffset + centralSize > endOffset) {
      throw const FormatException(
        'Tệp ZIP đa phần hoặc vượt quá giới hạn không được hỗ trợ.',
      );
    }

    var cursor = centralOffset;
    var totalUncompressedBytes = 0;
    final names = <String>{};
    for (var index = 0; index < entryCount; index++) {
      if (cursor + 46 > bytes.length ||
          data.getUint32(cursor, Endian.little) != 0x02014b50) {
        throw const FormatException('Danh mục tệp ZIP không hợp lệ.');
      }
      final flags = data.getUint16(cursor + 8, Endian.little);
      final compression = data.getUint16(cursor + 10, Endian.little);
      final compressedSize = data.getUint32(cursor + 20, Endian.little);
      final uncompressedSize = data.getUint32(cursor + 24, Endian.little);
      final nameLength = data.getUint16(cursor + 28, Endian.little);
      final extraLength = data.getUint16(cursor + 30, Endian.little);
      final commentLength = data.getUint16(cursor + 32, Endian.little);
      final diskStart = data.getUint16(cursor + 34, Endian.little);
      final localOffset = data.getUint32(cursor + 42, Endian.little);
      final recordEnd = cursor + 46 + nameLength + extraLength + commentLength;
      if (recordEnd > bytes.length ||
          (flags & 0x1) != 0 ||
          (compression != 0 && compression != 8) ||
          diskStart != 0 ||
          compressedSize == 0xffffffff ||
          uncompressedSize == 0xffffffff ||
          localOffset == 0xffffffff ||
          localOffset + 30 > bytes.length) {
        throw const FormatException('Một mục trong tệp ZIP không hợp lệ.');
      }
      totalUncompressedBytes += uncompressedSize;
      if (totalUncompressedBytes > maxArchiveBytes) {
        throw const FormatException(
          'Dung lượng giải nén của bản sao lưu vượt quá 100 MB.',
        );
      }

      final nameBytes = bytes.sublist(cursor + 46, cursor + 46 + nameLength);
      final name = utf8.decode(nameBytes, allowMalformed: false);
      if (name.contains('\\') ||
          name.startsWith('/') ||
          name.split('/').any((String part) => part == '..') ||
          !names.add(name) ||
          (name != 'manifest.json' &&
              !RegExp(r'^attachments/[0-9a-fA-F-]{36}\.bin$').hasMatch(name))) {
        throw const FormatException('Đường dẫn tệp trong ZIP không hợp lệ.');
      }

      final localNameLength = data.getUint16(localOffset + 26, Endian.little);
      final localExtraLength = data.getUint16(localOffset + 28, Endian.little);
      final dataStart = localOffset + 30 + localNameLength + localExtraLength;
      if (data.getUint32(localOffset, Endian.little) != 0x04034b50 ||
          dataStart + compressedSize > bytes.length) {
        throw const FormatException('Nội dung mục trong ZIP không hợp lệ.');
      }
      final localName = utf8.decode(
        bytes.sublist(localOffset + 30, localOffset + 30 + localNameLength),
        allowMalformed: false,
      );
      if (localName != name) {
        throw const FormatException('Tên mục ZIP không khớp danh mục.');
      }
      cursor = recordEnd;
    }
    if (cursor != centralOffset + centralSize ||
        !names.contains('manifest.json')) {
      throw const FormatException('Danh mục ZIP không đầy đủ.');
    }
  }
}
