import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'controllers/auth_controller.dart';
import 'controllers/gameplay_highlights_controller.dart';
import 'controllers/video_editor_controller.dart';
import 'controllers/workflow_controller.dart';
import 'core/app_config.dart';
import 'models/workflow_selection.dart';
import 'screens/login_screen.dart';
import 'screens/arc_raiders_highlights_screen.dart';
import 'screens/video_editor_screen.dart';
import 'screens/workflow_selection_screens.dart';
import 'services/google_auth_service.dart';
import 'services/gameplay_highlights_service.dart';
import 'services/video_editor_service.dart';

void main() {
  runApp(const ElianDanceApp());
}

class ElianDanceApp extends StatelessWidget {
  const ElianDanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF8A78FF);
    return MaterialApp(
      title: 'ElianDance AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: accent,
          brightness: Brightness.dark,
          surface: const Color(0xFF151827),
        ),
        scaffoldBackgroundColor: const Color(0xFF090B14),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          foregroundColor: Colors.white,
        ),
      ),
      home: const AppShell(),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({
    this.authController,
    this.workflowController,
    this.videoEditorController,
    this.gameplayHighlightsController,
    super.key,
  });

  final AuthController? authController;
  final WorkflowController? workflowController;
  final VideoEditorController? videoEditorController;
  final GameplayHighlightsController? gameplayHighlightsController;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late final AuthController _authController;
  late final WorkflowController _workflowController;
  late final VideoEditorController _videoEditorController;
  late final GameplayHighlightsController _gameplayHighlightsController;
  GoogleSession? _previousSession;

  @override
  void initState() {
    super.initState();
    _authController =
        widget.authController ??
        AuthController(
          service: GoogleAuthService(baseUri: AppConfig.apiBaseUri),
        );
    _workflowController = widget.workflowController ?? WorkflowController();
    _videoEditorController =
        widget.videoEditorController ??
        VideoEditorController(
          service: HttpVideoEditorService(baseUri: AppConfig.apiBaseUri),
        );
    _gameplayHighlightsController =
        widget.gameplayHighlightsController ??
        GameplayHighlightsController(
          service: HttpGameplayHighlightsService(baseUri: AppConfig.apiBaseUri),
        );
    _previousSession = _authController.session;
    _authController.addListener(_handleAuthChange);
    unawaited(_authController.initialize());
  }

  void _handleAuthChange() {
    if (_previousSession != null && _authController.session == null) {
      _workflowController.reset();
      _gameplayHighlightsController.setClips([]);
    }
    _previousSession = _authController.session;
  }

  @override
  void dispose() {
    _authController
      ..removeListener(_handleAuthChange)
      ..dispose();
    _workflowController.dispose();
    _videoEditorController.dispose();
    _gameplayHighlightsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _authController,
      builder: (context, _) {
        if (_authController.isInitializing) {
          return const _LoadingScreen();
        }
        final session = _authController.session;
        if (session == null) {
          return LoginScreen(controller: _authController);
        }
        return AnimatedBuilder(
          animation: _workflowController,
          builder: (context, _) => _buildAuthenticatedView(session),
        );
      },
    );
  }

  Widget _buildAuthenticatedView(GoogleSession session) {
    final platform = _workflowController.selectedPlatform;
    final category = _workflowController.selectedCategory;

    if (platform == null) {
      return PlatformSelectionScreen(
        user: session.user,
        isBusy: _authController.isBusy,
        onSignOut: _authController.signOut,
        onSelectPlatform: _workflowController.selectPlatform,
      );
    }
    if (category == null) {
      return VideoCategorySelectionScreen(
        user: session.user,
        platform: platform,
        isBusy: _authController.isBusy,
        onSignOut: _authController.signOut,
        onBack: _workflowController.backToPlatforms,
        onSelectCategory: _workflowController.selectCategory,
      );
    }
    if (category == VideoCategory.gaming &&
        _workflowController.selectedGame == null) {
      return GameSelectionScreen(
        user: session.user,
        platform: platform,
        isBusy: _authController.isBusy,
        onSignOut: _authController.signOut,
        onBack: _workflowController.backToCategories,
        onSelectGame: _workflowController.selectGame,
      );
    }
    if (category == VideoCategory.gaming) {
      return ArcRaidersHighlightsScreen(
        user: session.user,
        accessToken: session.accessToken,
        platform: platform,
        controller: _gameplayHighlightsController,
        isBusy: _authController.isBusy,
        onSignOut: _authController.signOut,
        onBack: _workflowController.backToGameSelection,
      );
    }
    return VideoEditorScreen(
      user: session.user,
      accessToken: session.accessToken,
      controller: _videoEditorController,
      isBusy: _authController.isBusy,
      onSignOut: _authController.signOut,
      onBack: _workflowController.selectedGame == null
          ? _workflowController.backToCategories
          : _workflowController.backToGameSelection,
      platformLabel: platform.label,
      categoryLabel: category.label,
      workflowId: _workflowController.selectedWorkflowId,
      gamePreset: _workflowController.selectedGame,
      outputPreset: platform.outputPreset,
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF090B14),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome, size: 46, color: Color(0xFFB6A7FF)),
            SizedBox(height: 18),
            CircularProgressIndicator(),
            SizedBox(height: 14),
            Text(
              'Preparando tu estudio...',
              style: TextStyle(color: Color(0xFFB8B8CD)),
            ),
          ],
        ),
      ),
    );
  }
}
