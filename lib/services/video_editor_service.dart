import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/video_editor_data.dart';
import 'multipart_upload.dart';

abstract interface class VideoEditorService {
  Future<ServerHealth> checkServer();
  Future<ImportedVideo> importVideo(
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
  Future<VideoMetadata> readMetadata(String videoId);
  Future<DanceAnalysisSummary> analyzeDance(String videoId);
  Future<MusicAnalysisSummary> analyzeMusic(String videoId);
  Future<EditPlanSummary> createEditPlan(
    String videoId,
    String accessToken,
    String workflowId,
    List<String> editingTags,
  );
  Future<RenderSummary> renderDraft(
    String videoId,
    String accessToken,
    String workflowId,
    List<String> editingTags,
    String? audioTrackId, {
    double? audioAlignmentOffsetSeconds,
    String? outputName,
  });
}

class HttpVideoEditorService implements VideoEditorService {
  HttpVideoEditorService({required this.baseUri});

  final Uri baseUri;

  @override
  Future<ServerHealth> checkServer() async {
    final response = await http
        .get(baseUri.resolve('/health'))
        .timeout(const Duration(seconds: 5));
    return ServerHealth.fromJson(_decodeSuccess(response, {200}));
  }

  @override
  Future<ImportedVideo> importVideo(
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
          _videoEndpoint(videoId, '/audio-alignment-candidates'),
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
          _videoEndpoint(videoId, '/separate-music'),
          headers: _authorizedHeaders(accessToken),
        )
        .timeout(const Duration(hours: 2));
    return AudioTrack.fromJson(_decodeSuccess(response, {201}));
  }

  @override
  Future<VideoMetadata> readMetadata(String videoId) async {
    final response = await http
        .get(_videoEndpoint(videoId, '/metadata'))
        .timeout(const Duration(seconds: 65));
    return VideoMetadata.fromJson(_decodeSuccess(response, {200}));
  }

  @override
  Future<DanceAnalysisSummary> analyzeDance(String videoId) async {
    final response = await http
        .post(_videoEndpoint(videoId, '/pose-analysis'))
        .timeout(const Duration(minutes: 10));
    return DanceAnalysisSummary.fromJson(_decodeSuccess(response, {200}));
  }

  @override
  Future<MusicAnalysisSummary> analyzeMusic(String videoId) async {
    final response = await http
        .post(_videoEndpoint(videoId, '/music-analysis'))
        .timeout(const Duration(minutes: 5));
    return MusicAnalysisSummary.fromJson(_decodeSuccess(response, {200}));
  }

  @override
  Future<EditPlanSummary> createEditPlan(
    String videoId,
    String accessToken,
    String workflowId,
    List<String> editingTags,
  ) async {
    final response = await http
        .post(
          _videoEndpoint(videoId, '/edit-plan'),
          headers: _jsonHeaders(accessToken),
          body: jsonEncode({
            'workflow_id': workflowId,
            'editing_tags': editingTags,
          }),
        )
        .timeout(const Duration(minutes: 15));
    return EditPlanSummary.fromJson(_decodeSuccess(response, {200}));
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
    final response = await http
        .post(
          _videoEndpoint(videoId, '/render'),
          headers: _jsonHeaders(accessToken),
          body: jsonEncode({
            'workflow_id': workflowId,
            'editing_tags': editingTags,
            'audio_track_id': ?audioTrackId,
            'audio_alignment_offset_seconds': ?audioAlignmentOffsetSeconds,
            'output_name': ?outputName,
          }),
        )
        .timeout(const Duration(minutes: 35));
    return RenderSummary.fromJson(_decodeSuccess(response, {200}));
  }

  Uri _videoEndpoint(String videoId, String action) {
    return baseUri.resolve('/videos/$videoId$action');
  }

  static Map<String, String> _authorizedHeaders(String token) {
    return {'Authorization': 'Bearer $token'};
  }

  static Map<String, String> _jsonHeaders(String token) {
    return {..._authorizedHeaders(token), 'Content-Type': 'application/json'};
  }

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
