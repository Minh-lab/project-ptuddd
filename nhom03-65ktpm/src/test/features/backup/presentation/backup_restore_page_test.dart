import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_note/features/backup/domain/entities/backup_data.dart';
import 'package:smart_note/features/backup/domain/repositories/backup_repository.dart';
import 'package:smart_note/features/backup/domain/services/backup_file_gateway.dart';
import 'package:smart_note/features/backup/presentation/pages/backup_restore_page.dart';

void main() {
  testWidgets('huỷ chọn nơi lưu không báo backup thành công', (
    WidgetTester tester,
  ) async {
    final repository = _FakeBackupRepository();
    final gateway = _FakeBackupFileGateway()..saveResult = null;
    await tester.pumpWidget(
      MaterialApp(
        home: BackupRestorePage(repository: repository, fileGateway: gateway),
      ),
    );

    await tester.tap(find.text('Sao lưu dữ liệu'));
    await tester.pumpAndSettle();

    expect(find.text('Đã huỷ lưu tệp sao lưu.'), findsOneWidget);
    expect(find.textContaining('Đã lưu bản sao lưu:'), findsNothing);
  });

  testWidgets('hủy xác nhận thì không bắt đầu restore', (
    WidgetTester tester,
  ) async {
    final repository = _FakeBackupRepository();
    final gateway = _FakeBackupFileGateway()
      ..pickedBytes = Uint8List.fromList(<int>[1, 2, 3]);
    await tester.pumpWidget(
      MaterialApp(
        home: BackupRestorePage(repository: repository, fileGateway: gateway),
      ),
    );

    await tester.tap(find.text('Khôi phục từ tệp ZIP'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Khôi phục dữ liệu?'), findsOneWidget);
    await tester.tap(find.text('Huỷ'));
    await tester.pumpAndSettle();

    expect(repository.inspectCalls, 1);
    expect(repository.restoreCalls, 0);
  });

  testWidgets('bản ghi xung đột được báo chưa hoàn tất, không báo thành công', (
    WidgetTester tester,
  ) async {
    final repository = _FakeBackupRepository()
      ..restoreResult = const BackupRestoreResult(
        insertedSubjects: 1,
        insertedRemoteNotes: 2,
        insertedLocalNotes: 1,
        insertedAttachments: 1,
        skippedExisting: 1,
      );
    final gateway = _FakeBackupFileGateway()
      ..pickedBytes = Uint8List.fromList(<int>[1, 2, 3]);
    await tester.pumpWidget(
      MaterialApp(
        home: BackupRestorePage(repository: repository, fileGateway: gateway),
      ),
    );

    await tester.tap(find.text('Khôi phục từ tệp ZIP'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Khôi phục'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Khôi phục chưa hoàn tất.'), findsOneWidget);
    expect(find.textContaining('Khôi phục thành công.'), findsNothing);
  });
}

class _FakeBackupRepository implements BackupRepository {
  int inspectCalls = 0;
  int restoreCalls = 0;
  BackupRestoreResult restoreResult = const BackupRestoreResult(
    insertedSubjects: 0,
    insertedRemoteNotes: 0,
    insertedLocalNotes: 0,
    insertedAttachments: 0,
    skippedExisting: 0,
  );

  @override
  Future<BackupExport> createBackup() async => BackupExport(
    bytes: Uint8List.fromList(<int>[1]),
    preview: const BackupPreview(
      subjectCount: 0,
      remoteNoteCount: 0,
      localNoteCount: 0,
      attachmentCount: 0,
    ),
  );

  @override
  Future<BackupPreview> inspectBackup(Uint8List bytes) async {
    inspectCalls++;
    return const BackupPreview(
      subjectCount: 1,
      remoteNoteCount: 2,
      localNoteCount: 0,
      attachmentCount: 1,
    );
  }

  @override
  Future<BackupRestoreResult> restoreBackup(Uint8List bytes) async {
    restoreCalls++;
    return restoreResult;
  }
}

class _FakeBackupFileGateway implements BackupFileGateway {
  Uri? saveResult = Uri.parse('file:///backup.zip');
  Uint8List? pickedBytes;

  @override
  Future<Uint8List?> pickBackup() async => pickedBytes;

  @override
  Future<Uri?> saveBackup(Uint8List bytes) async => saveResult;
}
