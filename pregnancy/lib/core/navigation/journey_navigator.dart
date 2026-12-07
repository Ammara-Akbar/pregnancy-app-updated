import 'package:flutter/material.dart';

import '../../features/auth/login_screen.dart';
import '../../features/bride/bride_home_shell.dart';
import '../../features/journey/journey_selection_screen.dart';
import '../../features/miscarriage/miscarriage_home_shell.dart';
import '../../features/new_mother/new_mother_home_shell.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/pregnant/pregnant_home_shell.dart';
import '../models/app_user_profile.dart';
import '../preferences/app_session_prefs.dart';
import '../preferences/user_preferences.dart';
import '../services/auth_service.dart';
import '../services/user_repository.dart';

/// Routes the user to the correct screen based on auth + profile state.
class JourneyNavigator {
  const JourneyNavigator._();

  static Widget homeForProfile(AppUserProfile profile) {
    final name = profile.firstName;
    final displayName = profile.displayName.trim().isEmpty
        ? name
        : profile.displayName.trim();
    switch (profile.activeJourneyId) {
      case 'bride':
        return BrideHomeShell(
          userName: name,
          displayName: displayName,
        );
      case 'pregnant':
        final weeks = UserPreferences.instance.hasPregnancyDates
            ? (profile.weeksPregnant ??
                UserPreferences.instance.currentPregnancyWeek)
            : UserPreferences.instance.currentPregnancyWeek;
        if (UserPreferences.instance.hasPregnancyDates) {
          UserPreferences.instance.ensureWeeksPregnant(weeks);
        }
        return PregnantHomeShell(userName: name, weeksPregnant: weeks);
      case 'new_mother':
        return NewMotherHomeShell(
          userName: name,
          daysPostpartum: profile.daysPostpartum ?? 14,
          babyName: (profile.babyName != null && profile.babyName!.isNotEmpty)
              ? profile.babyName!
              : 'Aaira',
        );
      case 'miscarriage_support':
        return MiscarriageHomeShell(userName: name);
      default:
        return const JourneySelectionScreen();
    }
  }

  static Future<void> openAfterAuth(BuildContext context) async {
    final user = AuthService.instance.currentUser;
    if (user == null) {
      final next = AppSessionPrefs.instance.shouldShowLoginWhenSignedOut
          ? const LoginScreen()
          : const OnboardingScreen();
      _replace(context, next);
      return;
    }

    try {
      final profile = await UserRepository.instance.ensureProfile(
        displayName: user.displayName ?? 'Friend',
        email: user.email ?? '',
      );

      UserRepository.instance.hydrateLocalFromProfile(profile);
      final journeyId = profile.activeJourneyId?.trim();
      if (journeyId != null && journeyId.isNotEmpty) {
        try {
          await UserRepository.instance
              .hydrateLocalFromJourney(journeyId)
              .timeout(const Duration(seconds: 8));
        } catch (_) {
          // Prefer opening home with cached prefs over blocking login.
        }
      }
      await AppSessionPrefs.instance.markRegistered();

      if (!context.mounted) return;

      // Prefer an existing journey home even if onboardingComplete was
      // flipped false by a partial re-select — avoid stranding signed-in users.
      if (profile.hasActiveJourney) {
        if (!profile.onboardingComplete) {
          try {
            await UserRepository.instance.updateProfile({
              'onboardingComplete': true,
            });
          } catch (_) {}
        }
        if (!context.mounted) return;
        _replace(context, homeForProfile(profile));
        return;
      }

      final localJourney = UserPreferences.instance.journeyId?.trim();
      if (localJourney != null && localJourney.isNotEmpty) {
        _replace(
          context,
          homeForProfile(
            profile.copyWith(
              activeJourneyId: localJourney,
              onboardingComplete: true,
            ),
          ),
        );
      } else {
        _replace(context, const JourneySelectionScreen());
      }
    } catch (_) {
      if (!context.mounted) return;
      final localJourney = UserPreferences.instance.journeyId?.trim();
      if (localJourney != null && localJourney.isNotEmpty) {
        _replace(
          context,
          homeForProfile(
            AppUserProfile(
              uid: user.uid,
              email: user.email ?? '',
              displayName: user.displayName ?? 'Friend',
              activeJourneyId: localJourney,
              onboardingComplete: true,
            ),
          ),
        );
      } else {
        _replace(context, const JourneySelectionScreen());
      }
    }
  }

  static Future<void> openHome(
    BuildContext context,
    AppUserProfile profile,
  ) async {
    UserRepository.instance.hydrateLocalFromProfile(profile);
    final journeyId = profile.activeJourneyId?.trim();
    if (journeyId != null && journeyId.isNotEmpty) {
      await UserRepository.instance.hydrateLocalFromJourney(journeyId);
    }
    if (!context.mounted) return;
    _replace(context, homeForProfile(profile));
  }

  static void _replace(BuildContext context, Widget page) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => page),
      (route) => false,
    );
  }
}
