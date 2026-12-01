import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/theme/app_snackbar.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/user_repository.dart';
import '../../../data/services/local_storage_service.dart';
import '../../../routes/app_routes.dart';

class AuthController extends GetxController {
  final AuthRepository _authRepository = Get.find<AuthRepository>();
  final UserRepository _userRepository = Get.find<UserRepository>();

  final isLoading = false.obs;
  final isPasswordVisible = false.obs;
  final isConfirmPasswordVisible = false.obs;

  final isVerificationSent = false.obs;

  void togglePasswordVisibility() {
    isPasswordVisible.toggle();
  }

  void toggleConfirmPasswordVisibility() {
    isConfirmPasswordVisible.toggle();
  }

  // Email registration
  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final trimmedName = fullName.trim();
    final trimmedEmail = email.trim();
    if (trimmedName.isEmpty || trimmedEmail.isEmpty || password.isEmpty) {
      _showError('Please fill in all required fields.');
      return;
    }

    try {
      isLoading.value = true;

      final credential = await _authRepository.registerWithEmail(
        fullName: trimmedName,
        email: trimmedEmail,
        password: password,
      );

      final user = credential.user!;

      final userModel = UserModel(
        uid: user.uid,
        fullName: trimmedName,
        email: user.email ?? trimmedEmail,
        authProvider: 'email',
        emailVerified: false,
        credits: 100,
      );

      await _userRepository.createUserIfNotExists(userModel);
      await _syncLocalPreferences(
        uid: user.uid,
        email: userModel.email,
        isOnboardingCompleted: false,
      );

      isVerificationSent.value = true;

      Get.offAllNamed(AppRoutes.emailVerification);
    } on FirebaseAuthException catch (e) {
      _showError(_getAuthError(e.code));
    } catch (e) {
      _showError('Registration failed. Please try again.');
    } finally {
      isLoading.value = false;
    }
  }

  // Email login
  Future<void> login({required String email, required String password}) async {
    if (email.trim().isEmpty || password.isEmpty) {
      _showError('Please enter your email and password.');
      return;
    }

    try {
      isLoading.value = true;

      final credential = await _authRepository.loginWithEmail(
        email: email,
        password: password,
      );

      final user = credential.user!;

      await user.reload();

      final refreshedUser = FirebaseAuth.instance.currentUser!;

      if (!refreshedUser.emailVerified) {
        Get.offAllNamed(AppRoutes.emailVerification);
        return;
      }

      final profile = await _userRepository.getUser(user.uid);

      if (profile == null) {
        _showError('User profile not found. Please contact support.');
        await _authRepository.logout();
        return;
      }

      await _userRepository.updateUser(user.uid, {'emailVerified': true});
      await _syncLocalPreferences(
        uid: user.uid,
        email: profile.email,
        isOnboardingCompleted: profile.isOnboardingCompleted,
      );

      _navigateAfterAuthentication(
        isOnboardingCompleted: profile.isOnboardingCompleted,
      );
    } on FirebaseAuthException catch (e) {
      _showError(_getAuthError(e.code));
    } catch (e) {
      _showError('Login failed. Please try again.');
    } finally {
      isLoading.value = false;
    }
  }

  // Google Sign-In
  Future<void> loginWithGoogle() async {
    if (isLoading.value) return;

    try {
      isLoading.value = true;

      final credential = await _authRepository.loginWithGoogle();

      // User cancelled Google account selection.
      if (credential == null) return;

      final user = credential.user;

      if (user == null) {
        _showError('Unable to authenticate Google account.');
        return;
      }

      final userModel = UserModel(
        uid: user.uid,
        fullName: user.displayName ?? '',
        email: user.email ?? '',
        profileImageUrl: user.photoURL ?? '',
        authProvider: 'google',
        emailVerified: user.emailVerified,
        credits: 100,
      );

      // Creates profile only if it does not already exist.
      await _userRepository.createUserIfNotExists(userModel);

      final profile = await _userRepository.getUser(user.uid);

      if (profile == null) {
        _showError('Unable to load your profile.');
        return;
      }

      await _syncLocalPreferences(
        uid: user.uid,
        email: profile.email,
        isOnboardingCompleted: profile.isOnboardingCompleted,
      );

      _navigateAfterAuthentication(
        isOnboardingCompleted: profile.isOnboardingCompleted,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return;
      }
      _showError(
        e.description ??
            'Google Sign-In configuration error. Please check Firebase OAuth setup.',
      );
    } on FirebaseAuthException catch (e) {
      _showError(_getAuthError(e.code));
    } catch (e) {
      _showError('Google Sign-In failed. Please try again.');
    } finally {
      isLoading.value = false;
    }
  }

  // Forgot password
  Future<void> forgotPassword(String email) async {
    if (email.trim().isEmpty) {
      _showError('Please enter your email address.');
      return;
    }

    try {
      isLoading.value = true;

      await _authRepository.sendPasswordResetEmail(email);

      AppSnackbar.success(
        'Success',
        'Password reset email sent. Please check your inbox.',
      );
    } on FirebaseAuthException catch (e) {
      _showError(_getAuthError(e.code));
    } catch (e) {
      _showError('Unable to send reset email.');
    } finally {
      isLoading.value = false;
    }
  }

  // Resend verification
  Future<void> resendVerificationEmail() async {
    try {
      isLoading.value = true;

      await _authRepository.resendVerificationEmail();

      AppSnackbar.success('Success', 'Verification email sent successfully.');
    } on FirebaseAuthException catch (e) {
      _showError(_getAuthError(e.code));
    } catch (e) {
      _showError('Unable to resend verification email.');
    } finally {
      isLoading.value = false;
    }
  }

  // Check email verification
  Future<void> checkEmailVerification() async {
    try {
      isLoading.value = true;

      final user = await _authRepository.reloadCurrentUser();

      if (user == null) return;

      if (user.emailVerified) {
        final profile = await _userRepository.getUser(user.uid);

        if (profile == null) {
          _showError('User profile not found.');
          return;
        }

        await _userRepository.updateUser(user.uid, {'emailVerified': true});
        await _syncLocalPreferences(
          uid: user.uid,
          email: profile.email,
          isOnboardingCompleted: profile.isOnboardingCompleted,
        );

        _navigateAfterAuthentication(
          isOnboardingCompleted: profile.isOnboardingCompleted,
        );
      } else {
        _showError('Please verify your email before continuing.');
      }
    } catch (e) {
      _showError('Unable to verify email. Please try again.');
    } finally {
      isLoading.value = false;
    }
  }

  // Logout
  Future<void> logout() async {
    try {
      isLoading.value = true;

      await _authRepository.logout();

      Get.offAllNamed(AppRoutes.login);
    } catch (e) {
      _showError('Unable to logout. Please try again.');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _syncLocalPreferences({
    required String uid,
    required String email,
    required bool isOnboardingCompleted,
  }) async {
    if (!Get.isRegistered<LocalStorageService>()) return;
    final storage = Get.find<LocalStorageService>();
    await storage.setOnboardingCompleted(uid, isOnboardingCompleted);
    if (email.trim().isNotEmpty) {
      await storage.setLastLoginEmail(email);
    }
  }

  void _navigateAfterAuthentication({required bool isOnboardingCompleted}) {
    if (isOnboardingCompleted) {
      Get.offAllNamed(AppRoutes.dashboard);
    } else {
      Get.offAllNamed(AppRoutes.onboarding);
    }
  }

  void _showError(String message) {
    AppSnackbar.error('Error', message);
  }

  String _getAuthError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'This email address is already registered.';

      case 'invalid-email':
        return 'Please enter a valid email address.';

      case 'weak-password':
        return 'Password is too weak. Use at least 8 characters.';

      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email or password.';

      case 'user-disabled':
        return 'This account has been disabled.';

      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';

      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';

      case 'operation-not-allowed':
        return 'This authentication method is not enabled.';

      case 'account-exists-with-different-credential':
        return 'An account already exists with this email using another sign-in method.';

      default:
        return 'Something went wrong. Please try again.';
    }
  }
}
