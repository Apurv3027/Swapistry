import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageService {
  LocalStorageService(this._prefs);

  final SharedPreferences _prefs;

  static String _onboardingKey(String uid) => 'onboarding_completed_$uid';
  static const String _lastEmailKey = 'last_login_email';
  static const String _introSeenKey = 'has_seen_intro';

  bool get hasSeenIntro => _prefs.getBool(_introSeenKey) ?? false;

  Future<void> setHasSeenIntro(bool seen) async {
    await _prefs.setBool(_introSeenKey, seen);
  }

  bool isOnboardingCompleted(String uid) {
    if (uid.isEmpty) return false;
    return _prefs.getBool(_onboardingKey(uid)) ?? false;
  }

  Future<void> setOnboardingCompleted(String uid, bool completed) async {
    if (uid.isEmpty) return;
    await _prefs.setBool(_onboardingKey(uid), completed);
  }

  String? get lastLoginEmail => _prefs.getString(_lastEmailKey);

  Future<void> setLastLoginEmail(String email) async {
    await _prefs.setString(_lastEmailKey, email.trim());
  }

  Future<void> clearUserOnboarding(String uid) async {
    if (uid.isEmpty) return;
    await _prefs.remove(_onboardingKey(uid));
  }
}
