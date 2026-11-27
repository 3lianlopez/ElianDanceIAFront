import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'google_oauth_redirect_stub.dart'
    if (dart.library.io) 'google_oauth_redirect_io.dart'
    as oauth_redirect;

class GoogleUser {
  const GoogleUser({
    required this.googleSub,
    required this.email,
    required this.displayName,
    this.pictureUrl,
  });

  final String googleSub;
  final String email;
  final String displayName;
  final String? pictureUrl;

  factory GoogleUser.fromJson(Map<String, dynamic> json) {
    return GoogleUser(
      googleSub: json['google_sub'] as String,
      email: json['email'] as String,
      displayName: json['display_name'] as String,
      pictureUrl: json['picture_url'] as String?,
    );
  }
}

class GoogleSession {
  const GoogleSession({required this.accessToken, required this.user});

  final String accessToken;
  final GoogleUser user;
}

class GoogleAuthService {
  GoogleAuthService({
    required this.baseUri,
    FlutterSecureStorage? secureStorage,
  }) : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  static const _sessionStorageKey = 'eliandance.local_session';
  static const _oauthScopes = 'openid email profile';
  final Uri baseUri;
  final FlutterSecureStorage _secureStorage;

  Future<GoogleSession?> restoreSession() async {
    if (kIsWeb) return null;
    final token = await _secureStorage.read(key: _sessionStorageKey);
    if (token == null) return null;

    final response = await http
        .get(_endpoint('/auth/me'), headers: _authorizedHeaders(token))
        .timeout(const Duration(seconds: 10));
    if (response.statusCode == 401) {
      await _secureStorage.delete(key: _sessionStorageKey);
      return null;
    }
    if (response.statusCode != 200) {
      throw Exception(_responseDetail(response));
    }

    return GoogleSession(
      accessToken: token,
      user: GoogleUser.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      ),
    );
  }

  Future<GoogleSession> signIn() async {
    final configResponse = await http
        .get(_endpoint('/auth/google/config'))
        .timeout(const Duration(seconds: 10));
    if (configResponse.statusCode != 200) {
      throw Exception(_responseDetail(configResponse));
    }
    final config = jsonDecode(configResponse.body) as Map<String, dynamic>;
    final clientId = config['client_id'] as String;

    final state = _randomUrlSafe(32);
    final nonce = _randomUrlSafe(32);
    final verifier = _randomUrlSafe(64);
    final challenge = base64Url
        .encode(sha256.convert(utf8.encode(verifier)).bytes)
        .replaceAll('=', '');
    final redirectResult = await oauth_redirect.waitForGoogleOAuthRedirect(
      (redirectUri) => Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
        'client_id': clientId,
        'redirect_uri': redirectUri.toString(),
        'response_type': 'code',
        'scope': _oauthScopes,
        'state': state,
        'nonce': nonce,
        'code_challenge': challenge,
        'code_challenge_method': 'S256',
        'prompt': 'select_account',
      }),
      state,
    );
    final callbackUri = redirectResult.callbackUri;
    final authorizationCode = callbackUri.queryParameters['code'];
    if (authorizationCode == null || authorizationCode.isEmpty) {
      throw Exception('Google no devolvió un código de autorización.');
    }

    final sessionResponse = await http
        .post(
          _endpoint('/auth/google/exchange'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'code': authorizationCode,
            'code_verifier': verifier,
            'redirect_uri': redirectResult.redirectUri.toString(),
            'nonce': nonce,
          }),
        )
        .timeout(const Duration(seconds: 30));
    if (sessionResponse.statusCode != 200) {
      throw Exception(_responseDetail(sessionResponse));
    }
    return _parseSession(sessionResponse);
  }

  Future<GoogleSession> signInWithLocalAccessCode(String accessCode) async {
    final response = await http
        .post(
          _endpoint('/auth/local'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'access_code': accessCode}),
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception(_responseDetail(response));
    }
    return _parseSession(response);
  }

  Future<void> signOut(String accessToken) async {
    try {
      final response = await http
          .post(
            _endpoint('/auth/logout'),
            headers: _authorizedHeaders(accessToken),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200 && response.statusCode != 401) {
        throw Exception(_responseDetail(response));
      }
    } finally {
      if (!kIsWeb) {
        await _secureStorage.delete(key: _sessionStorageKey);
      }
    }
  }

  Future<GoogleSession> _parseSession(http.Response response) async {
    final sessionData = jsonDecode(response.body) as Map<String, dynamic>;
    final accessToken = sessionData['access_token'] as String;
    final userData = sessionData['user'] as Map<String, dynamic>;
    if (!kIsWeb) {
      await _secureStorage.write(key: _sessionStorageKey, value: accessToken);
    }
    return GoogleSession(
      accessToken: accessToken,
      user: GoogleUser.fromJson(userData),
    );
  }

  Uri _endpoint(String path) => baseUri.resolve(path);

  static Map<String, String> _authorizedHeaders(String token) {
    return {'Authorization': 'Bearer $token'};
  }

  static String _responseDetail(http.Response response) {
    try {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      return (body['detail'] ??
              body['error_description'] ??
              'Error HTTP ${response.statusCode}')
          .toString();
    } on FormatException {
      return 'Error HTTP ${response.statusCode}: ${response.body}';
    }
  }

  static String _randomUrlSafe(int byteCount) {
    final random = Random.secure();
    final bytes = List<int>.generate(byteCount, (_) => random.nextInt(256));
    return base64Url.encode(bytes).replaceAll('=', '');
  }
}
