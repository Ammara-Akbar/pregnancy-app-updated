import 'package:flutter/material.dart';

import '../../features/auth/login_screen.dart';
import '../preferences/user_preferences.dart';
import '../theme/app_colors.dart';
import 'auth_service.dart';

/// Shared account helpers (sign out + navigation back to auth).
class AuthSession {
  const AuthSession._();

  static Future<void> signOut(BuildContext context) async {
    try {
      await AuthService.instance.signOut();
    } catch (_) {
      // Still clear local session UI even if remote sign-out hiccups.
    }

    UserPreferences.instance.clearSessionLocal();

    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  static Future<void> confirmAndSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'You can sign back in anytime to continue your journey.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Sign out',
              style: TextStyle(color: AppColors.magenta),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await signOut(context);
    }
  }
}

class SignOutButton extends StatelessWidget {
  const SignOutButton({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: () => AuthSession.confirmAndSignOut(context),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.magenta,
          side: const BorderSide(color: AppColors.magenta),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: const Text(
          'Sign out',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
