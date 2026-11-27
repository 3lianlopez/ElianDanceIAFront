import 'package:flutter/foundation.dart';

import '../models/gameplay_highlight.dart';
import '../models/video_editor_data.dart';
import '../models/workflow_selection.dart';
import '../services/gameplay_highlights_service.dart';

class GameplayHighlightsController extends ChangeNotifier {
  GameplayHighlightsController({required this.service});

  final GameplayHighlightsService service;

  List<GameplayClip> clips = [];
  List<GameplayMoment> moments = [];
  List<String> analysisNotes = [];
  Set<String> selectedMomentIds = {};
  String title = '';
  String status = 'Elige hasta 10 vídeos de ARC RAIDERS.';
  AudioTrack? selectedAudioTrack;
  String? localAudioTrackPath;
  List<AudioAlignmentCandidate> audioAlignmentCandidates = [];
  AudioAlignmentCandidate? selectedAudioAlignmentCandidate;
  String? audioAlignmentVideoId;
  bool isBusy = false;
  bool isRendering = false;
  GameplayRenderResult? renderResult;
  bool _isDisposed = false;

  List<GameplayMoment> get selectedMoments =>
      moments.where((moment) => selectedMomentIds.contains(moment.id)).toList();

  void reportError(String message) {
    status = message;
    _notifyIfActive();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  bool setClips(List<GameplayClip> selectedClips) {
    if (selectedClips.length > 10) {
      status = 'Puedes seleccionar como máximo 10 vídeos.';
      _notifyIfActive();
      return false;
    }
    if (isBusy) return false;
    clips = List<GameplayClip>.of(selectedClips);
    moments = [];
    analysisNotes = [];
    selectedMomentIds = {};
    title = '';
    renderResult = null;
    audioAlignmentCandidates = [];
    selectedAudioAlignmentCandidate = null;
    audioAlignmentVideoId = null;
    status = clips.isEmpty
        ? 'Elige hasta 10 vídeos de ARC RAIDERS.'
        : '${clips.length} vídeo(s) listo(s), sin límite de duración.';
    _notifyIfActive();
    return true;
  }

  void removeClip(int index) {
    if (isBusy || index < 0 || index >= clips.length) return;
    clips = List<GameplayClip>.of(clips)..removeAt(index);
    moments = [];
    analysisNotes = [];
    selectedMomentIds = {};
    renderResult = null;
    audioAlignmentCandidates = [];
    selectedAudioAlignmentCandidate = null;
    audioAlignmentVideoId = null;
    status = '${clips.length} vídeo(s) en el lote.';
    _notifyIfActive();
  }

  Future<void> uploadAudioTrack({
    required String? path,
    required String filename,
    required String accessToken,
    Stream<Uint8List>? fileStream,
    int? fileLength,
    String? previewSource,
  }) async {
    if (isBusy) return;
    isBusy = true;
    status = 'Subiendo pista musical...';
    _notifyIfActive();
    try {
      selectedAudioTrack = await service.uploadAudioTrack(
        path,
        filename,
        accessToken,
        fileStream: fileStream,
        fileLength: fileLength,
      );
      localAudioTrackPath = previewSource ?? path;
      audioAlignmentCandidates = [];
      selectedAudioAlignmentCandidate = null;
      audioAlignmentVideoId = null;
      status = 'Pista seleccionada: ${selectedAudioTrack!.filename}.';
    } catch (exception) {
      status = 'No se pudo importar la pista musical: $exception';
    } finally {
      isBusy = false;
      _notifyIfActive();
    }
  }

  Future<void> findAudioAlignmentCandidates(String accessToken) async {
    if (isBusy) return;
    final selectedTrack = selectedAudioTrack;
    if (selectedTrack == null) {
      status = 'Elige una canción local antes de buscar fragmentos.';
      _notifyIfActive();
      return;
    }
    if (selectedMoments.isEmpty) {
      status = 'Selecciona momentos antes de buscar fragmentos.';
      _notifyIfActive();
      return;
    }
    final videoId = selectedMoments.first.videoId;
    isBusy = true;
    audioAlignmentCandidates = [];
    selectedAudioAlignmentCandidate = null;
    audioAlignmentVideoId = null;
    status = 'Buscando fragmentos que coincidan; puede tardar un momento...';
    _notifyIfActive();
    try {
      final candidates = await service.findAudioAlignmentCandidates(
        videoId,
        selectedTrack.id,
        accessToken,
      );
      audioAlignmentCandidates = candidates;
      audioAlignmentVideoId = candidates.isEmpty ? null : videoId;
      selectedAudioAlignmentCandidate = candidates.isEmpty
          ? null
          : candidates.first;
      status = candidates.isEmpty
          ? 'No se encontraron fragmentos con una coincidencia fiable.'
          : 'Se encontraron ${candidates.length} fragmentos. '
                'Se seleccionó automáticamente el primero; puedes '
                'escuchar y elegir otro.';
    } catch (exception) {
      status = 'No se pudieron buscar fragmentos de audio: $exception';
    } finally {
      isBusy = false;
      _notifyIfActive();
    }
  }

  void selectAudioAlignmentCandidate(AudioAlignmentCandidate candidate) {
    if (!audioAlignmentCandidates.contains(candidate)) return;
    selectedAudioAlignmentCandidate = candidate;
    status =
        'Fragmento seleccionado: ${candidate.formattedVideoOffset}. '
        'Se aplicará al render.';
    _notifyIfActive();
  }

  Future<void> separateMusic(String accessToken) async {
    if (isBusy) return;
    if (clips.isEmpty) {
      status = 'Selecciona un vídeo antes de separar su música.';
      _notifyIfActive();
      return;
    }

    isBusy = true;
    try {
      var sourceClip = clips.first;
      if (sourceClip.videoId == null) {
        status = 'Subiendo el primer vídeo para separar su música...';
        _notifyIfActive();
        final uploaded = await service.uploadClip(
          sourceClip.path,
          sourceClip.filename,
          fileStream: sourceClip.readStream?.call(),
          fileLength: sourceClip.sizeBytes,
        );
        sourceClip = sourceClip.copyWith(videoId: uploaded.id);
        clips[0] = sourceClip;
      }

      status = 'Separando la música localmente; puede tardar varios minutos...';
      _notifyIfActive();
      selectedAudioTrack = await service.separateMusic(
        sourceClip.videoId!,
        accessToken,
      );
      localAudioTrackPath = null;
      audioAlignmentCandidates = [];
      selectedAudioAlignmentCandidate = null;
      audioAlignmentVideoId = null;
      status =
          'Pista experimental lista: ${selectedAudioTrack!.filename}. '
          '${selectedAudioTrack!.note ?? ''}';
    } catch (exception) {
      status = 'No se pudo separar la música: $exception';
    } finally {
      isBusy = false;
      _notifyIfActive();
    }
  }

  void useOriginalAudio() {
    selectedAudioTrack = null;
    localAudioTrackPath = null;
    audioAlignmentCandidates = [];
    selectedAudioAlignmentCandidate = null;
    audioAlignmentVideoId = null;
    status = 'Se conservará el audio original de los clips.';
    _notifyIfActive();
  }

  Future<void> analyze({
    required String accessToken,
    required PublishingPlatform platform,
  }) async {
    if (isBusy) return;
    if (clips.isEmpty) {
      status = 'Selecciona al menos un vídeo.';
      _notifyIfActive();
      return;
    }

    isBusy = true;
    renderResult = null;
    try {
      for (var index = 0; index < clips.length; index++) {
        final clip = clips[index];
        if (clip.videoId != null) continue;
        status = 'Subiendo ${index + 1} de ${clips.length}: ${clip.filename}';
        _notifyIfActive();
        final uploaded = await service.uploadClip(
          clip.path,
          clip.filename,
          fileStream: clip.readStream?.call(),
          fileLength: clip.sizeBytes,
        );
        clips[index] = clip.copyWith(videoId: uploaded.id);
      }

      status = 'Analizando audio, acción y bengalas rojas...';
      _notifyIfActive();
      final analysis = await service.analyze(
        clips: clips,
        accessToken: accessToken,
        platform: platform,
      );
      moments = analysis.moments;
      selectedMomentIds = moments.map((moment) => moment.id).toSet();
      analysisNotes = analysis.notes;
      title = analysis.suggestedTitle;
      status = moments.isEmpty
          ? 'No se detectaron momentos claros. Prueba con otros vídeos.'
          : 'Se encontraron ${moments.length} momentos para revisar.';
    } catch (exception) {
      status = 'No se pudo analizar el lote: $exception';
    } finally {
      isBusy = false;
      _notifyIfActive();
    }
  }

  void toggleMoment(String momentId, bool selected) {
    if (isBusy) return;
    selectedMomentIds = Set<String>.of(selectedMomentIds);
    if (selected) {
      selectedMomentIds.add(momentId);
    } else {
      selectedMomentIds.remove(momentId);
    }
    final firstVideoId = selectedMoments.isEmpty
        ? null
        : selectedMoments.first.videoId;
    if (firstVideoId != audioAlignmentVideoId) {
      audioAlignmentCandidates = [];
      selectedAudioAlignmentCandidate = null;
      audioAlignmentVideoId = null;
    }
    renderResult = null;
    _notifyIfActive();
  }

  void updateTitle(String value) {
    title = value;
    renderResult = null;
    _notifyIfActive();
  }

  Future<void> render({
    required String accessToken,
    required PublishingPlatform platform,
  }) async {
    if (isBusy) return;
    if (selectedMoments.isEmpty) {
      status = 'Selecciona al menos un momento para montar el vídeo.';
      _notifyIfActive();
      return;
    }

    isBusy = true;
    isRendering = true;
    renderResult = null;
    status = selectedAudioTrack == null
        ? 'Renderizando montaje y miniatura. Puede tardar unos minutos...'
        : 'Renderizando el montaje y alineando la canción...';
    _notifyIfActive();
    try {
      renderResult = await service.render(
        clips: clips,
        moments: selectedMoments,
        title: title.trim(),
        accessToken: accessToken,
        platform: platform,
        audioTrackId: selectedAudioTrack?.id,
        audioAlignmentOffsetSeconds:
            selectedAudioAlignmentCandidate?.videoOffsetSeconds,
      );
      title = renderResult!.title;
      status = [
        'Montaje guardado en ${renderResult!.folder}.',
        ?renderResult!.audioAlignment?.statusMessage,
      ].join('\n');
    } catch (exception) {
      status = 'No se pudo renderizar el montaje: $exception';
    } finally {
      isBusy = false;
      isRendering = false;
      _notifyIfActive();
    }
  }

  void _notifyIfActive() {
    if (!_isDisposed) notifyListeners();
  }
}
