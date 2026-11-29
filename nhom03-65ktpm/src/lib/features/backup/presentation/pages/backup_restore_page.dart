import 'package:flutter/material.dart';

import '../../../../core/error/failure.dart';
import '../../domain/services/backup_file_gateway.dart';
import '../../domain/entities/backup_data.dart';
import '../../domain/repositories/backup_repository.dart';

class BackupRestorePage extends StatefulWidget {
  const BackupRestorePage({
    required this.repository,
    required this.fileGateway,
    super.key,
  });

  final BackupRepository repository;
  final BackupFileGateway fileGateway;

  @override
  State<BackupRestorePage> createState() => _BackupRestorePageState();
}

class _BackupRestorePageState extends State<BackupRestorePage> {
  bool _busy = false;

  Future<void> _createBackup() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final backup = await widget.repository.createBackup();
      final destination = await widget.fileGateway.saveBackup(backup.bytes);
      if (!mounted) return;
      if (destination == null) {
        _showMessage('Đã huỷ lưu tệp sao lưu.');
        return;
      }
      _showMessage(
        'Đã lưu bản sao lưu: ${backup.preview.remoteNoteCount} ghi chú từ Supabase, '
        '${backup.preview.localNoteCount} ghi chú trong bộ nhớ máy, '
        '${backup.preview.subjectCount} môn học và '
        '${backup.preview.attachmentCount} tệp đính kèm. Tệp: $destination',
      );
    } on Failure catch (error) {
      if (mounted) _showMessage(error.message);
    } on FormatException catch (error) {
      if (mounted) _showMessage(error.message);
    } on Object {
      if (mounted) {
        _showMessage('Không thể tạo tệp sao lưu. Hãy thử lại.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreBackup() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await widget.fileGateway.pickBackup();
      if (!mounted || bytes == null) return;
      final preview = await widget.repository.inspectBackup(bytes);
      if (!mounted) return;
      if (preview.totalCount == 0) {
        _showMessage('Bản sao lưu không có dữ liệu để khôi phục.');
        return;
      }

      final confirmed = await _confirmRestore(preview);
      if (!mounted || confirmed != true) return;

      final result = await widget.repository.restoreBackup(bytes);
      if (!mounted) return;
      final details =
          'Đã thêm ${result.insertedRemoteNotes} ghi chú, '
          '${result.insertedSubjects} môn học và '
          '${result.insertedAttachments} tệp trên Supabase; '
          '${result.insertedLocalNotes} ghi chú mới vào cache thiết bị.';
      if (result.isComplete) {
        _showMessage('Khôi phục thành công. $details');
      } else {
        _showMessage(
          'Khôi phục chưa hoàn tất. $details '
          '${result.skippedExisting} bản ghi trùng ID được giữ nguyên, không ghi đè.',
        );
      }
    } on Failure catch (error) {
      if (mounted) _showMessage(error.message);
    } on FormatException catch (error) {
      if (mounted) _showMessage(error.message);
    } on Object {
      if (mounted) {
        _showMessage('Không thể khôi phục tệp sao lưu. Hãy thử lại.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool?> _confirmRestore(BackupPreview preview) {
    return showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Khôi phục dữ liệu?'),
        content: Text(
          'Tệp có ${preview.remoteNoteCount + preview.localNoteCount} ghi chú, '
          '${preview.subjectCount} môn học và ${preview.attachmentCount} tệp đính kèm.\n\n'
          'Dữ liệu thiếu sẽ được thêm vào tài khoản hiện tại. '
          'Bản ghi trùng ID sẽ được giữ nguyên, không ghi đè. '
          'Chỉ có thể khôi phục bản sao lưu của tài khoản đang đăng nhập.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Khôi phục'),
          ),
        ],
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sao lưu và khôi phục')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text(
            'Tệp sao lưu được lưu riêng trên thiết bị hoặc vị trí bạn chọn. '
            'Hãy giữ tệp ZIP này an toàn để có thể khôi phục sau này.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _busy ? null : _createBackup,
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.backup_outlined),
            label: const Text('Sao lưu dữ liệu'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _restoreBackup,
            icon: const Icon(Icons.settings_backup_restore),
            label: const Text('Khôi phục từ tệp ZIP'),
          ),
          if (_busy) ...<Widget>[
            const SizedBox(height: 20),
            const LinearProgressIndicator(),
            const SizedBox(height: 8),
            const Text(
              'Đang xử lý dữ liệu. Vui lòng không đóng ứng dụng.',
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
