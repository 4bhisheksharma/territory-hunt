/// Google OAuth client IDs from [android/app/google-services.json].
///
/// `webClientId` is `client_type: 3` — required as [serverClientId] for Firebase
/// Auth on Android/iOS so Google returns an ID token Firebase can verify.
class GoogleOAuthConfig {
  GoogleOAuthConfig._();

  static const String webClientId =
      '377877002812-j4tbmtv3n8k4ce5uemg5tcbglinf7oko.apps.googleusercontent.com';
}
