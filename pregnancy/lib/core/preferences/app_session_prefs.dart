import 'package:shared_preferences/shared_preferences.dart';

/// Local launch flags that survive logout (unlike in-memory UserPreferences).
class AppSessionPrefs {
  AppSessionPrefs._();
  static final AppSessionPrefs instance = AppSessionPrefs._();

  static const _hasSeenOnboardingKey = 'has_seen_onboarding';
  static const _hasRegisteredKey = 'has_registered_account';

  SharedPreferences? _prefs;
  bool _hasSeenOnboarding = false;
  bool _hasRegisteredAccount = false;

  bool get hasSeenOnboarding => _hasSeenOnboarding;
  bool get hasRegisteredAccount => _hasRegisteredAccount;

  /// True once the user has finished intro onboarding or created/used an account.
  bool get shouldShowLoginWhenSignedOut =>
      _hasSeenOnboarding || _hasRegisteredAccount;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _hasSeenOnboarding = _prefs?.getBool(_hasSeenOnboardingKey) ?? false;
    _hasRegisteredAccount = _prefs?.getBool(_hasRegisteredKey) ?? false;
  }

  Future<void> markOnboardingSeen() async {
    _hasSeenOnboarding = true;
    await _prefs?.setBool(_hasSeenOnboardingKey, true);
  }

  Future<void> markRegistered() async {
    _hasRegisteredAccount = true;
    _hasSeenOnboarding = true;
    await _prefs?.setBool(_hasRegisteredKey, true);
    await _prefs?.setBool(_hasSeenOnboardingKey, true);
  }
}
