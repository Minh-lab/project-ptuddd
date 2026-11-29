import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/di/app_dependencies.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../subjects/domain/entities/classified_note.dart';
import '../../../subjects/domain/entities/subject.dart';
import '../../../subjects/presentation/widgets/note_classification_sheet.dart';

import '../../../summary/domain/repositories/summary_repository.dart';
import '../../../summary/presentation/pages/summary_page.dart';
import '../../../summary/presentation/pages/saved_summaries_page.dart';
import '../../domain/entities/note.dart';
import '../bloc/notes_cubit.dart';
import '../widgets/note_share_dialog.dart';
import 'note_flashcard_page.dart';
import 'quiz_page.dart';

class NoteEditorPage extends StatefulWidget {
  const NoteEditorPage({
    required this.cubit,
    required this.summaryRepository,
    this.isSummaryDemo = false,
    this.note,
    this.dependencies,
    this.initialKind = NoteKind.note,
    super.key,
  });

  final NotesCubit cubit;
  final SummaryRepository summaryRepository;
  final bool isSummaryDemo;
  final Note? note;
  final AppDependencies? dependencies;
  final NoteKind initialKind;

  @override
  State<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends State<NoteEditorPage>
    with WidgetsBindingObserver {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late final Future<List<({String originalPath, String? croppedPath})>>?
  _images;
  late final Stream<List<Subject>>? _subjects;
  Timer? _saveTimer;
  Future<bool>? _activeSave;
  Note? _note;
  bool _saving = false;
  bool _dirty = false;
  bool _popRequested = false;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _note = widget.note;
    _images = widget.note == null
        ? null
        : widget.dependencies?.readNoteImages(widget.note!.id);
    _subjects = widget.dependencies?.subjectRepository.watchSubjects();
    if (_note?.isDiary ?? widget.initialKind == NoteKind.diary) {
      final now = DateTime.now();
      final date =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      _titleController = TextEditingController(
        text: _note?.title ?? 'Nhật ký $date',
      );
    } else {
      _titleController = TextEditingController(text: _note?.title ?? '');
    }
    _contentController = TextEditingController(text: _note?.content ?? '');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saveTimer?.cancel();
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(_flushPendingChanges());
    }
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _dirty = true;
    _saveError = null;
    setState(() => _saving = true);
    _saveTimer = Timer(const Duration(milliseconds: 700), () {
      unawaited(_save());
    });
  }

  Future<bool> _save() {
    _saveTimer?.cancel();
    final activeSave = _activeSave;
    if (activeSave != null) return activeSave;
    if (!_dirty) return Future<bool>.value(true);

    final save = _performSave();
    _activeSave = save;
    return save.whenComplete(() {
      if (identical(_activeSave, save)) _activeSave = null;
      if (_dirty && _saveError == null && mounted) {
        _saveTimer?.cancel();
        _saveTimer = Timer(const Duration(milliseconds: 700), () {
          unawaited(_save());
        });
      }
    });
  }

  Future<bool> _performSave() async {
    if (!mounted) return false;
    final title = _titleController.text;
    final content = _contentController.text;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      if (_note == null) {
        _note = await widget.cubit.createNote(
          title: title,
          content: content,
          kind: widget.initialKind,
        );
      } else {
        await widget.cubit.updateNote(_note!, title: title, content: content);
        _note = _note!.copyWith(
          title: title,
          content: content,
          updatedAt: DateTime.now(),
        );
      }
      if (!mounted) return false;
      final savedCurrentText =
          title == _titleController.text && content == _contentController.text;
      setState(() {
        _dirty = !savedCurrentText;
        _saving = _dirty;
      });
      return savedCurrentText;
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _saveError = '$error';
        });
      }
      return false;
    }
  }

  Future<bool> _flushPendingChanges() async {
    _saveTimer?.cancel();
    while (_dirty && mounted) {
      _saveError = null;
      final saved = await _save();
      if (!saved && _saveError != null) return false;
    }
    return !_dirty;
  }

  Future<void> _saveThenPop() async {
    if (_popRequested) return;
    _popRequested = true;
    try {
      if (!await _flushPendingChanges() || !mounted) return;
      await WidgetsBinding.instance.endOfFrame;
      if (mounted) Navigator.of(context).pop();
    } finally {
      _popRequested = false;
    }
  }

  /// Lưu nội dung đang gõ rồi mở màn tóm tắt AI (#12).
  ///
  /// Ghi chú mới chưa có trong database sẽ được tạo trước, nhờ vậy bản tóm tắt
  /// luôn gắn với một `noteId` thật.
  Future<void> _openSummary() async {
    if (_contentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Viết nội dung trước khi tóm tắt.')),
      );
      return;
    }
    if (!await _flushPendingChanges()) return;
    final note = _note;
    if (!mounted || note == null) {
      return;
    }
    await Navigator.of(context).push(
      SummaryPage.route(
        noteId: note.id,
        noteTitle: note.displayTitle,
        noteContent: _contentController.text,
        repository: widget.summaryRepository,
        savedRepository: widget.dependencies?.savedSummariesForAccount(),
        isDemo: widget.isSummaryDemo,
      ),
    );
  }

  Future<void> _delete() async {
    final note = _note;
    if (note == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Xoá ghi chú?'),
        content: const Text('Ghi chú sẽ được chuyển vào danh sách đã xoá.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xoá'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!await _flushPendingChanges()) return;
    await widget.cubit.deleteNote(note.id);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _classify() async {
    final dependencies = widget.dependencies;
    if (dependencies == null) return;
    if (!await _flushPendingChanges() || !mounted) return;
    final note = _note;
    if (note == null) {
      _message('Nhập tiêu đề hoặc nội dung trước khi phân loại.');
      return;
    }
    final repository = dependencies.noteClassificationRepository;
    try {
      final subjects = await dependencies.subjectRepository
          .watchSubjects()
          .first;
      final notes = await repository.watchNotes().first;
      if (!mounted) return;
      final result = await NoteClassificationSheet.show(
        context,
        note: ClassifiedNote(
          id: note.id,
          title: note.title,
          subjectId: note.subjectId,
          tags: note.tags,
        ),
        subjects: subjects,
        tags: notes.expand((note) => note.tags).toSet().toList(),
      );
      if (result == null || !mounted || !await _flushPendingChanges()) return;
      await repository.classifyNote(
        note.id,
        subjectId: result.subjectId,
        tags: result.tags,
      );
      final updated = await dependencies.noteRepository.findById(note.id);
      if (updated != null && mounted) setState(() => _note = updated);
    } on Object {
      if (mounted) _message('Không cập nhật được môn học và tag.');
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _openImages() async {
    try {
      final images = await _images;
      if (!mounted) return;
      if (images == null || images.isEmpty) {
        _message('Ghi chú chưa có ảnh quét.');
        return;
      }
      if (images.length == 1) {
        await _viewImage(images.single);
        return;
      }
      final image =
          await showModalBottomSheet<
            ({String originalPath, String? croppedPath})
          >(
            context: context,
            showDragHandle: true,
            builder: (_) => SafeArea(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: images.length,
                itemBuilder: (context, index) => ListTile(
                  leading: const Icon(Icons.image_outlined),
                  title: Text('Trang vở ${index + 1}'),
                  onTap: () => Navigator.pop(context, images[index]),
                ),
              ),
            ),
          );
      if (image != null && mounted) await _viewImage(image);
    } on Object {
      if (mounted) _message('Không đọc được ảnh quét.');
    }
  }

  Future<void> _viewImage(({String originalPath, String? croppedPath}) image) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _NoteImagePage(
          originalPath: image.originalPath,
          croppedPath: image.croppedPath,
        ),
      ),
    );
  }

  Future<void> _openMore() async {
    final dependencies = widget.dependencies;
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dependencies != null)
                ListTile(
                  leading: const Icon(Icons.label_outline),
                  title: const Text('Môn học và tag'),
                  onTap: () => Navigator.pop(context, 'classify'),
                ),
              if (_note != null && dependencies != null) ...[
                ListTile(
                  leading: const Icon(Icons.bookmarks_outlined),
                  title: const Text('Bản tóm tắt đã lưu'),
                  onTap: () => Navigator.pop(context, 'saved'),
                ),
                ListTile(
                  leading: const Icon(Icons.style_outlined),
                  title: const Text('Ôn tập / Flashcard'),
                  onTap: () => Navigator.pop(context, 'flashcards'),
                ),
                ListTile(
                  leading: const Icon(Icons.quiz_outlined),
                  title: const Text('Trắc nghiệm AI'),
                  onTap: () => Navigator.pop(context, 'quiz'),
                ),
                if (dependencies.noteShareRepository != null)
                  ListTile(
                    leading: const Icon(Icons.share_outlined),
                    title: const Text('Chia sẻ ghi chú'),
                    onTap: () => Navigator.pop(context, 'share'),
                  ),
              ],
              if (_note != null)
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: const Text('Xoá ghi chú'),
                  onTap: () => Navigator.pop(context, 'delete'),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'classify') return _classify();
    if (choice == 'delete') return _delete();
    if (!await _flushPendingChanges() || !mounted || dependencies == null) {
      return;
    }
    final note = _note;
    if (note == null) return;
    switch (choice) {
      case 'saved':
        await Navigator.of(context).push<void>(
          SavedSummariesPage.route(
            noteId: note.id,
            noteTitle: note.displayTitle,
            repository: dependencies.savedSummariesForAccount(),
          ),
        );
      case 'flashcards':
        await Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => NoteFlashcardPage(note: note)),
        );
      case 'quiz':
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => QuizPage(
              notesCubit: widget.cubit,
              scoresDao: dependencies.quizScoresDao,
              aiClient: dependencies.aiClient,
            ),
          ),
        );
      case 'share':
        final id = dependencies.authRepository.currentUser?.id;
        final repository = dependencies.noteShareRepository;
        if (id == null || repository == null) return;
        await showDialog<void>(
          context: context,
          builder: (_) =>
              NoteShareDialog(note: note, ownerId: id, repository: repository),
        );
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.notes(Theme.of(context)),
    child: Builder(builder: _buildEditor),
  );

  Widget _buildEditor(BuildContext context) {
    final theme = Theme.of(context);
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;
    final showToolbar =
        keyboardHeight == 0 ||
        MediaQuery.sizeOf(context).height - keyboardHeight >= 320;
    final isDiary = _note?.isDiary ?? widget.initialKind == NoteKind.diary;
    return PopScope<void>(
      canPop: !_dirty && !_saving,
      onPopInvokedWithResult: (bool didPop, void result) {
        if (!didPop) unawaited(_saveThenPop());
      },
      child: Scaffold(
        appBar: AppBar(
          leading: Padding(
            padding: const EdgeInsets.all(8),
            child: BackButton(
              style: IconButton.styleFrom(
                backgroundColor: theme.colorScheme.surfaceContainerHigh,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          title: Text(
            isDiary ? 'Nhật ký hằng ngày' : 'Soạn ghi chú',
            style: theme.textTheme.titleSmall,
          ),
          actions: [_saveBadge(theme), const SizedBox(width: 16)],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Divider(height: 1, color: theme.colorScheme.outlineVariant),
          ),
        ),
        body: _readingWidth(
          ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            children: [
              if (_saveError != null)
                Text(
                  'Không lưu được: $_saveError',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              TextField(
                controller: _titleController,
                onChanged: (_) => _scheduleSave(),
                minLines: 1,
                maxLines: 3,
                style: theme.textTheme.headlineLarge,
                textInputAction: TextInputAction.next,
                decoration: _plainField('Tiêu đề'),
              ),
              const SizedBox(height: 10),
              _classificationChips(theme),
              const SizedBox(height: 8),
              Divider(color: theme.colorScheme.outlineVariant),
              TextField(
                controller: _contentController,
                onChanged: (_) => _scheduleSave(),
                decoration: _plainField('Nội dung'),
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.55),
                keyboardType: TextInputType.multiline,
                minLines: 5,
                maxLines: null,
              ),
              if (_images != null) _attachments(theme),
            ],
          ),
        ),
        bottomNavigationBar: showToolbar ? _toolBar(context) : null,
      ),
    );
  }

  InputDecoration _plainField(String label) => InputDecoration(
    hintText: label,
    filled: false,
    contentPadding: const EdgeInsets.symmetric(vertical: 6),
    border: InputBorder.none,
    enabledBorder: InputBorder.none,
    focusedBorder: InputBorder.none,
  );

  Widget _saveBadge(ThemeData theme) {
    final dark = theme.brightness == Brightness.dark;
    final saved = !_saving && _saveError == null && _note != null;
    final label = _saveError != null
        ? 'Lỗi lưu'
        : _saving
        ? 'Đang lưu…'
        : saved
        ? 'Đã lưu'
        : 'Bản nháp';
    final scheme = theme.colorScheme;
    final foreground = saved
        ? (dark ? NotesColors.savedDark : NotesColors.savedLight)
        : (_saveError != null ? scheme.error : scheme.onSurfaceVariant);
    final background = saved
        ? (dark ? NotesColors.savedDarkSurface : NotesColors.savedLightSurface)
        : scheme.surfaceContainerHigh;
    return Chip(
      visualDensity: VisualDensity.compact,
      avatar: Icon(
        saved ? Icons.check_circle_outline : Icons.edit_outlined,
        size: 15,
        color: foreground,
      ),
      label: Text(label),
      labelStyle: theme.textTheme.labelMedium?.copyWith(color: foreground),
      side: BorderSide.none,
      backgroundColor: background,
    );
  }

  Widget _classificationChips(ThemeData theme) {
    final note = _note;
    return StreamBuilder<List<Subject>>(
      stream: _subjects,
      builder: (context, snapshot) {
        final subject = snapshot.data
            ?.where((subject) => subject.id == note?.subjectId)
            .firstOrNull;
        final tags = note?.tags ?? const <String>[];
        final onTap = widget.dependencies == null ? null : _classify;
        return Wrap(
          spacing: 7,
          runSpacing: 5,
          children: [
            ActionChip(
              avatar: Icon(
                Icons.menu_book_outlined,
                size: 15,
                color: theme.colorScheme.primary,
              ),
              label: Text(subject?.name ?? 'Môn học'),
              onPressed: onTap,
            ),
            if (tags.isEmpty)
              ActionChip(label: const Text('Thêm tag'), onPressed: onTap),
            for (final tag in tags)
              ActionChip(label: Text('# $tag'), onPressed: onTap),
          ],
        );
      },
    );
  }

  Widget _attachments(ThemeData theme) {
    return FutureBuilder<List<({String originalPath, String? croppedPath})>>(
      future: _images,
      builder: (context, snapshot) {
        final images = snapshot.data;
        if (images == null || images.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            Text('Tệp đính kèm', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final (index, image) in images.indexed)
              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.image_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  title: Text('Trang vở ${index + 1}'),
                  subtitle: Text(
                    image.croppedPath == null
                        ? 'Ảnh gốc'
                        : 'Ảnh gốc và ảnh đã cắt',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _viewImage(image),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _readingWidth(Widget child) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppSizes.readingMaxWidth),
      child: child,
    ),
  );

  Widget _toolBar(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SafeArea(
      top: false,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.brightness == Brightness.dark
              ? NotesColors.surface
              : Colors.white,
          border: Border(top: BorderSide(color: scheme.outlineVariant)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: _readingWidth(
            LayoutBuilder(
              builder: (context, constraints) {
                final stackLabels =
                    constraints.maxWidth < 300 ||
                    MediaQuery.textScalerOf(context).scale(14) > 21;
                return Row(
                  children: [
                    _tool(
                      scheme,
                      'Ảnh',
                      Icons.image_outlined,
                      _openImages,
                      stackLabels: stackLabels,
                    ),
                    const SizedBox(width: 6),
                    _tool(
                      scheme,
                      'Tóm tắt',
                      Icons.auto_awesome_outlined,
                      _openSummary,
                      stackLabels: stackLabels,
                      emphasized: true,
                    ),
                    const SizedBox(width: 6),
                    _tool(
                      scheme,
                      'Thêm',
                      Icons.more_horiz,
                      _openMore,
                      stackLabels: stackLabels,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _tool(
    ColorScheme scheme,
    String label,
    IconData icon,
    VoidCallback onTap, {
    required bool stackLabels,
    bool emphasized = false,
  }) {
    final style = TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      backgroundColor: emphasized
          ? scheme.primaryContainer
          : scheme.surfaceContainerHigh,
      foregroundColor: emphasized
          ? scheme.onPrimaryContainer
          : scheme.onSurfaceVariant,
    );
    final text = Text(label, textAlign: TextAlign.center);
    final symbol = Icon(icon, size: 17);
    return Expanded(
      child: stackLabels
          ? TextButton(
              style: style,
              onPressed: onTap,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  symbol,
                  const SizedBox(height: AppSpacing.xs),
                  text,
                ],
              ),
            )
          : TextButton.icon(
              style: style,
              onPressed: onTap,
              icon: symbol,
              label: text,
            ),
    );
  }
}

class _NoteImagePage extends StatefulWidget {
  const _NoteImagePage({required this.originalPath, required this.croppedPath});

  final String originalPath;
  final String? croppedPath;

  @override
  State<_NoteImagePage> createState() => _NoteImagePageState();
}

class _NoteImagePageState extends State<_NoteImagePage> {
  late bool _cropped = widget.croppedPath != null;
  late Future<Uint8List> _bytes = _readImage();

  Future<Uint8List> _readImage() =>
      XFile(_cropped ? widget.croppedPath! : widget.originalPath).readAsBytes();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ảnh quét'),
        actions: [
          if (widget.croppedPath != null)
            TextButton(
              onPressed: () => setState(() {
                _cropped = !_cropped;
                _bytes = _readImage();
              }),
              child: Text(_cropped ? 'Xem ảnh gốc' : 'Xem ảnh đã cắt'),
            ),
        ],
      ),
      body: Center(
        child: FutureBuilder<Uint8List>(
          future: _bytes,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text('Không mở được ảnh trên thiết bị.');
            }
            final bytes = snapshot.data;
            if (bytes == null) return const CircularProgressIndicator();
            return InteractiveViewer(
              child: Image.memory(
                bytes,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Text('Tệp ảnh không hợp lệ.'),
              ),
            );
          },
        ),
      ),
    );
  }
}
