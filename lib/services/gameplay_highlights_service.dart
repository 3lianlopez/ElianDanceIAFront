import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/gameplay_highlight.dart';
import '../models/video_editor_data.dart';
import '../models/workflow_selection.dart';
import 'multipart_upload.dart';

abstract interface class GameplayHighlightsService {
  Future<ImportedVideo> uploadClip(
    String? path,
    String filename, {
    Stream<Uint8List>? fileStream,
    int? fileLength,
  });
  Future<AudioTrack> uploadAudioTrack(
    String? path,
    String filename,
    String accessToken, {
    Stream<Uint8List>? fileStream,
    int? fileLength,
  });
  Future<List<AudioAlignmentCandidate>> findAudioAlignmentCandidates(
    String videoId,
    String audioTrackId,
    String accessToken,
  );
  Future<AudioTrack> separateMusic(String videoId, String accessToken);

  Future<GameplayHighlightsAnalysis> analyze({
    required List<GameplayClip> clips,
    required String accessToken,
    required PublishingPlatform platform,
  });

  Future<GameplayRenderResult> render({
    required List<GameplayClip> clips,
    required List<GameplayMoment> moments,
    required String title,
    required String accessToken,
    required PublishingPlatform platform,
    required String? audioTrackId,
    double? audioAlignmentOffsetSeconds,
  });
}

class HttpGameplayHighlightsService implements GameplayHighlightsService {
  HttpGameplayHighlightsService({required this.baseUri});

  final Uri baseUri;

  @override
  Future<ImportedVideo> uploadClip(
    String? path,
    String filename, {
    Stream<Uint8List>? fileStream,
    int? fileLength,
  }) async {
    final request = http.MultipartRequest('POST', baseUri.resolve('/videos'))
      ..files.add(
        await createMultipartFile(
          path: path,
          filename: filename,
          fileStream: fileStream,
          fileLength: fileLength,
        ),
      );
    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    return ImportedVideo.fromJson(_decodeSuccess(response, {201}));
  }

  @override
  Future<AudioTrack> uploadAudioTrack(
    String? path,
    String filename,
    String accessToken, {
    Stream<Uint8List>? fileStream,
    int? fileLength,
  }) async {
    final request =
        http.MultipartRequest('POST', baseUri.resolve('/audio-tracks'))
          ..headers['Authorization'] = 'Bearer $accessToken'
          ..files.add(
            await createMultipartFile(
              path: path,
              filename: filename,
              fileStream: fileStream,
              fileLength: fileLength,
            ),
          );
    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    return AudioTrack.fromJson(_decodeSuccess(response, {201}));
  }

  @override
  Future<List<AudioAlignmentCandidate>> findAudioAlignmentCandidates(
    String videoId,
    String audioTrackId,
    String accessToken,
  ) async {
    final response = await http
        .post(
          baseUri.resolve('/videos/$videoId/audio-alignment-candidates'),
          headers: _jsonHeaders(accessToken),
          body: jsonEncode({'audio_track_id': audioTrackId}),
        )
        .timeout(const Duration(minutes: 15));
    final data = _decodeSuccess(response, {200});
    return (data['candidates'] as List<dynamic>)
        .map(
          (candidate) => AudioAlignmentCandidate.fromJson(
            Map<String, dynamic>.from(candidate as Map),
          ),
        )
        .toList();
  }

  @override
  Future<AudioTrack> separateMusic(String videoId, String accessToken) async {
    final response = await http
        .post(
          baseUri.resolve('/videos/$videoId/separate-music'),
          headers: _jsonHeaders(accessToken),
        )
        .timeout(const Duration(hours: 2));
    return AudioTrack.fromJson(_decodeSuccess(response, {201}));
  }

  @override
  Future<GameplayHighlightsAnalysis> analyze({
    required List<GameplayClip> clips,
    required String accessToken,
    required PublishingPlatform platform,
  }) async {
    final response = await http.post(
      baseUri.resolve('/videos/highlights/analyze'),
      headers: _jsonHeaders(accessToken),
      body: jsonEncode({
        'videos': clips
            .map(
              (clip) => {'video_id': clip.videoId, 'filename': clip.filename},
            )
            .toList(),
        'platform': platform.apiValue,
      }),
    );
    return GameplayHighlightsAnalysis.fromJson(_decodeSuccess(response, {200}));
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
    final response = await http
        .post(
          baseUri.resolve('/videos/highlights/render'),
          headers: _jsonHeaders(accessToken),
          body: jsonEncode({
            'videos': clips
                .map(
                  (clip) => {
                    'video_id': clip.videoId,
                    'filename': clip.filename,
                  },
                )
                .toList(),
            'moments': moments.map((moment) => moment.toJson()).toList(),
            'platform': platform.apiValue,
            'title': title,
            'audio_track_id': ?audioTrackId,
            'audio_alignment_offset_seconds': ?audioAlignmentOffsetSeconds,
          }),
        )
        .timeout(const Duration(hours: 2));
    return GameplayRenderResult.fromJson(_decodeSuccess(response, {200}));
  }

  static Map<String, String> _jsonHeaders(String accessToken) => {
    'Authorization': 'Bearer $accessToken',
    'Content-Type': 'application/json',
  };

  static Map<String, dynamic> _decodeSuccess(
    http.Response response,
    Set<int> acceptedStatuses,
  ) {
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) {
      throw FormatException('Respuesta inesperada del servidor.');
    }
    final data = Map<String, dynamic>.from(decoded);
    if (acceptedStatuses.contains(response.statusCode)) return data;
    throw Exception(data['detail'] ?? 'Error HTTP ${response.statusCode}');
  }
}
