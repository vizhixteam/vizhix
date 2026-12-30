import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Web client ID from Google Cloud, not the Android one.
const String kGoogleWebClientId =
    '862143822660-464k5gerukdd9n9b0li3m3lcsdles2q2.apps.googleusercontent.com';

// Must match the redirect URL added in Supabase and the AndroidManifest.
const String kAuthRedirect = 'novics://login-callback';

class AuthService {
  final GoogleSignIn _google = GoogleSignIn.instance;
  GoTrueClient get _auth => Supabase.instance.client.auth;

  User? get currentUser => _auth.currentUser;
  Stream<AuthState> get authChanges => _auth.onAuthStateChange;
  bool get isGuest => currentUser?.isAnonymous ?? false;
  bool get isSignedIn => currentUser != null && !isGuest;

  /// Guest: creates an anonymous account so coins and unlocks are saved.
  Future<void> continueAsGuest() async {
    if (currentUser == null) {
      await _auth.signInAnonymously();
    }
  }

  /// Email: sends a 6-digit code. Guests get the code to attach their email.
  Future<void> sendEmailCode(String email) async {
    if (isGuest) {
      await _auth.updateUser(UserAttributes(email: email));
    } else {
      await _auth.signInWithOtp(email: email, shouldCreateUser: true);
    }
  }

  /// Checks the 6-digit code the user typed in.
  Future<void> verifyEmailCode(String email, String code) async {
    await _auth.verifyOTP(
      type: isGuest ? OtpType.emailChange : OtpType.email,
      email: email,
      token: code,
    );
  }

  /// Google.
  /// Guest: opens Google in the browser and attaches it to the guest account,
  /// so the guest's data stays. Returns when the browser is opened.
  /// Signed in or no session: native Google picker, as before.
  Future<void> signInWithGoogle() async {
    if (isGuest) {
      await _auth.linkIdentity(OAuthProvider.google, redirectTo: kAuthRedirect);
      return;
    }

    await _google.initialize(serverClientId: kGoogleWebClientId);

    final GoogleSignInAccount account;
    try {
      account = await _google.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return;
      rethrow;
    }

    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw AuthException('Google did not return a sign-in token.');
    }

    await _auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
    );
  }

  Future<void> signOut() => _auth.signOut();
}
