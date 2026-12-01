import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Google Sign-In singleton (google_sign_in 7.x).
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  Future<void>? _googleInitFuture;

  Future<void> initializeGoogleSignIn() async {
    _googleInitFuture ??= _googleSignIn.initialize();
    try {
      await _googleInitFuture;
    } catch (_) {
      _googleInitFuture = null;
      rethrow;
    }
  }

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Email registration
  Future<UserCredential> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    await credential.user!.updateDisplayName(fullName.trim());

    await credential.user!.sendEmailVerification();

    return credential;
  }

  // Email login
  Future<UserCredential> loginWithEmail({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Google login
  Future<UserCredential?> loginWithGoogle() async {
    await initializeGoogleSignIn();

    try {
      final account = await _googleSignIn.authenticate();
      final googleAuth = account.authentication;

      if (googleAuth.idToken == null) {
        throw const GoogleSignInException(
          code: GoogleSignInExceptionCode.clientConfigurationError,
          description:
              'Missing Google ID token. Verify OAuth client configuration in Firebase.',
        );
      }

      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      return await _auth.signInWithCredential(credential);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      rethrow;
    }
  }

  // Forgot password
  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  // Resend verification
  Future<void> resendVerificationEmail() async {
    final user = _auth.currentUser;

    if (user != null && !user.emailVerified) {
      await user.sendEmailVerification();
    }
  }

  // Refresh user verification status
  Future<User?> reloadCurrentUser() async {
    await _auth.currentUser?.reload();
    return _auth.currentUser;
  }

  // Logout
  Future<void> logout() async {
    await _auth.signOut();

    if (_googleSignIn.supportsAuthenticate()) {
      try {
        await initializeGoogleSignIn();
        await _googleSignIn.signOut();
      } catch (_) {
        // Ignore Google sign-out errors when user signed in via another method.
      }
    }
  }
}
