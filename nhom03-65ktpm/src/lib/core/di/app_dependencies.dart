import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/auth/domain/entities/app_user.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/backup/data/datasources/backup_auth_provider.dart';
import '../../features/backup/data/datasources/supabase_backup_data_source.dart';
import '../../features/backup/data/repositories/supabase_backup_repository.dart';
import '../../features/backup/data/services/backup_file_gateway.dart';
import '../../features/backup/domain/repositories/backup_repository.dart';
import '../../features/backup/domain/services/backup_file_gateway.dart';
import '../../features/notes/data/repositories/supabase_note_share_repository.dart';
import '../../features/notes/domain/repositories/note_share_repository.dart';
import '../../features/notes/data/datasources/remote/notes_remote_data_source.dart';
import '../../features/notes/data/datasources/remote/supabase_notes_remote_data_source.dart';
import '../../features/notes/data/repositories/note_repository_impl.dart';
import '../../features/notes/data/repositories/synced_note_repository.dart';
import '../../features/notes/domain/repositories/note_repository.dart';
import '../../features/reminders/data/datasources/local/local_reminder_notifications.dart';
import '../../features/reminders/data/datasources/local/reminder_notifications_data_source.dart';
import '../../features/reminders/data/repositories/reminder_repository_impl.dart';
import '../../features/reminders/domain/repositories/reminder_note_source.dart';
import '../../features/reminders/domain/repositories/reminder_repository.dart';
import '../../features/scan/data/repositories/ocr_repository_impl.dart';
import '../../features/scan/data/repositories/scan_repository_impl.dart';
import '../../features/scan/domain/repositories/ocr_note_saver.dart';
import '../../features/scan/domain/repositories/ocr_repository.dart';
import '../../features/scan/domain/repositories/scan_repository.dart';
import '../../features/stats/domain/repositories/study_activity_source.dart';
import '../../features/subjects/data/datasources/remote/supabase_subjects_remote_data_source.dart';
import '../../features/subjects/data/repositories/subject_repository_impl.dart';
import '../../features/subjects/domain/repositories/note_classification_repository.dart';
import '../../features/subjects/domain/repositories/subject_repository.dart';
import '../../features/summary/data/datasources/remote/ai_summary_remote_data_source.dart';
import '../../features/summary/data/repositories/summary_repository_impl.dart';
import '../../features/summary/data/repositories/saved_summary_repository_impl.dart';
import '../../features/summary/domain/repositories/saved_summary_repository.dart';
import '../../features/summary/domain/repositories/summary_repository.dart';
import '../database/app_database.dart';
import '../database/notes_dao.dart';
import '../database/note_attachments_dao.dart';
import '../database/quiz_scores_dao.dart';
import '../database/reminders_dao.dart';
import '../database/subjects_dao.dart';
import '../services/ai_client.dart';
import '../sync/sync_status.dart';
import 'note_classification_adapter.dart';
import 'ocr_note_saver_impl.dart';
import 'reminder_note_adapter.dart';
import 'study_activity_adapter.dart';

/// Nơi duy nhất khởi tạo database và repository.
///
/// `main.dart` tạo một instance rồi truyền xuống widget tree; test có thể truyền
/// [executor] là `NativeDatabase.memory()` để chạy trong bộ nhớ, [authRepository]
/// là bản giả để không cần Supabase, và [aiClient] là bản giả để không gọi mạng.
class AppDependencies {
  AppDependencies._(
    this._quizScoresDao, {
    required this.database,
    required this.notesDao,
    required this.noteRepository,
    required this.authRepository,
    required this.noteShareRepository,
    required this.backupRepository,
    required this.backupFileGateway,
    required this.scanRepository,
    required this.ocrRepository,
    required this.ocrNoteSaver,
    required this.readNoteImages,
    required this.aiClient,
    required this.summaryRepository,
    required this.savedSummariesForAccount,
    required this.syncMonitor,
    required this.syncedNotes,
    required this.accountDatabases,
    required this.syncSession,
    required this.shareSession,
    required this.studyActivity,
    required this.reminderRepository,
    required this.reminderNotes,
    required this.reminderNotifications,
    required this.reminderSession,
    required this.subjectRepository,
    required this.noteClassificationRepository,
  });

  /// Pass [supabaseClient] to enable cloud sync for the signed-in account.
  factory AppDependencies.create({
    QueryExecutor? executor,
    String databaseName = 'smart_note',
    required AuthRepository authRepository,
    bool isolateLocalData = false,
    ScanRepository? scanRepository,
    OcrRepository? ocrRepository,
    AiClient? aiClient,
    String? defaultAiEndpoint,
    String? aiPublishableKey,
    Future<String?> Function()? sessionTokenProvider,
    SupabaseClient? supabaseClient,
    SupabaseClient? accountClient,
    NoteShareRepository? noteShareRepository,
    NotesRemoteDataSource? notesRemote,
    ReminderNotificationsDataSource? reminderNotifications,
  }) {
    final database = AppDatabase(executor, databaseName);
    final notesDao = NotesDao(database);

    final resolvedAiClient =
        aiClient ??
        AiClient.fromEnvironment(
          sessionTokenProvider: sessionTokenProvider,
          publishableKey: aiPublishableKey,
          defaultEndpoint: defaultAiEndpoint,
        );

    final NotesRemoteDataSource? remote =
        notesRemote ??
        (supabaseClient == null
            ? null
            : SupabaseNotesRemoteDataSource(supabaseClient));
    final SyncMonitor syncMonitor = SyncMonitor(
      initial: remote == null ? SyncStatus.disabled : SyncStatus.syncing,
    );
    final accountDatabases = <String, AppDatabase>{};
    AppDatabase databaseFor(String? uid) => uid == null
        ? database
        : accountDatabases.putIfAbsent(uid, () {
            final suffix = base64Url
                .encode(utf8.encode(uid))
                .replaceAll('=', '');
            return AppDatabase(null, '${databaseName}_$suffix');
          });
    AppDatabase currentDatabase() => remote != null || isolateLocalData
        ? databaseFor(authRepository.currentUser?.id)
        : database;
    final subjectRepository = SubjectRepositoryImpl(
      dao: () => SubjectsDao(currentDatabase()),
      remote: supabaseClient == null
          ? null
          : SupabaseSubjectsRemoteDataSource(supabaseClient),
      currentUserId: () => authRepository.currentUser?.id,
    );
    final SyncedNoteRepository? syncedNotes = remote == null
        ? null
        : SyncedNoteRepository(
            daoForUser: (uid) => NotesDao(databaseFor(uid)),
            remote: remote,
            currentUserId: () => authRepository.currentUser?.id,
            monitor: syncMonitor,
            prepareSubjects: supabaseClient == null
                ? null
                : (userId) async {
                    if (authRepository.currentUser?.id == userId) {
                      await subjectRepository.syncWithServer();
                    }
                  },
          );

    final NoteRepository noteRepository =
        syncedNotes ??
        NoteRepositoryImpl.withDao(() => NotesDao(currentDatabase()));
    final notifications = reminderNotifications ?? LocalReminderNotifications();
    final reminderNotes = ReminderNoteAdapter(noteRepository);
    // Nhắc nhở (#10) dùng cùng database với ghi chú của tài khoản hiện tại.
    final reminderRepository = ReminderRepositoryImpl(
      dao: () => RemindersDao(currentDatabase()),
      notifications: notifications,
      notes: reminderNotes,
    );

    final supabaseShare = accountClient == null
        ? null
        : SupabaseNoteShareRepository(accountClient);
    final shareSession = supabaseShare == null
        ? null
        : authRepository.authStateChanges().listen((user) async {
            if (user == null) return;
            try {
              await supabaseShare.syncProfile();
            } on Exception {
              // Thử đăng ký lại hộp thư khi mở màn hình chia sẻ.
              return;
            }
          });

    return AppDependencies._(
      () => QuizScoresDao(currentDatabase()),
      database: database,
      notesDao: notesDao,
      noteRepository: noteRepository,
      authRepository: authRepository,
      noteShareRepository: noteShareRepository ?? supabaseShare,
      shareSession: shareSession,
      backupRepository: accountClient == null
          ? null
          : SupabaseBackupRepository(
              authProvider: AccountBackupAuthProvider(authRepository),
              remoteDataSource: SupabaseBackupDataSource(accountClient),
              notesDaoForUser: (uid) => NotesDao(databaseFor(uid)),
            ),
      backupFileGateway: FilePickerBackupFileGateway(),
      scanRepository: scanRepository ?? ScanRepositoryImpl(),
      ocrRepository: ocrRepository ?? OcrRepositoryImpl(),
      readNoteImages: (noteId) async {
        final rows = await NoteAttachmentsDao(currentDatabase())
            .getByNoteId(noteId);
        return [
          for (final row in rows)
            (originalPath: row.storagePath, croppedPath: row.croppedPath),
        ];
      },
      ocrNoteSaver: OcrNoteSaverImpl(
        currentDatabase: currentDatabase,
        syncedNotes: syncedNotes,
      ),
      aiClient: resolvedAiClient,
      savedSummariesForAccount: () =>
          SavedSummaryRepositoryImpl(currentDatabase()),
      summaryRepository: SummaryRepositoryImpl(
        AiSummaryRemoteDataSourceImpl(resolvedAiClient),
      ),
      syncMonitor: syncMonitor,
      syncedNotes: syncedNotes,
      accountDatabases: accountDatabases,
      syncSession: syncedNotes == null
          ? null
          : authRepository.authStateChanges().listen((_) {
              unawaited(syncedNotes.start());
            }),
      studyActivity: StudyActivityAdapter(noteRepository),
      reminderRepository: reminderRepository,
      reminderNotes: reminderNotes,
      reminderNotifications: notifications,
      // Mở app hoặc đổi tài khoản thì lên lịch lại thông báo của tài khoản đó.
      reminderSession: notifications.isSupported
          ? authRepository.authStateChanges().listen((_) {
              unawaited(reminderRepository.rescheduleAll());
            })
          : null,
      subjectRepository: subjectRepository,
      noteClassificationRepository: NoteClassificationAdapter(noteRepository),
    );
  }

  final AppDatabase database;
  final NotesDao notesDao;
  final NoteRepository noteRepository;
  final AuthRepository authRepository;
  final NoteShareRepository? noteShareRepository;
  final BackupRepository? backupRepository;
  final BackupFileGateway backupFileGateway;
  final ScanRepository scanRepository;
  final OcrRepository ocrRepository;
  final OcrNoteSaver ocrNoteSaver;
  final Future<List<({String originalPath, String? croppedPath})>> Function(
    String noteId,
  )
  readNoteImages;
  final QuizScoresDao Function() _quizScoresDao;
  QuizScoresDao get quizScoresDao => _quizScoresDao();

  Stream<Set<String>> watchCompletedQuizNoteIds() =>
      quizScoresDao.watchCompletedNoteIds();
  final AiClient aiClient;
  final SummaryRepository summaryRepository;
  final SavedSummaryRepository Function() savedSummariesForAccount;

  /// Trạng thái đồng bộ đa thiết bị (#21) — `presentation` chỉ nghe, không tự đoán.
  final SyncMonitor syncMonitor;

  /// Khác `null` khi app đồng bộ với Supabase (dùng để đóng realtime).
  final SyncedNoteRepository? syncedNotes;

  final Map<String, AppDatabase> accountDatabases;
  final StreamSubscription<AppUser?>? syncSession;
  final StreamSubscription<AppUser?>? shareSession;
  final SubjectRepository subjectRepository;
  final NoteClassificationRepository noteClassificationRepository;

  /// Nguồn ghi chú cho thống kê tuần và streak (#17).
  final StudyActivitySource studyActivity;

  /// Nhắc nhở học tập (#10).
  final ReminderRepository reminderRepository;
  final ReminderNoteSource reminderNotes;
  final ReminderNotificationsDataSource reminderNotifications;
  final StreamSubscription<AppUser?>? reminderSession;

  /// Id ghi chú cần mở khi người dùng bấm vào thông báo nhắc nhở.
  Stream<String> get noteOpenRequests => reminderNotifications.openedNoteIds;

  Future<void> dispose() async {
    aiClient.close();
    await syncSession?.cancel();
    await shareSession?.cancel();
    await reminderSession?.cancel();
    await reminderNotifications.dispose();
    await syncedNotes?.dispose();
    for (final cache in accountDatabases.values) {
      await cache.close();
    }
    await syncMonitor.dispose();
    await database.close();
  }
}
