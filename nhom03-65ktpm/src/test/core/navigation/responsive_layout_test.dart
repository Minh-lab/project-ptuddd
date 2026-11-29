import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_note/core/di/app_dependencies.dart';
import 'package:smart_note/core/navigation/app_shell.dart';
import 'package:smart_note/core/theme/app_theme.dart';
import 'package:smart_note/core/widgets/notes_dock.dart';
import 'package:smart_note/features/auth/domain/entities/app_user.dart';
import 'package:smart_note/features/notes/domain/entities/note.dart';
import 'package:smart_note/features/notes/domain/repositories/note_share_repository.dart';
import 'package:smart_note/features/notes/presentation/bloc/notes_cubit.dart';
import 'package:smart_note/features/notes/presentation/pages/note_editor_page.dart';
import 'package:smart_note/features/summary/domain/entities/note_summary.dart';
import 'package:smart_note/features/summary/domain/entities/summary_mode.dart';
import 'package:smart_note/features/summary/domain/repositories/saved_summary_repository.dart';
import 'package:smart_note/features/summary/domain/repositories/summary_repository.dart';
import 'package:smart_note/features/summary/presentation/pages/summary_page.dart';

import '../../support/fake_auth_repository.dart';

const _title = 'Giải tích và bài tập ôn tập trước kỳ thi cuối học kỳ';

void _viewport(WidgetTester tester, Size size, {double textScale = 1}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> _disposeUi(
  WidgetTester tester,
  AppDependencies dependencies,
) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpAndSettle();
  await tester.runAsync(dependencies.dispose);
}

class _InboxForLayout implements NoteShareRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SummaryGenerator implements SummaryRepository {
  _SummaryGenerator([this.result = 'Đạo hàm mô tả tốc độ thay đổi.']);

  final String result;

  @override
  Future<NoteSummary> summarize({
    required String noteId,
    required String title,
    required String content,
    required SummaryMode mode,
  }) async => NoteSummary(
    noteId: noteId,
    mode: mode,
    content: result,
    createdAt: DateTime(2026, 11, 29),
  );
}

class _SavedSummaries implements SavedSummaryRepository {
  final saved = <NoteSummary>[];

  @override
  Stream<List<NoteSummary>> watchForNote(String noteId) =>
      Stream.value(saved.where((note) => note.noteId == noteId).toList());

  @override
  Future<void> save(NoteSummary summary) async => saved.add(summary);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final inter = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter.ttf'));
    await inter.load();
  });

  for (final (label, size, scale, dark) in [
    ('điện thoại hẹp', const Size(320, 568), 2.0, false),
    ('Pixel 7a', const Size(376, 835), 1.15, true),
    ('điện thoại xoay ngang', const Size(740, 320), 1.3, true),
    ('máy tính bảng', const Size(1024, 768), 1.0, false),
    ('máy tính bảng chữ lớn', const Size(1024, 768), 2.0, true),
  ]) {
    testWidgets('Ghi chú và Cài đặt ở $label, chữ $scale×', (tester) async {
      _viewport(tester, size, textScale: scale);
      final auth = FakeAuthRepository(
        initialUser: const AppUser(
          id: 'responsive-user',
          email: 'ten-dai-de-kiem-thu-giao-dien@example.com',
        ),
      );
      final dependencies = AppDependencies.create(
        executor: NativeDatabase.memory(),
        authRepository: auth,
        noteShareRepository: _InboxForLayout(),
      );
      addTearDown(auth.dispose);
      await tester.runAsync(() async {
        final now = DateTime(2026, 11, 29);
        await dependencies.noteRepository.createNote(
          Note(
            id: 'responsive-note',
            title: _title,
            content:
                'Đạo hàm, tích phân và ứng dụng. Ôn thêm chương tiếp theo.',
            kind: NoteKind.note,
            tags: const ['Toán', 'Ôn thi'],
            createdAt: now,
            updatedAt: now,
          ),
        );
      });
      await tester.pumpWidget(
        MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: BlocProvider(
            create: (_) => NotesCubit(dependencies.noteRepository)..load(),
            child: AppShell(
              notesDependencies: dependencies,
              accountName: 'Người dùng có tên đầy đủ dài để kiểm tra',
              accountEmail: 'ten-dai-de-kiem-thu-giao-dien@example.com',
              onThemeSelected: (_) {},
            ),
          ),
        ),
      );
      try {
        await tester.pumpAndSettle();
        expect(find.byTooltip('Tạo ghi chú'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'Bố cục Ghi chú');
        final dock = find.byType(NotesDock);
        final settingsTab = find.descendant(
          of: dock,
          matching: find.text('Cài đặt'),
        );
        final statsTab = find.descendant(
          of: dock,
          matching: find.text('Thống kê'),
        );
        for (final label in [settingsTab, statsTab]) {
          final paragraph = tester.renderObject<RenderParagraph>(label);
          expect(
            paragraph.didExceedMaxLines,
            isFalse,
            reason: 'Nhãn thanh điều hướng',
          );
        }
        await tester.tap(settingsTab);
        await tester.pumpAndSettle();
        final themeChoice = find.text('Theo hệ thống');
        final settingsScroll = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(
          themeChoice,
          100,
          scrollable: settingsScroll,
        );
        expect(tester.takeException(), isNull, reason: 'Bố cục Cài đặt');
      } finally {
        await _disposeUi(tester, dependencies);
      }
    });
  }

  for (final (label, size) in [
    ('màn thấp', const Size(740, 320)),
    ('màn dọc hẹp', const Size(320, 568)),
  ]) {
    testWidgets('Tóm tắt $label, chữ 2× vẫn cuộn đến nút lưu', (tester) async {
      _viewport(tester, size, textScale: 2);
      final saved = _SavedSummaries();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: SummaryPage(
            noteId: 'responsive-note',
            noteTitle: _title,
            noteContent: 'Đạo hàm mô tả tốc độ thay đổi.',
            repository: _SummaryGenerator(),
            savedRepository: saved,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Bố cục Tóm tắt');
      final save = find.text('Lưu bản tóm tắt');
      final viewport = find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      final position = tester.state<ScrollableState>(viewport).position;
      expect(position.maxScrollExtent, greaterThan(0));
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(save.hitTestable(), findsOneWidget);
      await tester.tap(save.hitTestable());
      await tester.pumpAndSettle();
      expect(saved.saved, hasLength(1));
    });
  }

  testWidgets('Bản tóm tắt dài ở màn dọc vẫn có nút lưu ở đáy', (tester) async {
    _viewport(tester, const Size(376, 835), textScale: 1.15);
    final saved = _SavedSummaries();
    final paragraphs = List.filled(
      36,
      'Đạo hàm mô tả tốc độ thay đổi.',
    ).join('\n\n');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: SummaryPage(
          noteId: 'responsive-note',
          noteTitle: _title,
          noteContent: 'Đạo hàm mô tả tốc độ thay đổi.',
          repository: _SummaryGenerator(paragraphs),
          savedRepository: saved,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final save = find.text('Lưu bản tóm tắt').hitTestable();
    expect(save, findsOneWidget);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(saved.saved.single.content, paragraphs);
  });

  testWidgets('Trình soạn ở màn ngang có bàn phím vẫn truy cập được nội dung', (
    tester,
  ) async {
    _viewport(tester, const Size(740, 320), textScale: 1.3);
    tester.view.viewInsets = const FakeViewPadding(bottom: 125);
    addTearDown(tester.view.resetViewInsets);
    final auth = FakeAuthRepository();
    final dependencies = AppDependencies.create(
      executor: NativeDatabase.memory(),
      authRepository: auth,
    );
    final cubit = NotesCubit(dependencies.noteRepository);
    addTearDown(auth.dispose);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: NoteEditorPage(
          cubit: cubit,
          summaryRepository: dependencies.summaryRepository,
          dependencies: dependencies,
        ),
      ),
    );
    try {
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final content = find.widgetWithText(TextField, 'Nội dung');
      final editorBody = find.byType(ListView).first;
      expect(
        tester.getSize(editorBody).height,
        greaterThan(48),
        reason: 'Vùng soạn khi có bàn phím',
      );
      await tester.scrollUntilVisible(
        content,
        65,
        scrollable: find
            .descendant(of: editorBody, matching: find.byType(Scrollable))
            .first,
      );
      await tester.enterText(content, 'Nội dung kiểm tra responsive');
      expect(find.text('Nội dung kiểm tra responsive'), findsOneWidget);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.text('Thêm'), findsOneWidget);
    } finally {
      await _disposeUi(tester, dependencies);
    }
  });
}
