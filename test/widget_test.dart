import 'dart:async';

import 'package:desktop_app/controllers/auth_controller.dart';
import 'package:desktop_app/controllers/gameplay_highlights_controller.dart';
import 'package:desktop_app/controllers/video_editor_controller.dart';
import 'package:desktop_app/main.dart';
import 'package:desktop_app/models/gameplay_highlight.dart';
import 'package:desktop_app/models/video_editing_tag.dart';
import 'package:desktop_app/models/workflow_selection.dart';
import 'package:desktop_app/screens/arc_raiders_highlights_screen.dart';
import 'package:desktop_app/services/google_auth_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

const _testSession = GoogleSession(
  accessToken: 'test-token',
  user: GoogleUser(
    googleSub: 'google-sub',
    email: 'dancer@example.com',
    displayName: 'Dancer',
  ),
);

void main() {
  testWidgets('shows render progress until the montage is ready', (
    tester,
  ) async {
    final service = FakeGameplayHighlightsService()
      ..pendingRender = Completer<GameplayRenderResult>();
    final controller = GameplayHighlightsController(service: service);
    controller
      ..setClips(const [
        GameplayClip(path: 'arc.mp4', filename: 'arc.mp4', videoId: 'video-1'),
      ])
      ..moments = const [
        GameplayMoment(
          id: 'moment-1',
          videoId: 'video-1',
          filename: 'arc.mp4',
          type: GameplayMomentType.action,
          startSeconds: 2,
          endSeconds: 12,
          eventTimeSeconds: 6,
          confidence: 0.8,
        ),
      ]
      ..selectedMomentIds = {'moment-1'}
      ..title = 'ARC RAIDERS: Acción intensa';

    await tester.pumpWidget(
      MaterialApp(
        home: ArcRaidersHighlightsScreen(
          user: _testSession.user,
          accessToken: _testSession.accessToken,
          platform: PublishingPlatform.tikTok,
          controller: controller,
          isBusy: false,
          onSignOut: () {},
          onBack: () {},
        ),
      ),
    );
    await tester.ensureVisible(find.text('Crear montaje para TikTok'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Crear montaje para TikTok'));
    await tester.pump();

    expect(find.text('Creando montaje...'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    service.pendingRender!.complete(
      const GameplayRenderResult(
        title: 'ARC RAIDERS: Acción intensa',
        platform: PublishingPlatform.tikTok,
        editDate: '2026-03-19',
        folder: 'storage/processed_videos/2026-03-19/tiktok',
        relativePath: 'storage/processed_videos/2026-03-19/tiktok/arc.mp4',
        thumbnailPath:
            'storage/processed_videos/2026-03-19/tiktok/arc_thumbnail.jpg',
        momentCount: 1,
        durationSeconds: 10,
        width: 1080,
        height: 1920,
        encoder: 'libx264',
        sizeBytes: 1024,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Montaje terminado'), findsOneWidget);
    controller.dispose();
  });

  testWidgets('shows only the branded login before Google sign-in', (
    tester,
  ) async {
    final authService = FakeGoogleAuthService(signInSession: _testSession);
    final authController = AuthController(service: authService);
    await tester.pumpWidget(
      MaterialApp(
        home: AppShell(
          authController: authController,
          videoEditorController: VideoEditorController(
            service: FakeVideoEditorService(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Continuar con Google'), findsOneWidget);
    expect(find.text('¿Dónde quieres publicar?'), findsNothing);
    expect(find.text('Importar video'), findsNothing);

    await tester.ensureVisible(find.text('Continuar con Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar con Google'));
    await tester.pumpAndSettle();

    expect(find.text('¿Dónde quieres publicar?'), findsOneWidget);
    expect(find.text('TikTok'), findsOneWidget);
    expect(find.text('YouTube'), findsOneWidget);
    expect(find.text('Instagram'), findsOneWidget);
  });

  testWidgets('routes TikTok dance to the existing editor', (tester) async {
    final authController = AuthController(
      service: FakeGoogleAuthService(restoredSession: _testSession),
    );
    final videoEditorController = VideoEditorController(
      service: FakeVideoEditorService(),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: AppShell(
          authController: authController,
          videoEditorController: videoEditorController,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('TikTok'));
    await tester.pumpAndSettle();
    expect(find.text('¿Qué tipo de video vas a crear?'), findsOneWidget);
    expect(find.text('Baile'), findsOneWidget);
    expect(find.text('Videojuegos'), findsOneWidget);
    expect(find.text('PRÓXIMAMENTE'), findsOneWidget);

    await tester.tap(find.text('Abrir editor'));
    await tester.pumpAndSettle();

    expect(find.text('Tu estudio de edición'), findsOneWidget);
    expect(find.text('Crear plan de edición'), findsOneWidget);
    expect(find.text('Renderizar video final'), findsOneWidget);
    expect(find.text('Analizar movimiento'), findsOneWidget);
    expect(find.text('Perfiles'), findsOneWidget);
    expect(find.text('Seguimiento de movimiento'), findsOneWidget);
    expect(find.text('Glitch sincronizado'), findsOneWidget);
    expect(find.text('Inicio y gancho'), findsOneWidget);
    expect(find.text('Transiciones'), findsOneWidget);
    expect(find.text('Color y textura'), findsOneWidget);
    expect(find.text('Flash de apertura'), findsOneWidget);
    await videoEditorController.importVideo('local.mp4', 'My dance.mp4');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Renderizar video final'));
    await tester.tap(find.text('Renderizar video final'));
    await tester.pumpAndSettle();
    expect(find.text('Nombre del archivo'), findsOneWidget);
    expect(find.text('Renderizar'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('editing-tag-glitch')),
    );
    await tester.tap(find.byKey(const ValueKey('editing-tag-glitch')));
    await tester.pumpAndSettle();
    expect(
      videoEditorController.selectedEditingTags,
      contains(VideoEditingTag.glitch),
    );
  });

  testWidgets(
    'enables gameplay on YouTube and keeps other categories pending',
    (tester) async {
      final authController = AuthController(
        service: FakeGoogleAuthService(restoredSession: _testSession),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: AppShell(
            authController: authController,
            videoEditorController: VideoEditorController(
              service: FakeVideoEditorService(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('YouTube'));
      await tester.pumpAndSettle();

      expect(find.text('PRÓXIMAMENTE'), findsNWidgets(2));
      expect(find.text('Elegir juego'), findsOneWidget);
    },
  );

  testWidgets('configures ARC RAIDERS output for the selected platform', (
    tester,
  ) async {
    final authController = AuthController(
      service: FakeGoogleAuthService(restoredSession: _testSession),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: AppShell(
          authController: authController,
          videoEditorController: VideoEditorController(
            service: FakeVideoEditorService(),
          ),
          gameplayHighlightsController: GameplayHighlightsController(
            service: FakeGameplayHighlightsService(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('YouTube'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Elegir juego'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Configurar ARC RAIDERS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Configurar ARC RAIDERS'));
    await tester.pumpAndSettle();

    expect(find.text('ARC RAIDERS · MOMENTOS DESTACADOS'), findsOneWidget);
    expect(find.textContaining('1920 × 1080'), findsOneWidget);
    expect(find.text('Crear montaje para YouTube'), findsNothing);
  });

  testWidgets('opens the ARC RAIDERS highlight workflow for TikTok', (
    tester,
  ) async {
    final authController = AuthController(
      service: FakeGoogleAuthService(restoredSession: _testSession),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: AppShell(
          authController: authController,
          videoEditorController: VideoEditorController(
            service: FakeVideoEditorService(),
          ),
          gameplayHighlightsController: GameplayHighlightsController(
            service: FakeGameplayHighlightsService(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('TikTok'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Elegir juego'));
    await tester.pumpAndSettle();

    expect(find.text('ARC RAIDERS'), findsWidgets);
    expect(
      find.text('Gameplay para TikTok · 1080 × 1920 · 9:16'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('arc-raiders-artwork')), findsOneWidget);

    await tester.tap(find.text('Configurar ARC RAIDERS'));
    await tester.pumpAndSettle();

    expect(find.text('ARC RAIDERS · MOMENTOS DESTACADOS'), findsOneWidget);
    expect(find.text('1. Vídeos de origen'), findsOneWidget);
    expect(find.text('Analizar momentos'), findsOneWidget);
    expect(
      find.textContaining('10 vídeos, sin límite de duración'),
      findsOneWidget,
    );
  });
}
