import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/di/app_dependencies.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_search_bar.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../scan/presentation/pages/scan_page.dart';
import '../../../summary/presentation/pages/summary_page.dart';
import '../../domain/entities/note.dart';
import '../../domain/services/note_search.dart';
import '../bloc/notes_cubit.dart';
import '../bloc/notes_state.dart';
import '../services/word_export_service.dart';
import '../widgets/note_card.dart';
import '../widgets/note_share_dialog.dart';
import '../widgets/sync_status_indicator.dart';
import 'note_editor_page.dart';
import 'note_flashcard_page.dart';
import 'quiz_page.dart';
import 'shared_notes_page.dart';

/// Thư viện ghi chú theo mẫu bảng chủ đề đã duyệt.
class NotesPage extends StatefulWidget {
  const NotesPage({
    required this.dependencies,
    this.onThemeSelected,
    this.actions = const <Widget>[],
    super.key,
  });

  final AppDependencies dependencies;
  final ValueChanged<ThemeMode>? onThemeSelected;

  /// Widget hành động trong vùng bộ lọc và công cụ, do nơi điều hướng truyền vào (ví dụ nút
  /// đăng xuất). Nhờ vậy feature notes không phải import feature auth.
  final List<Widget> actions;

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  final Set<String> _selectedIds = <String>{};
  bool _isGrid = true;
  late final Stream<Set<String>> _completedQuizIds = widget.dependencies
      .watchCompletedQuizNoteIds();
  String _query = '';
  Timer? _searchDebounce;

  void _updateSearch(String input) {
    _searchDebounce?.cancel();
    if (input.trim().isEmpty) {
      setState(() => _query = '');
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      setState(() => _query = input);
    });
  }

  String? _selectedTag;
  StreamSubscription<String>? _openRequests;

  bool get _selectionMode => _selectedIds.isNotEmpty;

  @override
  void initState() {
    super.initState();
    // Bấm vào thông báo nhắc nhở (#10) thì mở đúng ghi chú đó.
    _openRequests = widget.dependencies.noteOpenRequests.listen(_openNoteById);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    unawaited(_openRequests?.cancel());
    super.dispose();
  }

  Future<void> _openNoteById(String id) async {
    final cubit = context.read<NotesCubit>();
    var state = cubit.state;
    if (state.status == NotesStatus.initial || state.isLoading) {
      state = await cubit.stream.firstWhere(
        (NotesState next) =>
            next.status != NotesStatus.initial && !next.isLoading,
      );
    }
    if (!mounted) return;
    final note = state.notes.where((Note note) => note.id == id).firstOrNull;
    if (note == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ghi chú của nhắc nhở này không còn nữa.'),
        ),
      );
      return;
    }
    Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
    _openEditor(cubit, note);
  }

  List<String> _tags(List<Note> notes) {
    final tags = <String>{};
    for (final note in notes) {
      tags.addAll(note.tags.where((String tag) => tag.trim().isNotEmpty));
    }
    return tags.toList()..sort((a, b) {
      final subjectOrder = NotesTopic.fromLabel(a).index
          .compareTo(NotesTopic.fromLabel(b).index);
      return subjectOrder == 0 ? a.compareTo(b) : subjectOrder;
    });
  }

  List<Note> _filter(List<Note> notes) {
    final tag = _selectedTag;
    final tagged = tag == null
        ? notes
        : notes.where((note) => note.tags.contains(tag)).toList();
    return NoteSearch.filter(tagged, _query);
  }

  String _subtitle(NotesState state, int shown, int total) {
    if (state.isLoading || state.status == NotesStatus.failure) {
      return 'Đang đồng bộ ghi chú của bạn';
    }
    if (total == 0) {
      return 'Sẵn sàng cho ghi chú đầu tiên';
    }
    if (_query.trim().isNotEmpty || _selectedTag != null) {
      return '$shown/$total ghi chú phù hợp';
    }
    return '$total ghi chú';
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<NotesCubit>();
    return Theme(
      data: AppTheme.notes(Theme.of(context)),
      child: BlocBuilder<NotesCubit, NotesState>(
        builder: (context, state) {
          final notes = state.notes
              .where((Note note) => !note.isDiary)
              .toList();
          final filtered = _filter(notes);
          return Scaffold(
            floatingActionButton:
                _selectionMode || MediaQuery.viewInsetsOf(context).bottom > 0
                ? null
                : FloatingActionButton.extended(
                    heroTag: null,
                    tooltip: 'Tạo ghi chú',
                    backgroundColor: NotesColors.cobalt,
                    foregroundColor: Colors.white,
                    onPressed: () => _openEditor(cubit),
                    icon: const Icon(Icons.add),
                    label: const Text('Ghi chú'),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
            body: SafeArea(
              bottom: false,
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      NotesLayout.gutter,
                      AppSpacing.md,
                      NotesLayout.gutter,
                      NotesLayout.gap,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: _header(
                        context,
                        state,
                        filtered.length,
                        notes,
                        cubit,
                      ),
                    ),
                  ),
                  ..._bodySlivers(
                    context,
                    state,
                    filtered,
                    notes.length,
                    cubit,
                  ),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: NotesLayout.bottomPadding),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _header(
    BuildContext context,
    NotesState state,
    int count,
    List<Note> notes,
    NotesCubit cubit,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tags = _tags(notes);
    final userId = widget.dependencies.authRepository.currentUser?.id;
    final shareRepository = widget.dependencies.noteShareRepository;
    final selectedNotes = notes.where((note) => _selectedIds.contains(note.id));
    final shareNote = _selectedIds.length == 1
        ? selectedNotes.firstOrNull
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _selectionMode ? '${_selectedIds.length} đã chọn' : 'Ghi chú',
                style: _selectionMode
                    ? theme.textTheme.headlineSmall
                    : theme.textTheme.headlineLarge,
              ),
            ),
            if (_selectionMode) ...[
              if (shareNote != null &&
                  shareRepository != null &&
                  userId != null)
                IconButton(
                  tooltip: 'Chia sẻ ghi chú',
                  icon: const Icon(Icons.share_outlined),
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => NoteShareDialog(
                      note: shareNote,
                      ownerId: userId,
                      repository: shareRepository,
                    ),
                  ),
                ),
              IconButton(
                tooltip: 'Xuất Word',
                icon: const Icon(Icons.description_outlined),
                onPressed: () => _exportSelected(context),
              ),
              IconButton(
                tooltip: 'Huỷ chọn',
                icon: const Icon(Icons.close),
                onPressed: () => setState(_selectedIds.clear),
              ),
            ] else ...[
              if (widget.onThemeSelected != null)
                IconButton.outlined(
                  style: IconButton.styleFrom(
                    side: BorderSide(color: colors.outlineVariant),
                  ),
                  isSelected: theme.brightness == Brightness.dark,
                  tooltip: theme.brightness == Brightness.dark
                      ? 'Chuyển sang giao diện sáng'
                      : 'Chuyển sang giao diện tối',
                  onPressed: () => widget.onThemeSelected!(
                    theme.brightness == Brightness.dark
                        ? ThemeMode.light
                        : ThemeMode.dark,
                  ),
                  icon: const Icon(Icons.dark_mode_outlined, size: 20),
                  selectedIcon: const Icon(Icons.light_mode_outlined, size: 20),
                ),
              if (shareRepository != null && userId != null) ...[
                const SizedBox(width: 5),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    textStyle: theme.textTheme.labelMedium,
                  ),
                  onPressed: () => _openInbox(context, userId),
                  icon: const Icon(Icons.inbox_outlined, size: 18),
                  label: const Text('Hộp thư'),
                ),
              ],
            ],
          ],
        ),
        const SizedBox(height: NotesLayout.headerBottom),
        Visibility(
          visible: !_selectionMode,
          maintainState: true,
          child: AppSearchBar(
            dense: true,
            hintText: 'Tìm trong ghi chú',
            onChanged: _updateSearch,
          ),
        ),
        if (_selectionMode)
          const Text('Chọn thêm, chia sẻ hoặc xuất Word')
        else ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _tagChip(context, label: 'Tất cả', tag: null),
                      for (final tag in tags) ...[
                        const SizedBox(width: 6),
                        _tagChip(context, label: tag, tag: tag),
                      ],
                    ],
                  ),
                ),
              ),
              IconButton.outlined(
                style: IconButton.styleFrom(
                  side: BorderSide(color: colors.outlineVariant),
                ),
                tooltip: 'Bộ lọc và công cụ',
                onPressed: () => _openTools(context, notes, cubit),
                icon: const Icon(Icons.tune, size: 19),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _scanCard(context),
          const SizedBox(height: 12),
          Row(
            children: [
              Flexible(
                flex: 3,
                child: Text('Theo chủ đề', style: theme.textTheme.titleMedium),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: Text(
                  _subtitle(state, count, notes.length),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ),
              IconButton(
                tooltip: _isGrid ? 'Xem dạng danh sách' : 'Xem dạng lưới',
                color: colors.primary,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  _isGrid
                      ? Icons.view_agenda_outlined
                      : Icons.grid_view_rounded,
                ),
                onPressed: () => setState(() => _isGrid = !_isGrid),
              ),
              SyncStatusIndicator(
                status: state.syncStatus,
                message: state.syncMessage,
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _scanCard(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card.filled(
      color: theme.brightness == Brightness.dark
          ? NotesColors.surface
          : NotesColors.blue50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: ListTile(
        leading: Icon(Icons.document_scanner_outlined, color: scheme.primary),
        title: Text('Quét vở', style: theme.textTheme.titleSmall),
        subtitle: const Text('Chụp ảnh và nhận dạng chữ'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => ScanPage(
              scanRepository: widget.dependencies.scanRepository,
              ocrRepository: widget.dependencies.ocrRepository,
              ocrNoteSaver: widget.dependencies.ocrNoteSaver,
            ),
          ),
        ),
      ),
    );
  }

  void _openInbox(BuildContext context, String userId) {
    final repository = widget.dependencies.noteShareRepository;
    if (repository == null) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Ghi chú được chia sẻ')),
          body: SharedNotesPage(repository: repository, recipientId: userId),
        ),
      ),
    );
  }

  void _openTools(BuildContext context, List<Note> notes, NotesCubit cubit) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final shortcuts = [
          (
            'Trắc nghiệm AI',
            Icons.quiz_outlined,
            () => _openQuiz(context, cubit),
          ),
          (
            'Ôn tập / Flashcard',
            Icons.style_outlined,
            () => _openNoteAction(context, notes, summarize: false),
          ),
          (
            'Tóm tắt AI',
            Icons.auto_awesome_outlined,
            () => _openNoteAction(context, notes, summarize: true),
          ),
        ];
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (label, icon, action) in shortcuts)
                  ListTile(
                    leading: Icon(icon),
                    title: Text(label),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      action();
                    },
                  ),
                if (widget.actions.isNotEmpty) Wrap(children: widget.actions),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _tagChip(
    BuildContext context, {
    required String label,
    required String? tag,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final selected = _selectedTag == tag;
    final topic = NotesTopic.fromLabel(label);
    return ChoiceChip(
      label: Text(label),
      labelStyle: theme.textTheme.labelLarge?.copyWith(
        color: selected
            ? scheme.onPrimary
            : dark
            ? topic.labelColor(dark)
            : NotesColors.chipText(theme.brightness),
        fontWeight: FontWeight.w600,
      ),
      labelPadding: EdgeInsets.zero,
      padding: const EdgeInsets.symmetric(
        horizontal: NotesLayout.chipPadding,
        vertical: NotesLayout.chipVerticalPadding,
      ),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: const StadiumBorder(),
      side: BorderSide.none,
      backgroundColor: topic.chip(dark),
      selectedColor: NotesColors.selectedChip(theme.brightness),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => setState(() => _selectedTag = tag),
    );
  }

  Future<void> _openNoteAction(
    BuildContext context,
    List<Note> notes, {
    required bool summarize,
  }) async {
    final available = notes
        .where((note) => note.content.trim().isNotEmpty)
        .toList();
    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hãy thêm nội dung vào ghi chú trước.')),
      );
      return;
    }
    final navigator = Navigator.of(context);
    final note = await showModalBottomSheet<Note>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: .60,
          child: Column(
            children: [
              ListTile(
                title: Text(
                  summarize
                      ? 'Chọn ghi chú để tóm tắt'
                      : 'Chọn ghi chú để ôn tập',
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: available.length,
                  itemBuilder: (_, index) => ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: Text(available[index].displayTitle),
                    onTap: () =>
                        Navigator.of(sheetContext).pop(available[index]),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || note == null) return;
    await navigator.push(
      summarize
          ? SummaryPage.route(
              noteId: note.id,
              noteTitle: note.displayTitle,
              noteContent: note.content,
              repository: widget.dependencies.summaryRepository,
              savedRepository: widget.dependencies.savedSummariesForAccount(),
              isDemo: widget.dependencies.aiClient.isDemo,
            )
          : MaterialPageRoute<void>(
              builder: (_) => NoteFlashcardPage(note: note),
            ),
    );
  }

  List<Widget> _bodySlivers(
    BuildContext context,
    NotesState state,
    List<Note> filtered,
    int totalCount,
    NotesCubit cubit,
  ) {
    final Widget? status = switch (state) {
      _ when state.isLoading => const LoadingView(),
      _ when state.status == NotesStatus.failure => ErrorView(
        message: state.errorMessage ?? 'Đã xảy ra lỗi khi đọc ghi chú.',
        onRetry: cubit.load,
      ),
      _ when totalCount == 0 => EmptyState(
        icon: Icons.sticky_note_2_outlined,
        title: 'Chưa có ghi chú nào',
        message: 'Ghi chú bạn tạo sẽ xuất hiện tại đây.',
      ),
      _ when filtered.isEmpty => const EmptyState(
        icon: Icons.search_off_rounded,
        title: 'Không tìm thấy ghi chú',
        message: 'Thử từ khoá khác hoặc bỏ bộ lọc môn học.',
      ),
      _ => null,
    };
    if (status != null) {
      return [SliverFillRemaining(child: status)];
    }
    const horizontalPadding = EdgeInsets.symmetric(
      horizontal: NotesLayout.gutter,
    );
    return [
      StreamBuilder<Set<String>>(
        stream: _completedQuizIds,
        builder: (context, snapshot) {
          final quizIds = snapshot.data ?? const <String>{};
          return SliverPadding(
            padding: horizontalPadding,
            sliver: _isGrid
                ? _grid(context, filtered, cubit, quizIds)
                : SliverList.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: NotesLayout.gap),
                    itemBuilder: (_, index) => _card(
                      filtered[index],
                      cubit,
                      hasQuiz: quizIds.contains(filtered[index].id),
                    ),
                  ),
          );
        },
      ),
    ];
  }

  Widget _grid(
    BuildContext context,
    List<Note> filtered,
    NotesCubit cubit,
    Set<String> quizIds,
  ) {
    final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.crossAxisExtent;
        final widthColumns = switch (width) {
          >= 808 => 4,
          >= 568 => 3,
          < 278 => 1,
          _ => 2,
        };
        final minReadableTileWidth = 150 * textScale;
        final readableColumns =
            ((width + NotesLayout.gap) /
                    (minReadableTileWidth + NotesLayout.gap))
                .floor();
        final columns = textScale > 1.5
            ? math.min(widthColumns, math.max(1, readableColumns))
            : widthColumns;
        final tileWidth = (width - (columns - 1) * NotesLayout.gap) / columns;
        final minHeight = NotesLayout.minTileHeight * math.max(1, textScale);
        return SliverGrid.builder(
          itemCount: filtered.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: NotesLayout.gap,
            mainAxisSpacing: NotesLayout.gap,
            mainAxisExtent: math.max(
              tileWidth / NotesLayout.gridAspectRatio,
              minHeight,
            ),
          ),
          itemBuilder: (_, index) => _card(
            filtered[index],
            cubit,
            compact: true,
            hasQuiz: quizIds.contains(filtered[index].id),
          ),
        );
      },
    );
  }

  Widget _card(
    Note note,
    NotesCubit cubit, {
    bool compact = false,
    required bool hasQuiz,
  }) {
    final selected = _selectedIds.contains(note.id);
    return NoteCard(
      key: ValueKey(note.id),
      note: note,
      searchQuery: _query,
      compact: compact,
      hasQuiz: hasQuiz,
      selected: selected,
      onLongPress: () => setState(() => _selectedIds.add(note.id)),
      onTap: () {
        if (!_selectionMode) {
          _openEditor(cubit, note);
        } else {
          setState(() {
            if (selected) {
              _selectedIds.remove(note.id);
            } else {
              _selectedIds.add(note.id);
            }
          });
        }
      },
    );
  }

  void _openEditor(NotesCubit cubit, [Note? note]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NoteEditorPage(
          cubit: cubit,
          note: note,
          dependencies: widget.dependencies,
          summaryRepository: widget.dependencies.summaryRepository,
          isSummaryDemo: widget.dependencies.aiClient.isDemo,
        ),
      ),
    );
  }

  void _openQuiz(BuildContext context, NotesCubit cubit) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuizPage(
          notesCubit: cubit,
          scoresDao: widget.dependencies.quizScoresDao,
          aiClient: widget.dependencies.aiClient,
        ),
      ),
    );
  }

  Future<void> _exportSelected(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final selected = context
        .read<NotesCubit>()
        .state
        .notes
        .where((Note note) => _selectedIds.contains(note.id))
        .toList();
    if (selected.isEmpty) {
      return;
    }
    try {
      final subjects = await widget.dependencies.subjectRepository
          .watchSubjects()
          .first;
      final path = await WordExportService().exportNotes(
        selected,
        subjectNames: {
          for (final subject in subjects) subject.id: subject.name,
        },
      );
      if (!mounted) {
        return;
      }
      await SharePlus.instance.share(
        ShareParams(
          subject: 'SmartNote - ${selected.length} ghi chú',
          files: <XFile>[
            XFile(
              path,
              mimeType: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
            ),
          ],
        ),
      );
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Đã xuất tài liệu Word:\n$path')),
      );
      setState(_selectedIds.clear);
    } catch (error) {
      if (!mounted) {
        return;
      }
      messenger.showSnackBar(
        SnackBar(content: Text('Không xuất được Word: $error')),
      );
    }
  }
}
