class EditingProfileSettings {
  const EditingProfileSettings({
    this.faceTracking = true,
    this.preserveFullBody = true,
    this.smoothingWindowSeconds = 0.35,
    this.smoothingSigmaSeconds = 0.2,
  });

  final bool faceTracking;
  final bool preserveFullBody;
  final double smoothingWindowSeconds;
  final double smoothingSigmaSeconds;

  factory EditingProfileSettings.fromJson(Map<String, dynamic> json) {
    return EditingProfileSettings(
      faceTracking: json['face_tracking'] as bool? ?? true,
      preserveFullBody: json['preserve_full_body'] as bool? ?? true,
      smoothingWindowSeconds:
          (json['smoothing_window_seconds'] as num?)?.toDouble() ?? 0.35,
      smoothingSigmaSeconds:
          (json['smoothing_sigma_seconds'] as num?)?.toDouble() ?? 0.2,
    );
  }

  Map<String, Object> toJson() {
    return {
      'face_tracking': faceTracking,
      'preserve_full_body': preserveFullBody,
      'smoothing_window_seconds': smoothingWindowSeconds,
      'smoothing_sigma_seconds': smoothingSigmaSeconds,
    };
  }
}

class EditingProfile {
  const EditingProfile({
    required this.id,
    required this.name,
    required this.description,
    required this.settings,
    required this.isActive,
  });

  final String id;
  final String name;
  final String description;
  final EditingProfileSettings settings;
  final bool isActive;

  factory EditingProfile.fromJson(Map<String, dynamic> json) {
    return EditingProfile(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      settings: EditingProfileSettings.fromJson(
        Map<String, dynamic>.from(json['settings'] as Map),
      ),
      isActive: json['is_active'] as bool? ?? false,
    );
  }
}
