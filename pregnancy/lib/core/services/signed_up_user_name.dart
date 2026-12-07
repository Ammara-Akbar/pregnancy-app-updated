import '../services/auth_service.dart';
import '../services/user_repository.dart';

/// Resolves the display name saved at signup (Firestore first, then Auth).
Future<String> resolveSignedUpDisplayName() async {
  try {
    final profile = await UserRepository.instance.getProfile();
    final fromProfile = profile?.displayName.trim() ?? '';
    if (fromProfile.isNotEmpty) return fromProfile;
  } catch (_) {
    // Fall through to Auth display name.
  }

  final fromAuth = AuthService.instance.currentUser?.displayName?.trim() ?? '';
  if (fromAuth.isNotEmpty) return fromAuth;

  return '';
}
