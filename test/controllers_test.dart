import 'dart:async';

import 'package:desktop_app/controllers/auth_controller.dart';
import 'package:desktop_app/controllers/gameplay_highlights_controller.dart';
import 'package:desktop_app/controllers/profile_controller.dart';
import 'package:desktop_app/controllers/video_editor_controller.dart';
import 'package:desktop_app/controllers/workflow_controller.dart';
import 'package:desktop_app/models/editing_profile.dart';
import 'package:desktop_app/models/gameplay_highlight.dart';
import 'package:desktop_app/models/video_editing_tag.dart';
import 'package:desktop_app/models/video_editor_data.dart';
import 'package:desktop_app/models/workflow_selection.dart';
import 'package:desktop_app/services/google_auth_service.dart';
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
  test('AudioAlignmentSummary reports the detected music offset', () {
    final summary = AudioAlignmentSummary.fromJson({
      'matched': true,
      'offset_seconds': 70.0,
      'confidence': 0.9,
      'video_offset_seconds': 67.0,
    });

    expect(summary.statusMessage, contains('01:07'));
    expect(summary.statusMessage, contains('01:10'));
    expect(summary.statusMessage, contains('90%'));
  });

  test('AudioAlignmentSummary distinguishes a manually selected fragment', () {
    final summary = AudioAlignmentSummary.fromJson({
      'matched': true,
      'offset_seconds': 70.0,
      'video_offset_seconds': 67.0,
      'confidence': null,
      'manually_selected': true,
    });

    expect(summary.statusMessage, contains('elegido manualmente'));
    expect(summary.statusMessage, contains('01:07'));
    expect(summary.statusMessage, contains('01:10'));
  });

  group('AuthController', () {
    test('restores a saved session', () async {
      final controller = AuthController(
        service: FakeGoogleAuthService(restoredSession: _testSession),
      );

      await controller.initialize();

      expect(controller.session?.user.email, 'dancer@example.com');
      expect(controller.isInitializing, isFalse);
      controller.dispose();
    });

    test('clears the session on sign out', () async {
      final service = FakeGoogleAuthService(restoredSession: _testSession);
      final controller = AuthController(service: service);
      await controller.initialize();

      await controller.signOut();

      expect(controller.session, isNull);
      expect(service.signedOut, isTrue);
      controller.dispose();
    });
  });

  group('WorkflowController', () {
    test('only enables TikTok dance and resets dependent selections', () {
      final controller = WorkflowController();

      for (final platform in PublishingPlatform.values) {
        controller.selectPlatform(platform);
        for (final category in VideoCategory.values) {
          expect(
            controller.isAvailable(category),
            category == VideoCategory.gaming ||
                (platform == PublishingPlatform.tikTok &&
                    category == VideoCategory.dance),
          );
        }
      }

      controller.selectPlatform(PublishingPlatform.tikTok);
      expect(controller.selectCategory(VideoCategory.dance), isTrue);
      controller.selectPlatform(PublishingPlatform.instagram);
      expect(controller.selectedCategory, isNull);
      expect(controller.selectCategory(VideoCategory.dance), isFalse);
      controller.selectPlatform(PublishingPlatform.tikTok);
      expect(controller.selectCategory(VideoCategory.gaming), isTrue);
      expect(controller.isEditorReady, isFalse);
      expect(controller.selectGame(GamePreset.arcRaiders), isTrue);
      expect(controller.isEditorReady, isTrue);
      expect(controller.selectedWorkflowId, 'tiktok_arc_raiders');
      controller.dispose();
    });
  });

  group('GameplayHighlightsController', () {
    test(
      'limits batches, uploads clips, and renders selected moments',
      () async {
        final service = FakeGameplayHighlightsService();
        final controller = GameplayHighlightsController(service: service);

        expect(
          controller.setClips(
            List.generate(
              11,
              (index) => GameplayClip(
                path: 'clip-$index.mp4',
                filename: 'clip-$index.mp4',
              ),
            ),
          ),
          isFalse,
        );
        expect(controller.clips, isEmpty);

        controller.setClips(const [
          GameplayClip(path: 'arc.mp4', filename: 'arc.mp4'),
        ]);
        await controller.analyze(
          accessToken: 'test-token',
          platform: PublishingPlatform.tikTok,
        );
        expect(controller.clips.single.videoId, 'video-1');
        expect(controller.selectedMoments, hasLength(1));
        expect(controller.title, 'ARC RAIDERS: Acción intensa');
        await controller.uploadAudioTrack(
          path: 'music.mp3',
          filename: 'music.mp3',
          accessToken: 'test-token',
        );
        await controller.findAudioAlignmentCandidates('test-token');
        expect(controller.audioAlignmentCandidates, hasLength(2));
        expect(
          controller.selectedAudioAlignmentCandidate?.videoOffsetSeconds,
          67,
        );
        controller.selectAudioAlignmentCandidate(
          controller.audioAlignmentCandidates.last,
        );

        service.pendingRender = Completer<GameplayRenderResult>();
        final renderTask = controller.render(
          accessToken: 'test-token',
          platform: PublishingPlatform.tikTok,
        );
        expect(controller.isBusy, isTrue);
        expect(controller.isRendering, isTrue);
        expect(controller.status, contains('Renderizando'));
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
            socialCaption: 'ARC RAIDERS\n\n#ARCRaiders #Gaming',
          ),
        );
        await renderTask;
        expect(controller.isRendering, isFalse);
        expect(controller.renderResult?.momentCount, 1);
        expect(service.lastAudioTrackId, 'audio-game');
        expect(service.lastAudioAlignmentOffsetSeconds, 92);
        expect(controller.renderResult?.socialCaption, contains('#ARCRaiders'));
        expect(
          controller.renderResult?.thumbnailPath,
          contains('thumbnail.jpg'),
        );
        controller.dispose();
      },
    );
  });

  group('VideoEditorController', () {
    test('stores the imported video and reports health results', () async {
      final service = FakeVideoEditorService();
      final controller = VideoEditorController(service: service);

      await controller.checkServer();
      expect(controller.status, 'ok — test');

      await controller.importVideo('dance.mp4', 'dance.mp4');
      expect(controller.lastVideoId, 'video-1');
      expect(controller.status, contains('dance.mp4'));
      await controller.createEditPlan('test-token', 'tiktok_arc_raiders');
      expect(service.lastWorkflowId, 'tiktok_arc_raiders');
      controller.dispose();
    });

    test('passes selected editing tags only for dance workflows', () async {
      final service = FakeVideoEditorService();
      final controller = VideoEditorController(service: service);
      controller.setEditingTag(VideoEditingTag.glitch, true);

      await controller.importVideo('dance.mp4', 'dance.mp4');
      await controller.createEditPlan('test-token', 'tiktok_dance');
      expect(service.lastEditingTags, ['motion_tracking', 'glitch']);

      await controller.createEditPlan('test-token', 'tiktok_arc_raiders');
      expect(service.lastEditingTags, isEmpty);
      controller.dispose();
    });

    test(
      'separates music and attaches the track to the rendered draft',
      () async {
        final service = FakeVideoEditorService();
        service.audioAlignment = const AudioAlignmentSummary(
          matched: true,
          offsetSeconds: 1.25,
          confidence: 0.9,
        );
        final controller = VideoEditorController(service: service);

        await controller.importVideo('dance.mp4', 'dance.mp4');
        await controller.separateMusic('test-token');
        await controller.renderDraft(
          'test-token',
          'tiktok_dance',
          outputName: 'Mi baile final',
        );

        expect(controller.selectedAudioTrack?.id, 'audio-separated');
        expect(service.lastAudioTrackId, 'audio-separated');
        expect(service.lastOutputName, 'Mi baile final');
        expect(controller.socialCaption, contains('#Dance'));
        expect(controller.status, contains('se omiten 1.25 s'));
        controller.dispose();
      },
    );

    test(
      'allows listening selection to override automatic render alignment',
      () async {
        final service = FakeVideoEditorService();
        final controller = VideoEditorController(service: service);

        await controller.importVideo('dance.mp4', 'dance.mp4');
        await controller.uploadAudioTrack(
          'music.mp3',
          'music.mp3',
          'test-token',
        );
        await controller.findAudioAlignmentCandidates('test-token');
        expect(controller.localAudioTrackPath, 'music.mp3');
        expect(
          controller.selectedAudioAlignmentCandidate?.videoOffsetSeconds,
          67,
        );
        controller.selectAudioAlignmentCandidate(
          controller.audioAlignmentCandidates.last,
        );

        await controller.renderDraft('test-token', 'tiktok_dance');

        expect(service.lastAudioTrackId, 'audio-1');
        expect(service.lastAudioAlignmentOffsetSeconds, 92);
        expect(controller.status, contains('draft.mp4'));
        controller.dispose();
      },
    );
  });

  group('ProfileController', () {
    test('loads and saves profile changes through its service', () async {
      final controller = ProfileController(service: FakeProfileService());
      await controller.load();
      expect(controller.profiles, hasLength(1));

      await controller.save(
        name: 'Rostro fluido',
        description: 'Seguimiento estable',
        settings: const EditingProfileSettings(),
      );

      expect(controller.profiles, hasLength(2));
      expect(controller.profiles.last.name, 'Rostro fluido');
      expect(controller.error, isNull);
      controller.dispose();
    });
  });
}
