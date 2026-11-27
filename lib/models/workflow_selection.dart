enum PublishingPlatform { tikTok, youTube, instagram }

class VideoOutputPreset {
  const VideoOutputPreset({required this.width, required this.height});

  final int width;
  final int height;

  String get ratio => height > width ? '9:16' : '16:9';
  String get dimensions => '$width × $height';
}

extension PublishingPlatformLabel on PublishingPlatform {
  String get label => switch (this) {
    PublishingPlatform.tikTok => 'TikTok',
    PublishingPlatform.youTube => 'YouTube',
    PublishingPlatform.instagram => 'Instagram',
  };

  VideoOutputPreset get outputPreset => switch (this) {
    PublishingPlatform.tikTok => const VideoOutputPreset(
      width: 1080,
      height: 1920,
    ),
    PublishingPlatform.youTube => const VideoOutputPreset(
      width: 1920,
      height: 1080,
    ),
    PublishingPlatform.instagram => const VideoOutputPreset(
      width: 1080,
      height: 1920,
    ),
  };
}

enum VideoCategory { dance, gaming, vlog }

extension VideoCategoryLabel on VideoCategory {
  String get label => switch (this) {
    VideoCategory.dance => 'Baile',
    VideoCategory.gaming => 'Videojuegos',
    VideoCategory.vlog => 'Vlogs',
  };
}

enum GamePreset { arcRaiders }

extension GamePresetDetails on GamePreset {
  String get title => switch (this) {
    GamePreset.arcRaiders => 'ARC RAIDERS',
  };

  String get workflowId => switch (this) {
    GamePreset.arcRaiders => 'tiktok_arc_raiders',
  };
}

bool isWorkflowAvailable(PublishingPlatform platform, VideoCategory category) {
  return category == VideoCategory.gaming ||
      (platform == PublishingPlatform.tikTok &&
          category == VideoCategory.dance);
}
