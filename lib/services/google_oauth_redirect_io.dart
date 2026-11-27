import 'dart:async';
import 'dart:io';

import 'package:url_launcher/url_launcher.dart';

import 'google_oauth_redirect_result.dart';

Future<GoogleOAuthRedirectResult> waitForGoogleOAuthRedirect(
  Uri Function(Uri redirectUri) buildAuthorizationUri,
  String state,
) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final redirectUri = Uri(scheme: 'http', host: '127.0.0.1', port: server.port);
  final callback = Completer<Uri>();
  final subscription = server.listen((request) async {
    if (request.uri.path != '/') {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }

    request.response.headers.contentType = ContentType.html;
    request.response.write(
      '<!doctype html><html><meta charset="utf-8">'
      '<title>ElianDance AI</title>'
      '<body>Inicio de sesi&oacute;n recibido. Puedes volver a la aplicaci&oacute;n.'
      '</body></html>',
    );
    await request.response.close();

    if (callback.isCompleted) return;
    if (request.uri.queryParameters['state'] != state) {
      callback.completeError(Exception('La respuesta OAuth no coincide.'));
    } else if (request.uri.queryParameters.containsKey('error')) {
      callback.completeError(
        Exception(
          request.uri.queryParameters['error_description'] ??
              request.uri.queryParameters['error'],
        ),
      );
    } else {
      callback.complete(request.uri);
    }
  });

  try {
    final authorizationUri = buildAuthorizationUri(redirectUri);
    if (!await launchUrl(
      authorizationUri,
      mode: LaunchMode.externalApplication,
    )) {
      throw Exception('No se pudo abrir el navegador para Google.');
    }
    final callbackUri = await callback.future.timeout(
      const Duration(minutes: 3),
      onTimeout: () => throw TimeoutException(
        'Se agotó el tiempo para iniciar sesión con Google.',
      ),
    );
    return GoogleOAuthRedirectResult(
      redirectUri: redirectUri,
      callbackUri: callbackUri,
    );
  } finally {
    await subscription.cancel();
    await server.close(force: true);
  }
}
