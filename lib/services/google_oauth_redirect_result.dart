class GoogleOAuthRedirectResult {
  const GoogleOAuthRedirectResult({
    required this.redirectUri,
    required this.callbackUri,
  });

  final Uri redirectUri;
  final Uri callbackUri;
}
