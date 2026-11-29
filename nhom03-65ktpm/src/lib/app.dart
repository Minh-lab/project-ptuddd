import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/app_dependencies.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/bloc/auth_cubit.dart';
import 'features/auth/presentation/pages/auth_gate.dart';
import 'features/notes/presentation/pages/shared_note_page.dart';

/// Widget gốc của SmartNote.
class SmartNoteApp extends StatefulWidget {
  const SmartNoteApp({
    required this.dependencies,
    this.initialLink,
    this.linkStream,
    super.key,
  });

  final AppDependencies dependencies;
  final Uri? initialLink;
  final Stream<Uri>? linkStream;

  @override
  State<SmartNoteApp> createState() => _SmartNoteAppState();
}

class _SmartNoteAppState extends State<SmartNoteApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription<Uri>? _linkSubscription;
  String? _activeShare;
  ThemeMode _themeMode = ThemeMode.light;

  @override
  void initState() {
    super.initState();
    _linkSubscription = widget.linkStream?.listen(_openShare);
    final initialLink = widget.initialLink;
    if (initialLink != null) _openShare(initialLink);
  }

  void _openShare(Uri uri) {
    if (uri.scheme != 'smartnote' ||
        uri.host != 'share' ||
        uri.pathSegments.length != 1) {
      return;
    }
    final shareId = uri.pathSegments.single;
    if (shareId.isEmpty || shareId == _activeShare) return;
    _activeShare = shareId;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || _activeShare != shareId) return;
      await _navigatorKey.currentState?.push<void>(
        MaterialPageRoute<void>(
          builder: (_) => SharedNoteGate(
            dependencies: widget.dependencies,
            shareId: shareId,
          ),
        ),
      );
      if (_activeShare == shareId) _activeShare = null;
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    unawaited(_linkSubscription?.cancel());
    super.dispose();
  }

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.dark
          ? ThemeMode.light
          : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    // AuthCubit được provide **trên** MaterialApp để mọi route (kể cả route
    // được push sau này như màn đăng ký) đều đọc được; nếu đặt bên trong
    // `home:` thì route mới sẽ không thấy provider.
    return BlocProvider<AuthCubit>(
      create: (BuildContext context) =>
          AuthCubit(widget.dependencies.authRepository)..start(),
      child: MaterialApp(
        navigatorKey: _navigatorKey,
        title: 'SmartNote',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: _themeMode,
        home: AuthGate(
          dependencies: widget.dependencies,
          onThemeChanged: _toggleTheme,
        ),
      ),
    );
  }
}
