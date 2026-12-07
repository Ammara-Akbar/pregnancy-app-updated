import 'package:cloud_firestore/cloud_firestore.dart';

/// Top-level user document stored at `users/{uid}`.
class AppUserProfile {
  const AppUserProfile({
    required this.uid,
    required this.email,
    required this.displayName,
    this.activeJourneyId,
    this.onboardingComplete = false,
    this.region = 'desi',
    this.weeksPregnant,
    this.daysPostpartum,
    this.babyName,
    this.planTier,
    this.planYearly = false,
    this.createdAt,
    this.updatedAt,
  });

  final String uid;
  final String email;
  final String displayName;
  final String? activeJourneyId;
  final bool onboardingComplete;
  final String region;
  final int? weeksPregnant;
  final int? daysPostpartum;
  final String? babyName;
  final String? planTier;
  final bool planYearly;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get hasActiveJourney =>
      activeJourneyId != null && activeJourneyId!.isNotEmpty;

  bool get canOpenHome => onboardingComplete && hasActiveJourney;

  String get firstName {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? 'Friend' : parts.first;
  }

  AppUserProfile copyWith({
    String? email,
    String? displayName,
    String? activeJourneyId,
    bool? onboardingComplete,
    String? region,
    int? weeksPregnant,
    int? daysPostpartum,
    String? babyName,
    String? planTier,
    bool? planYearly,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AppUserProfile(
      uid: uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      activeJourneyId: activeJourneyId ?? this.activeJourneyId,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      region: region ?? this.region,
      weeksPregnant: weeksPregnant ?? this.weeksPregnant,
      daysPostpartum: daysPostpartum ?? this.daysPostpartum,
      babyName: babyName ?? this.babyName,
      planTier: planTier ?? this.planTier,
      planYearly: planYearly ?? this.planYearly,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap({bool includeCreatedAt = false}) {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'activeJourneyId': activeJourneyId,
      'onboardingComplete': onboardingComplete,
      'region': region,
      'weeksPregnant': weeksPregnant,
      'daysPostpartum': daysPostpartum,
      'babyName': babyName,
      'planTier': planTier,
      'planYearly': planYearly,
      if (includeCreatedAt) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory AppUserProfile.fromMap(String uid, Map<String, dynamic> data) {
    DateTime? readTime(dynamic value) {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      return null;
    }

    return AppUserProfile(
      uid: uid,
      email: (data['email'] as String?)?.trim() ?? '',
      displayName: (data['displayName'] as String?)?.trim() ?? 'Friend',
      activeJourneyId: data['activeJourneyId'] as String?,
      onboardingComplete: data['onboardingComplete'] as bool? ?? false,
      region: data['region'] as String? ?? 'desi',
      weeksPregnant: data['weeksPregnant'] as int?,
      daysPostpartum: data['daysPostpartum'] as int?,
      babyName: data['babyName'] as String?,
      planTier: data['planTier'] as String?,
      planYearly: data['planYearly'] as bool? ?? false,
      createdAt: readTime(data['createdAt']),
      updatedAt: readTime(data['updatedAt']),
    );
  }
}
