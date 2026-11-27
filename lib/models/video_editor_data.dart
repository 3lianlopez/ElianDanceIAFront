double? _asDouble(Object? value) => (value as num?)?.toDouble();

Map<String, dynamic> _asMap(Object? value) =>
    Map<String, dynamic>.from(value as Map);

class ServerHealth {
  const ServerHealth({required this.status, required this.engine});

  final String status;
  final String engine;

  factory ServerHealth.fromJson(Map<String, dynamic> json) {
    return ServerHealth(
      status: json['status'] as String,
      engine: json['engine'] as String,
    );
  }
}

class ImportedVideo {
  const ImportedVideo({
    required this.id,
    required this.filename,
    required this.sizeBytes,
  });

  final String id;
  final String filename;
  final int sizeBytes;

  factory ImportedVideo.fromJson(Map<String, dynamic> json) {
    return ImportedVideo(
      id: json['id'] as String,
      filename: json['filename'] as String,
      sizeBytes: json['size_bytes'] as int,
    );
  }
}

class AudioTrack {
  const AudioTrack({
    required this.id,
    required this.filename,
    required this.sizeBytes,
    this.note,
  });

  final String id;
  final String filename;
  final int sizeBytes;
  final String? note;

  factory AudioTrack.fromJson(Map<String, dynamic> json) {
    return AudioTrack(
      id: json['audio_track_id'] as String,
      filename: json['filename'] as String,
      sizeBytes: json['size_bytes'] as int,
      note: json['note'] as String?,
    );
  }
}

class AudioAlignmentCandidate {
  const AudioAlignmentCandidate({
    required this.videoOffsetSeconds,
    required this.peakConfidence,
    required this.contentSimilarity,
    required this.confidence,
  });

  final double videoOffsetSeconds;
  final double peakConfidence;
  final double contentSimilarity;
  final double confidence;

  factory AudioAlignmentCandidate.fromJson(Map<String, dynamic> json) {
    return AudioAlignmentCandidate(
      videoOffsetSeconds: _asDouble(json['video_offset_seconds']) ?? 0,
      peakConfidence: _asDouble(json['peak_confidence']) ?? 0,
      contentSimilarity: _asDouble(json['content_similarity']) ?? 0,
      confidence: _asDouble(json['confidence']) ?? 0,
    );
  }

  String get formattedVideoOffset {
    final seconds = videoOffsetSeconds.abs().round();
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    final sign = videoOffsetSeconds < 0 ? '-' : '';
    return '$sign${minutes.toString().padLeft(2, '0')}:'
        '${remainingSeconds.toString().padLeft(2, '0')}';
  }
}

class AudioAlignmentSummary {
  const AudioAlignmentSummary({
    required this.matched,
    required this.offsetSeconds,
    required this.confidence,
    this.videoOffsetSeconds,
    this.manuallySelected = false,
  });

  final bool matched;
  final double offsetSeconds;
  final double confidence;
  final double? videoOffsetSeconds;
  final bool manuallySelected;

  String get statusMessage {
    if (manuallySelected) {
      final videoOffset = videoOffsetSeconds;
      if (videoOffset != null) {
        return 'Fragmento elegido manualmente: coincide con el audio del vídeo '
            'en ${_formatAudioTime(videoOffset)}; pista del montaje desde '
            '${_formatAudioTime(offsetSeconds)}.';
      }
    }
    final confidencePercent = (confidence * 100).round();
    if (!matched) {
      return 'No se encontró una coincidencia fiable ($confidencePercent%); '
          'la canción empieza desde el inicio.';
    }
    if (videoOffsetSeconds case final videoOffset?) {
      return 'Coincidencia con el audio original en '
          '${_formatAudioTime(videoOffset)} ($confidencePercent%); '
          'pista del montaje desde ${_formatAudioTime(offsetSeconds)}.';
    }
    if (offsetSeconds > 0.05) {
      return 'Canción alineada ($confidencePercent%): se omiten '
          '${offsetSeconds.toStringAsFixed(2)} s del inicio de la pista.';
    }
    if (offsetSeconds < -0.05) {
      return 'Canción alineada ($confidencePercent%): se añade '
          '${(-offsetSeconds).toStringAsFixed(2)} s de silencio al inicio.';
    }
    return 'Canción alineada automáticamente ($confidencePercent%).';
  }

  factory AudioAlignmentSummary.fromJson(Map<String, dynamic> json) {
    return AudioAlignmentSummary(
      matched: json['matched'] as bool,
      offsetSeconds: _asDouble(json['offset_seconds']) ?? 0,
      confidence: _asDouble(json['confidence']) ?? 0,
      videoOffsetSeconds: _asDouble(json['video_offset_seconds']),
      manuallySelected: json['manually_selected'] as bool? ?? false,
    );
  }
}

String _formatAudioTime(double seconds) {
  final wholeSeconds = seconds.abs().round();
  final minutes = wholeSeconds ~/ 60;
  final remainingSeconds = wholeSeconds % 60;
  final sign = seconds < 0 ? '-' : '';
  return '$sign${minutes.toString().padLeft(2, '0')}:'
      '${remainingSeconds.toString().padLeft(2, '0')}';
}

class VideoMetadata {
  const VideoMetadata({
    required this.durationSeconds,
    required this.width,
    required this.height,
    required this.fps,
    required this.codec,
    required this.audioCodec,
  });

  final double? durationSeconds;
  final int? width;
  final int? height;
  final double? fps;
  final String? codec;
  final String? audioCodec;

  factory VideoMetadata.fromJson(Map<String, dynamic> json) {
    final video = _asMap(json['video']);
    final audio = json['audio'] == null ? null : _asMap(json['audio']);
    return VideoMetadata(
      durationSeconds: _asDouble(json['duration_seconds']),
      width: video['width'] as int?,
      height: video['height'] as int?,
      fps: _asDouble(video['fps']),
      codec: video['codec'] as String?,
      audioCodec: audio?['codec'] as String?,
    );
  }
}

class DanceAnalysisSummary {
  const DanceAnalysisSummary({
    required this.framesSampled,
    required this.posesDetected,
    required this.detectionRate,
    required this.faceDetectedFrames,
    required this.faceDetectionRate,
    required this.averageMotion,
  });

  final int framesSampled;
  final int posesDetected;
  final double detectionRate;
  final int faceDetectedFrames;
  final double faceDetectionRate;
  final double? averageMotion;

  factory DanceAnalysisSummary.fromJson(Map<String, dynamic> json) {
    final summary = _asMap(json['summary']);
    return DanceAnalysisSummary(
      framesSampled: summary['frames_sampled'] as int,
      posesDetected: summary['poses_detected'] as int,
      detectionRate: _asDouble(summary['detection_rate']) ?? 0,
      faceDetectedFrames: summary['face_detected_frames'] as int,
      faceDetectionRate: _asDouble(summary['face_detection_rate']) ?? 0,
      averageMotion: _asDouble(summary['average_motion']),
    );
  }
}

class MusicAnalysisSummary {
  const MusicAnalysisSummary({
    required this.durationSeconds,
    required this.tempoBpm,
    required this.beatCount,
    required this.onsetCount,
  });

  final double durationSeconds;
  final double? tempoBpm;
  final int beatCount;
  final int onsetCount;

  factory MusicAnalysisSummary.fromJson(Map<String, dynamic> json) {
    return MusicAnalysisSummary(
      durationSeconds: _asDouble(json['duration_seconds']) ?? 0,
      tempoBpm: _asDouble(json['tempo_bpm']),
      beatCount: (json['beat_times_seconds'] as List<dynamic>).length,
      onsetCount: (json['onset_times_seconds'] as List<dynamic>).length,
    );
  }
}

class EditPlanSummary {
  const EditPlanSummary({
    required this.styleProfile,
    required this.editingProfileName,
    required this.targetWidth,
    required this.targetHeight,
    required this.layout,
    required this.cutCount,
    required this.segmentCount,
    required this.detectedFrames,
    required this.samples,
  });

  final String styleProfile;
  final String editingProfileName;
  final int targetWidth;
  final int targetHeight;
  final String layout;
  final int cutCount;
  final int segmentCount;
  final int detectedFrames;
  final int samples;

  factory EditPlanSummary.fromJson(Map<String, dynamic> json) {
    final faceTracking = _asMap(json['face_tracking']);
    final editingProfile = _asMap(json['editing_profile']);
    final target = _asMap(json['target']);
    return EditPlanSummary(
      styleProfile: json['style_profile'] as String,
      editingProfileName: editingProfile['name'] as String,
      targetWidth: target['width'] as int,
      targetHeight: target['height'] as int,
      layout: target['layout'] as String? ?? 'portrait_face_tracking',
      cutCount: (json['cut_points'] as List<dynamic>).length,
      segmentCount: (json['segments'] as List<dynamic>).length,
      detectedFrames: faceTracking['detected_frames'] as int,
      samples: faceTracking['samples'] as int,
    );
  }
}

class RenderSummary {
  const RenderSummary({
    required this.relativePath,
    required this.editingProfileName,
    required this.width,
    required this.height,
    required this.layout,
    required this.cutCount,
    required this.detectedFrames,
    required this.samples,
    required this.mode,
    required this.encoder,
    required this.fallbackReason,
    required this.warnings,
    this.socialCaption = '',
    this.audioAlignment,
  });

  final String relativePath;
  final String editingProfileName;
  final int width;
  final int height;
  final String layout;
  final int cutCount;
  final int detectedFrames;
  final int samples;
  final String mode;
  final String encoder;
  final String? fallbackReason;
  final List<String> warnings;
  final String socialCaption;
  final AudioAlignmentSummary? audioAlignment;

  factory RenderSummary.fromJson(Map<String, dynamic> json) {
    final faceTracking = _asMap(json['face_tracking']);
    final editingProfile = _asMap(json['editing_profile']);
    final target = _asMap(json['target']);
    final audioAlignment = json['audio_alignment'];
    return RenderSummary(
      relativePath: json['relative_path'] as String,
      editingProfileName: editingProfile['name'] as String,
      width: json['width'] as int,
      height: json['height'] as int,
      layout: target['layout'] as String? ?? 'portrait_face_tracking',
      cutCount: json['cut_count'] as int,
      detectedFrames: faceTracking['detected_frames'] as int,
      samples: faceTracking['samples'] as int,
      mode: faceTracking['mode'] as String,
      encoder: json['encoder'] as String,
      fallbackReason: json['fallback_reason'] as String?,
      warnings: (json['warnings'] as List<dynamic>).cast<String>(),
      socialCaption: json['social_caption'] as String? ?? '',
      audioAlignment: audioAlignment == null
          ? null
          : AudioAlignmentSummary.fromJson(_asMap(audioAlignment)),
    );
  }
}
