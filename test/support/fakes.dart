import 'dart:async';
import 'dart:typed_data';

import 'package:desktop_app/models/editing_profile.dart';
import 'package:desktop_app/models/gameplay_highlight.dart';
import 'package:desktop_app/models/video_editor_data.dart';
import 'package:desktop_app/models/workflow_selection.dart';
import 'package:desktop_app/services/google_auth_service.dart';
import 'package:desktop_app/services/gameplay_highlights_service.dart';
import 'package:desktop_app/services/profile_service.dart';
import 'package:desktop_app/services/video_editor_service.dart';

class FakeGoogleAuthService extends GoogleAuthService {
  FakeGoogleAuthService({this.restoredSession, this.signInSession})
    : super(baseUri: Uri.parse('http://127.0.0.1:8000/'));

  GoogleSession? restoredSession;
  GoogleSession? signInSession;
  bool signedOut = false;

  @override
  Future<GoogleSession?> restoreSession() async => restoredSession;

  @override
  Future<GoogleSession> signIn() async {
    final session = signInSession;
    if (session == null) {
      throw StateError('No se configuró la sesión de prueba.');
    }
    return session;
  }

  @override
  Future<void> signOut(String accessToken) async {
    signedOut = true;
  }
}

class FakeVideoEditorService implements VideoEditorService {
  String? lastWorkflowId;
  String? lastAudioTrackId;
  List<String> lastEditingTags = const [];
  AudioAlignmentSummary? audioAlignment;
  double? lastAudioAlignmentOffsetSeconds;
  String? lastOutputName;

  @override
  Future<ServerHealth> checkServer() async {
    return const ServerHealth(status: 'ok', engine: 'test');
  }

  @override
  Future<ImportedVideo> importVideo(
    String? path,
    String filename, {
    Stream<Uint8List>? fileStream,
    int? fileLength,
  }) async {
    return ImportedVideo(id: 'video-1', filename: filename, sizeBytes: 120);
  }

  @override
  Future<AudioTrack> uploadAudioTrack(
    String? path,
    String filename,
    String accessToken, {
    Stream<Uint8List>? fileStream,
    int? fileLength,
  }) async {
    return AudioTrack(id: 'audio-1', filename: filename, sizeBytes: 120);
  }

  @override
  Future<List<AudioAlignmentCandidate>> findAudioAlignmentCandidates(
    String videoId,
    String audioTrackId,
    String accessToken,
  ) async {
    return const [
      AudioAlignmentCandidate(
        videoOffsetSeconds: 67,
        peakConfidence: 0.9,
        contentSimilarity: 0.8,
        confidence: 0.865,
      ),
      AudioAlignmentCandidate(
        videoOffsetSeconds: 92,
        peakConfidence: 0.88,
        contentSimilarity: 0.7,
        confidence: 0.817,
      ),
    ];
  }

  @override
  Future<AudioTrack> separateMusic(String videoId, String accessToken) async {
    return const AudioTrack(
      id: 'audio-separated',
      filename: 'dance_music.wav',
      sizeBytes: 240,
      note: 'Separación aproximada.',
    );
  }

  @override
  Future<VideoMetadata> readMetadata(String videoId) async {
    return const VideoMetadata(
      durationSeconds: 8,
      width: 1080,
      height: 1920,
      fps: 30,
      codec: 'h264',
      audioCodec: 'aac',
    );
  }

  @override
  Future<DanceAnalysisSummary> analyzeDance(String videoId) async {
    return const DanceAnalysisSummary(
      framesSampled: 10,
      posesDetected: 9,
      detectionRate: 0.9,
      faceDetectedFrames: 8,
      faceDetectionRate: 0.8,
      averageMotion: 0.2,
    );
  }

  @override
  Future<MusicAnalysisSummary> analyzeMusic(String videoId) async {
    return const MusicAnalysisSummary(
      durationSeconds: 8,
      tempoBpm: 120,
      beatCount: 16,
      onsetCount: 30,
    );
  }

  @override
  Future<EditPlanSummary> createEditPlan(
    String videoId,
    String accessToken,
    String workflowId,
    List<String> editingTags,
  ) async {
    lastWorkflowId = workflowId;
    lastEditingTags = editingTags;
    return const EditPlanSummary(
      styleProfile: 'dance',
      editingProfileName: 'Smooth face tracking',
      targetWidth: 1080,
      targetHeight: 1920,
      layout: 'portrait_face_tracking',
      cutCount: 3,
      segmentCount: 4,
      detectedFrames: 8,
      samples: 10,
    );
  }

  @override
  Future<RenderSummary> renderDraft(
    String videoId,
    String accessToken,
    String workflowId,
    List<String> editingTags,
    String? audioTrackId, {
    double? audioAlignmentOffsetSeconds,
    String? outputName,
  }) async {
    lastWorkflowId = workflowId;
    lastEditingTags = editingTags;
    lastAudioTrackId = audioTrackId;
    lastAudioAlignmentOffsetSeconds = audioAlignmentOffsetSeconds;
    lastOutputName = outputName;
    return RenderSummary(
      relativePath: 'draft.mp4',
      editingProfileName: 'Smooth face tracking',
      width: 1080,
      height: 1920,
      layout: 'portrait_face_tracking',
      cutCount: 3,
      detectedFrames: 8,
      samples: 10,
      mode: 'face',
      encoder: 'libx264',
      fallbackReason: null,
      warnings: [],
      socialCaption: 'Descripción de prueba\n\n#Dance',
      audioAlignment: audioAlignment,
    );
  }
}

class FakeGameplayHighlightsService implements GameplayHighlightsService {
  int _nextVideoId = 0;
  GameplayHighlightsAnalysis analysis = const GameplayHighlightsAnalysis(
    moments: [
      GameplayMoment(
        id: 'moment-1',
        videoId: 'video-1',
        filename: 'arc-raiders.mp4',
        type: GameplayMomentType.action,
        startSeconds: 2,
        endSeconds: 12,
        eventTimeSeconds: 6,
        confidence: 0.8,
      ),
    ],
    suggestedTitle: 'ARC RAIDERS: Acción intensa',
    notes: ['Revisa los candidatos antes de exportar.'],
  );
  GameplayRenderResult? lastRenderResult;
  Completer<GameplayRenderResult>? pendingRender;
  String? lastAudioTrackId;
  double? lastAudioAlignmentOffsetSeconds;

  @override
  Future<ImportedVideo> uploadClip(
    String? path,
    String filename, {
    Stream<Uint8List>? fileStream,
    int? fileLength,
  }) async {
    _nextVideoId++;
    return ImportedVideo(
      id: 'video-$_nextVideoId',
      filename: filename,
      sizeBytes: 120,
    );
  }

  @override
  Future<AudioTrack> uploadAudioTrack(
    String? path,
    String filename,
    String accessToken, {
    Stream<Uint8List>? fileStream,
    int? fileLength,
  }) async {
    return AudioTrack(id: 'audio-game', filename: filename, sizeBytes: 240);
  }

  @override
  Future<List<AudioAlignmentCandidate>> findAudioAlignmentCandidates(
    String videoId,
    String audioTrackId,
    String accessToken,
  ) async {
    return const [
      AudioAlignmentCandidate(
        videoOffsetSeconds: 67,
        peakConfidence: 0.9,
        contentSimilarity: 0.8,
        confidence: 0.865,
      ),
      AudioAlignmentCandidate(
        videoOffsetSeconds: 92,
        peakConfidence: 0.88,
        contentSimilarity: 0.7,
        confidence: 0.817,
      ),
    ];
  }

  @override
  Future<AudioTrack> separateMusic(String videoId, String accessToken) async {
    return const AudioTrack(
      id: 'audio-game-separated',
      filename: 'arc_music.wav',
      sizeBytes: 240,
      note: 'Separación aproximada.',
    );
  }

  @override
  Future<GameplayHighlightsAnalysis> analyze({
    required List<GameplayClip> clips,
    required String accessToken,
    required PublishingPlatform platform,
  }) async {
    return analysis;
  }

  @override
  Future<GameplayRenderResult> render({
    required List<GameplayClip> clips,
    required List<GameplayMoment> moments,
    required String title,
    required String accessToken,
    required PublishingPlatform platform,
    required String? audioTrackId,
    double? audioAlignmentOffsetSeconds,
  }) async {
    lastAudioTrackId = audioTrackId;
    lastAudioAlignmentOffsetSeconds = audioAlignmentOffsetSeconds;
    final pending = pendingRender;
    if (pending != null) return pending.future;
    return lastRenderResult = GameplayRenderResult(
      title: title.isEmpty ? 'ARC RAIDERS: Acción intensa' : title,
      platform: platform,
      editDate: '2026-03-19',
      folder: 'storage/processed_videos/2026-03-19/tiktok',
      relativePath: 'storage/processed_videos/2026-03-19/tiktok/arc.mp4',
      thumbnailPath:
          'storage/processed_videos/2026-03-19/tiktok/arc_thumbnail.jpg',
      momentCount: moments.length,
      durationSeconds: 10,
      width: platform.outputPreset.width,
      height: platform.outputPreset.height,
      encoder: 'libx264',
      sizeBytes: 1024,
      socialCaption: '$title\n\n#ARCRaiders #Gaming',
    );
  }
}

class FakeProfileService extends ProfileService {
  FakeProfileService()
    : super(
        baseUri: Uri.parse('http://127.0.0.1:8000/'),
        accessToken: 'test-token',
      );

  final List<EditingProfile> _profiles = [
    const EditingProfile(
      id: 'profile-1',
      name: 'Perfil inicial',
      description: '',
      settings: EditingProfileSettings(),
      isActive: true,
    ),
  ];

  @override
  Future<ProfileCollection> load() async {
    return ProfileCollection(
      profiles: List.unmodifiable(_profiles),
      activeProfileId: _profiles.first.id,
    );
  }

  @override
  Future<void> create({
    required String name,
    required String description,
    required EditingProfileSettings settings,
  }) async {
    _profiles.add(
      EditingProfile(
        id: 'profile-${_profiles.length + 1}',
        name: name,
        description: description,
        settings: settings,
        isActive: false,
      ),
    );
  }

  @override
  Future<void> update({
    required String id,
    required String name,
    required String description,
    required EditingProfileSettings settings,
  }) async {
    final index = _profiles.indexWhere((profile) => profile.id == id);
    final current = _profiles[index];
    _profiles[index] = EditingProfile(
      id: id,
      name: name,
      description: description,
      settings: settings,
      isActive: current.isActive,
    );
  }

  @override
  Future<void> activate(String id) async {
    for (var index = 0; index < _profiles.length; index++) {
      final current = _profiles[index];
      _profiles[index] = EditingProfile(
        id: current.id,
        name: current.name,
        description: current.description,
        settings: current.settings,
        isActive: current.id == id,
      );
    }
  }

  @override
  Future<void> delete(String id) async {
    _profiles.removeWhere((profile) => profile.id == id);
  }
}
