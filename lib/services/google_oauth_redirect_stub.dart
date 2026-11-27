import 'google_oauth_redirect_result.dart';

Future<GoogleOAuthRedirectResult> waitForGoogleOAuthRedirect(
  Uri Function(Uri redirectUri) buildAuthorizationUri,
  String state,
) {
  throw UnsupportedError(
    'El inicio de sesión de escritorio no está disponible en este navegador.',
  );
}
