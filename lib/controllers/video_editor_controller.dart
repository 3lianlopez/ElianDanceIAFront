import 'package:flutter/foundation.dart';

import '../models/video_editing_tag.dart';
import '../models/video_editor_data.dart';
import '../services/video_editor_service.dart';

class VideoEditorController extends ChangeNotifier {
  VideoEditorController({required this.service});

  final VideoEditorService service;

  String status = 'Importa un vídeo para comenzar.';
  String? lastVideoId;
  String? lastVideoFilename;
  bool hasRenderedVideo = false;
  AudioTrack? selectedAudioTrack;
  String? localAudioTrackPath;
  List<AudioAlignmentCandidate> audioAlignmentCandidates = [];
  AudioAlignmentCandidate? selectedAudioAlignmentCandidate;
  String? socialCaption;
  bool isBusy = false;
  bool _isDisposed = false;
  final Set<VideoEditingTag> _selectedEditingTags = {
    VideoEditingTag.motionTracking,
  };

  Set<VideoEditingTag> get selectedEditingTags =>
      Set.unmodifiable(_selectedEditingTags);

  List<String> _editingTagValues(String workflowId) {
    if (workflowId != 'tiktok_dance') return [];
    return VideoEditingTag.values
        .where(_selectedEditingTags.contains)
        .map((tag) => tag.apiValue)
        .toList();
  }

  void setEditingTag(VideoEditingTag tag, bool selected) {
    if (selected) {
      _selectedEditingTags.add(tag);
    } else {
      _selectedEditingTags.remove(tag);
    }
    _notifyIfActive();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  void reportError(String message) {
    status = message;
    _notifyIfActive();
  }

  Future<void> checkServer() {
    return _run<ServerHealth>(
      'Conectando con el servidor local...',
      service.checkServer,
      (health) => '${health.status} — ${health.engine}',
    );
  }

  Future<void> importVideo(
    String? path,
    String filename, {
    Stream<Uint8List>? fileStream,
    int? fileLength,
  }) {
    return _run<ImportedVideo>(
      'Subiendo $filename...',
      () => service.importVideo(
        path,
        filename,
        fileStream: fileStream,
        fileLength: fileLength,
      ),
      (video) {
        lastVideoId = video.id;
        lastVideoFilename = video.filename;
        hasRenderedVideo = false;
        socialCaption = null;
        audioAlignmentCandidates = [];
        selectedAudioAlignmentCandidate = null;
        return 'Vídeo recibido: ${video.filename} '
            '(${video.sizeBytes} bytes).';
      },
    );
  }

  Future<void> uploadAudioTrack(
    String? path,
    String filename,
    String accessToken, {
    Stream<Uint8List>? fileStream,
    int? fileLength,
    String? previewSource,
  }) {
    return _run<AudioTrack>(
      'Subiendo pista musical...',
      () => service.uploadAudioTrack(
        path,
        filename,
        accessToken,
        fileStream: fileStream,
        fileLength: fileLength,
      ),
      (track) {
        selectedAudioTrack = track;
        localAudioTrackPath = previewSource ?? path;
        audioAlignmentCandidates = [];
        selectedAudioAlignmentCandidate = null;
        return 'Pista seleccionada: ${track.filename}.';
      },
    );
  }

  Future<void> findAudioAlignmentCandidates(String accessToken) {
    final videoId = lastVideoId;
    final track = selectedAudioTrack;
    if (videoId == null) return _showError('Importa un vídeo primero.');
    if (track == null) return _showError('Elige una canción local primero.');
    return _run<List<AudioAlignmentCandidate>>(
      'Buscando fragmentos que coincidan; puede tardar un momento...',
      () =>
          service.findAudioAlignmentCandidates(videoId, track.id, accessToken),
      (candidates) {
        audioAlignmentCandidates = candidates;
        selectedAudioAlignmentCandidate = candidates.isEmpty
            ? null
            : candidates.first;
        return candidates.isEmpty
            ? 'No se encontraron fragmentos con una coincidencia fiable.'
            : 'Se encontraron ${candidates.length} fragmentos. '
                  'Se seleccionó automáticamente el primero; puedes '
                  'escuchar y elegir otro.';
      },
    );
  }

  void selectAudioAlignmentCandidate(AudioAlignmentCandidate candidate) {
    if (!audioAlignmentCandidates.contains(candidate)) return;
    selectedAudioAlignmentCandidate = candidate;
    status =
        'Fragmento seleccionado: ${candidate.formattedVideoOffset}. '
        'Se aplicará al render.';
    _notifyIfActive();
  }

  Future<void> separateMusic(String accessToken) {
    final videoId = lastVideoId;
    if (videoId == null) return _showError('Importa un vídeo primero.');
    return _run<AudioTrack>(
      'Separando la música localmente; puede tardar varios minutos...',
      () => service.separateMusic(videoId, accessToken),
      (track) {
        selectedAudioTrack = track;
        localAudioTrackPath = null;
        audioAlignmentCandidates = [];
        selectedAudioAlignmentCandidate = null;
        return 'Pista experimental lista: ${track.filename}. '
            '${track.note ?? ''}';
      },
    );
  }

  void useOriginalAudio() {
    selectedAudioTrack = null;
    localAudioTrackPath = null;
    audioAlignmentCandidates = [];
    selectedAudioAlignmentCandidate = null;
    status = 'Se conservará el audio original del vídeo.';
    _notifyIfActive();
  }

  Future<void> readMetadata() {
    final videoId = lastVideoId;
    if (videoId == null) return _showError('Importa un vídeo primero.');
    return _run<VideoMetadata>(
      'Leyendo metadatos con ffprobe...',
      () => service.readMetadata(videoId),
      (metadata) => [
        'Duración: ${metadata.durationSeconds?.toStringAsFixed(2) ?? 'No disponible'} s',
        'Resolución: ${metadata.width ?? '—'} × ${metadata.height ?? '—'}',
        'FPS: ${metadata.fps?.toStringAsFixed(2) ?? 'No disponible'}',
        'Códec de vídeo: ${metadata.codec ?? 'No disponible'}',
        'Audio: ${metadata.audioCodec ?? 'No detectado'}',
      ].join('\n'),
    );
  }

  Future<void> analyzeDance() {
    final videoId = lastVideoId;
    if (videoId == null) return _showError('Importa un vídeo primero.');
    return _run<DanceAnalysisSummary>(
      'Analizando movimiento corporal...',
      () => service.analyzeDance(videoId),
      (summary) => [
        'Fotogramas analizados: ${summary.framesSampled}',
        'Poses detectadas: ${summary.posesDetected}',
        'Detección corporal: ${(summary.detectionRate * 100).toStringAsFixed(1)}%',
        'Rostro detectado en ${summary.faceDetectedFrames} muestras '
            '(${(summary.faceDetectionRate * 100).toStringAsFixed(1)}%)',
        'Movimiento medio: ${summary.averageMotion?.toStringAsFixed(4) ?? 'No disponible'}',
      ].join('\n'),
    );
  }

  Future<void> analyzeMusic() {
    final videoId = lastVideoId;
    if (videoId == null) return _showError('Importa un vídeo primero.');
    return _run<MusicAnalysisSummary>(
      'Analizando música...',
      () => service.analyzeMusic(videoId),
      (summary) => [
        'Duración de audio: ${summary.durationSeconds.toStringAsFixed(2)} s',
        'Tempo estimado: ${summary.tempoBpm?.toStringAsFixed(1) ?? 'No estimado'} BPM',
        'Beats detectados: ${summary.beatCount}',
        'Inicios de sonido: ${summary.onsetCount}',
      ].join('\n'),
    );
  }

  Future<void> createEditPlan(String accessToken, String workflowId) {
    final videoId = lastVideoId;
    if (videoId == null) return _showError('Importa un vídeo primero.');
    return _run<EditPlanSummary>(
      'Analizando vídeo y preparando un plan provisional...',
      () => service.createEditPlan(
        videoId,
        accessToken,
        workflowId,
        _editingTagValues(workflowId),
      ),
      (summary) => [
        'Perfil: ${summary.styleProfile} (provisional)',
        'Ajustes aplicados: ${summary.editingProfileName}',
        'Cortes propuestos: ${summary.cutCount}',
        'Segmentos: ${summary.segmentCount}',
        if (summary.layout == 'portrait_blurred_background')
          'Formato: ${summary.targetWidth} × ${summary.targetHeight} SDR · '
              'gameplay completo con fondo desenfocado'
        else ...[
          'Rostro detectado en ${summary.detectedFrames} de ${summary.samples} muestras',
          'Formato: ${summary.targetWidth} × ${summary.targetHeight} SDR · '
              'seguimiento del rostro',
        ],
        'Aún no se ha renderizado el vídeo.',
      ].join('\n'),
    );
  }

  Future<void> renderDraft(
    String accessToken,
    String workflowId, {
    String? outputName,
  }) {
    final videoId = lastVideoId;
    if (videoId == null) return _showError('Importa un vídeo primero.');
    return _run<RenderSummary>(
      selectedAudioTrack == null
          ? 'Renderizando el vídeo final...'
          : 'Alineando la canción y renderizando el vídeo final...',
      () => service.renderDraft(
        videoId,
        accessToken,
        workflowId,
        _editingTagValues(workflowId),
        selectedAudioTrack?.id,
        audioAlignmentOffsetSeconds:
            selectedAudioAlignmentCandidate?.videoOffsetSeconds,
        outputName: outputName,
      ),
      (summary) {
        hasRenderedVideo = true;
        socialCaption = summary.socialCaption;
        return [
          'Render finalizado: ${summary.relativePath}',
          'Para cargarlo, abre TikTok Studio y selecciona ese archivo. '
              'El envío no es automático.',
          'Perfil aplicado: ${summary.editingProfileName}',
          'Cortes: ${summary.cutCount}',
          if (summary.layout == 'portrait_blurred_background')
            'Formato: ${summary.width} × ${summary.height} · '
                'gameplay completo con fondo desenfocado'
          else ...[
            'Rostro detectado en ${summary.detectedFrames} de ${summary.samples} muestras',
            'Modo de encuadre: ${summary.mode}',
            'Se priorizó mantener el cuerpo completo.',
          ],
          'Codificador: ${summary.encoder}',
          ?summary.audioAlignment?.statusMessage,
          if (summary.fallbackReason != null)
            'NVENC no disponible; se usó CPU: ${summary.fallbackReason}',
          ...summary.warnings.map((warning) => 'Aviso: $warning'),
          if (summary.socialCaption.isNotEmpty)
            'Descripción sugerida:\n${summary.socialCaption}',
        ].join('\n');
      },
    );
  }

  Future<void> _run<T>(
    String progress,
    Future<T> Function() action,
    String Function(T result) formatResult,
  ) async {
    if (isBusy) return;
    isBusy = true;
    status = progress;
    _notifyIfActive();
    try {
      status = formatResult(await action());
    } catch (exception) {
      status = 'No se pudo completar la operación: $exception';
    } finally {
      isBusy = false;
      _notifyIfActive();
    }
  }

  Future<void> _showError(String message) async {
    reportError(message);
  }

  void _notifyIfActive() {
    if (!_isDisposed) notifyListeners();
  }
}
