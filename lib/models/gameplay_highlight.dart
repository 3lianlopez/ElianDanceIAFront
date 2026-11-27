import 'dart:typed_data';

import 'video_editor_data.dart';
import 'workflow_selection.dart';

class GameplayClip {
  const GameplayClip({
    required this.path,
    required this.filename,
    this.videoId,
    this.sizeBytes,
    this.readStream,
  });

  final String path;
  final String filename;
  final String? videoId;
  final int? sizeBytes;
  final Stream<Uint8List> Function()? readStream;

  GameplayClip copyWith({String? videoId}) => GameplayClip(
    path: path,
    filename: filename,
    videoId: videoId ?? this.videoId,
    sizeBytes: sizeBytes,
    readStream: readStream,
  );
}

enum GameplayMomentType { action, possibleLaughter, enemyDown }

extension GameplayMomentTypeDetails on GameplayMomentType {
  String get label => switch (this) {
    GameplayMomentType.action => 'Acción',
    GameplayMomentType.possibleLaughter => 'Posible risa',
    GameplayMomentType.enemyDown => 'Bengala roja / enemigo abatido',
  };

  String get apiValue => switch (this) {
    GameplayMomentType.action => 'action',
    GameplayMomentType.possibleLaughter => 'possible_laughter',
    GameplayMomentType.enemyDown => 'enemy_down',
  };

  static GameplayMomentType fromApiValue(String value) => switch (value) {
    'action' => GameplayMomentType.action,
    'possible_laughter' => GameplayMomentType.possibleLaughter,
    'enemy_down' => GameplayMomentType.enemyDown,
    _ => throw FormatException('Tipo de momento no reconocido: $value'),
  };
}

class GameplayMoment {
  const GameplayMoment({
    required this.id,
    required this.videoId,
    required this.filename,
    required this.type,
    required this.startSeconds,
    required this.endSeconds,
    required this.eventTimeSeconds,
    required this.confidence,
  });

  final String id;
  final String videoId;
  final String filename;
  final GameplayMomentType type;
  final double startSeconds;
  final double endSeconds;
  final double eventTimeSeconds;
  final double confidence;

  factory GameplayMoment.fromJson(Map<String, dynamic> json) {
    return GameplayMoment(
      id: json['id'] as String,
      videoId: json['video_id'] as String,
      filename: json['filename'] as String,
      type: GameplayMomentTypeDetails.fromApiValue(
        json['event_type'] as String,
      ),
      startSeconds: (json['start_seconds'] as num).toDouble(),
      endSeconds: (json['end_seconds'] as num).toDouble(),
      eventTimeSeconds: (json['event_time_seconds'] as num).toDouble(),
      confidence: (json['confidence'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'video_id': videoId,
    'filename': filename,
    'event_type': type.apiValue,
    'start_seconds': startSeconds,
    'end_seconds': endSeconds,
    'event_time_seconds': eventTimeSeconds,
    'confidence': confidence,
  };
}

class GameplayHighlightsAnalysis {
  const GameplayHighlightsAnalysis({
    required this.moments,
    required this.suggestedTitle,
    required this.notes,
  });

  final List<GameplayMoment> moments;
  final String suggestedTitle;
  final List<String> notes;

  factory GameplayHighlightsAnalysis.fromJson(Map<String, dynamic> json) {
    return GameplayHighlightsAnalysis(
      moments: (json['moments'] as List<dynamic>)
          .map(
            (moment) => GameplayMoment.fromJson(
              Map<String, dynamic>.from(moment as Map),
            ),
          )
          .toList(),
      suggestedTitle: json['suggested_title'] as String,
      notes: (json['notes'] as List<dynamic>).cast<String>(),
    );
  }
}

class GameplayRenderResult {
  const GameplayRenderResult({
    required this.title,
    required this.platform,
    required this.editDate,
    required this.folder,
    required this.relativePath,
    required this.thumbnailPath,
    required this.momentCount,
    required this.durationSeconds,
    required this.width,
    required this.height,
    required this.encoder,
    required this.sizeBytes,
    this.socialCaption = '',
    this.audioAlignment,
  });

  final String title;
  final PublishingPlatform platform;
  final String editDate;
  final String folder;
  final String relativePath;
  final String thumbnailPath;
  final int momentCount;
  final double durationSeconds;
  final int width;
  final int height;
  final String encoder;
  final int sizeBytes;
  final String socialCaption;
  final AudioAlignmentSummary? audioAlignment;

  factory GameplayRenderResult.fromJson(Map<String, dynamic> json) {
    final platform = switch (json['platform']) {
      'tiktok' => PublishingPlatform.tikTok,
      'youtube' => PublishingPlatform.youTube,
      'instagram' => PublishingPlatform.instagram,
      final value => throw FormatException('Plataforma no reconocida: $value'),
    };
    final audioAlignment = json['audio_alignment'];
    return GameplayRenderResult(
      title: json['title'] as String,
      platform: platform,
      editDate: json['edit_date'] as String,
      folder: json['folder'] as String,
      relativePath: json['relative_path'] as String,
      thumbnailPath: json['thumbnail_path'] as String,
      momentCount: json['moment_count'] as int,
      durationSeconds: (json['duration_seconds'] as num).toDouble(),
      width: json['width'] as int,
      height: json['height'] as int,
      encoder: json['encoder'] as String,
      sizeBytes: json['size_bytes'] as int,
      socialCaption: json['social_caption'] as String? ?? '',
      audioAlignment: audioAlignment == null
          ? null
          : AudioAlignmentSummary.fromJson(
              Map<String, dynamic>.from(audioAlignment as Map),
            ),
    );
  }
}

extension PublishingPlatformApiValue on PublishingPlatform {
  String get apiValue => switch (this) {
    PublishingPlatform.tikTok => 'tiktok',
    PublishingPlatform.youTube => 'youtube',
    PublishingPlatform.instagram => 'instagram',
  };
}
