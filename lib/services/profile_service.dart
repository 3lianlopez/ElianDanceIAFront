import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/editing_profile.dart';

class ProfileCollection {
  const ProfileCollection({
    required this.profiles,
    required this.activeProfileId,
  });

  final List<EditingProfile> profiles;
  final String activeProfileId;
}

class ProfileService {
  ProfileService({required this.baseUri, required this.accessToken});

  final Uri baseUri;
  final String accessToken;

  Future<ProfileCollection> load() async {
    final response = await http
        .get(_endpoint, headers: _headers)
        .timeout(const Duration(seconds: 10));
    _ensureSuccess(response, {200});
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return ProfileCollection(
      profiles: (data['profiles'] as List<dynamic>)
          .map(
            (profile) => EditingProfile.fromJson(
              Map<String, dynamic>.from(profile as Map),
            ),
          )
          .toList(),
      activeProfileId: data['active_profile_id'] as String,
    );
  }

  Future<void> create({
    required String name,
    required String description,
    required EditingProfileSettings settings,
  }) async {
    final response = await http
        .post(
          _endpoint,
          headers: _jsonHeaders,
          body: jsonEncode({
            'name': name,
            'description': description,
            'settings': settings.toJson(),
          }),
        )
        .timeout(const Duration(seconds: 10));
    _ensureSuccess(response, {201});
  }

  Future<void> update({
    required String id,
    required String name,
    required String description,
    required EditingProfileSettings settings,
  }) async {
    final response = await http
        .put(
          _profileEndpoint(id),
          headers: _jsonHeaders,
          body: jsonEncode({
            'name': name,
            'description': description,
            'settings': settings.toJson(),
          }),
        )
        .timeout(const Duration(seconds: 10));
    _ensureSuccess(response, {200});
  }

  Future<void> activate(String id) async {
    final response = await http
        .post(baseUri.resolve('/profiles/$id/activate'), headers: _headers)
        .timeout(const Duration(seconds: 10));
    _ensureSuccess(response, {200});
  }

  Future<void> delete(String id) async {
    final response = await http
        .delete(_profileEndpoint(id), headers: _headers)
        .timeout(const Duration(seconds: 10));
    _ensureSuccess(response, {204});
  }

  Uri get _endpoint => baseUri.resolve('/profiles');
  Uri _profileEndpoint(String id) => _endpoint.resolve('/profiles/$id');

  Map<String, String> get _headers => {'Authorization': 'Bearer $accessToken'};

  Map<String, String> get _jsonHeaders => {
    ..._headers,
    'Content-Type': 'application/json',
  };

  static void _ensureSuccess(http.Response response, Set<int> statuses) {
    if (statuses.contains(response.statusCode)) return;
    try {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(body['detail'] ?? 'Error HTTP ${response.statusCode}');
    } on FormatException {
      throw Exception('Error HTTP ${response.statusCode}: ${response.body}');
    }
  }
}
