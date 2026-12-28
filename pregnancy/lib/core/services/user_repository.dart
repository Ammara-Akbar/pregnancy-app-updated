import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../location/geohash.dart';
import '../location/offer_pricing.dart';
import '../models/app_user_profile.dart';
import '../preferences/user_preferences.dart';

/// Firestore access for user + journey documents.
class UserRepository {
  UserRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FirebaseStorage? storage,
  }) : _db = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  final FirebaseStorage _storage;

  static final UserRepository instance = UserRepository();

  DocumentReference<Map<String, dynamic>> _userRef(String uid) =>
      _db.collection('users').doc(uid);

  DocumentReference<Map<String, dynamic>> _journeyRef(
    String uid,
    String journeyId,
  ) => _userRef(uid).collection('journeys').doc(journeyId);

  String? get _uid => _auth.currentUser?.uid;

  /// True when this signed-in mother published the offer.
  bool ownsLocalOffer({String partnerId = '', String authorId = ''}) {
    final uid = _uid;
    if (uid == null) return false;
    return partnerId.trim() == uid || authorId.trim() == uid;
  }

  /// Local SharedPreferences cache owner — always the signed-in user.
  String get _cacheUid => _uid ?? 'signed_out';

  Future<AppUserProfile?> getProfile([String? uid]) async {
    final id = uid ?? _uid;
    if (id == null) return null;
    final snap = await _userRef(id).get();
    if (!snap.exists || snap.data() == null) return null;
    return AppUserProfile.fromMap(id, snap.data()!);
  }

  Future<AppUserProfile> createProfile({
    required String uid,
    required String email,
    required String displayName,
  }) async {
    final profile = AppUserProfile(
      uid: uid,
      email: email.trim(),
      displayName: displayName.trim().isEmpty ? 'Friend' : displayName.trim(),
      region: UserPreferences.instance.isDesi ? 'desi' : 'international',
    );
    await _userRef(uid).set(profile.toMap(includeCreatedAt: true));
    return profile;
  }

  /// Creates the profile if missing (safe after signup / first login).
  Future<AppUserProfile> ensureProfile({
    required String displayName,
    required String email,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('No signed-in user');
    }
    final existing = await getProfile(user.uid);
    if (existing != null) return existing;
    return createProfile(
      uid: user.uid,
      email: email.isNotEmpty ? email : (user.email ?? ''),
      displayName: displayName.isNotEmpty
          ? displayName
          : (user.displayName ?? 'Friend'),
    );
  }

  Future<void> updateProfile(Map<String, dynamic> data) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');
    await _userRef(uid).set({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Persists content region on the user profile and local prefs.
  Future<void> saveRegion(ContentRegion region) async {
    UserPreferences.instance.setRegion(region);
    final uid = _uid;
    if (uid == null) return;
    await _userRef(uid).set({
      'region': region == ContentRegion.desi ? 'desi' : 'international',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Applies Firestore profile values into local session prefs.
  void hydrateLocalFromProfile(AppUserProfile profile) {
    UserPreferences.instance.setRegion(
      profile.region == 'international'
          ? ContentRegion.international
          : ContentRegion.desi,
    );
    if (profile.activeJourneyId != null &&
        profile.activeJourneyId!.trim().isNotEmpty) {
      UserPreferences.instance.setJourneyId(profile.activeJourneyId!);
    }
    if (profile.weeksPregnant != null) {
      UserPreferences.instance.ensureWeeksPregnant(profile.weeksPregnant!);
    }
  }

  DateTime? _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  /// Loads journey dates / personalize into [UserPreferences] after login.
  ///
  /// Returns the raw journey map (or null) so screens can read personalize.
  Future<Map<String, dynamic>?> hydrateLocalFromJourney(
    String journeyId,
  ) async {
    final data = await getJourney(journeyId);
    if (data == null) return null;

    final prefs = UserPreferences.instance;
    // Drop previous account dates so we never keep another user's wedding/LMP.
    prefs.clearUserDates();
    prefs.setJourneyId(journeyId);

    final region = data['region'] as String?;
    if (region == 'international') {
      prefs.setRegion(ContentRegion.international);
    } else if (region == 'desi') {
      prefs.setRegion(ContentRegion.desi);
    }

    final dates = data['dates'];
    if (dates is Map) {
      final wedding = _readDate(dates['weddingDate']);
      if (wedding != null) prefs.setWeddingDate(wedding);

      final dueDate = _readDate(dates['dueDate']);
      if (dueDate != null && journeyId == 'pregnant') {
        prefs.setDueDate(dueDate);
      }

      final cycleStart = _readDate(dates['cycleStartDate']);
      if (cycleStart != null) {
        prefs.setCycleStartDate(cycleStart);
      } else {
        final lastPeriod = _readDate(dates['lastPeriodDate']);
        if (lastPeriod != null) {
          if (journeyId == 'pregnant') {
            // Prefer explicit dueDate when present; LMP still drives week calc.
            if (dueDate == null) {
              prefs.setLastPeriodDate(lastPeriod);
            } else {
              prefs.setCycleStartDate(lastPeriod);
            }
          } else {
            prefs.setCycleStartDate(lastPeriod);
          }
        }
      }

      final weeks = data['weeksPregnant'];
      if (weeks is num &&
          journeyId == 'pregnant' &&
          dueDate == null &&
          prefs.lastPeriodDate == null) {
        // Legacy journeys that stored weeks only — restore a real timeline.
        prefs.setWeeksPregnant(weeks.round());
      }

      final delivery = _readDate(dates['deliveryDate']);
      if (delivery != null && journeyId == 'new_mother') {
        // Delivery is journey-specific; kept on journey doc for now.
      }
    }

    final personalize = data['personalize'];
    if (personalize is Map) {
      final wedding = _readDate(personalize['weddingDate']);
      if (wedding != null && prefs.weddingDate == null) {
        prefs.setWeddingDate(wedding);
      }
      final pRegion = personalize['region'] as String?;
      if (pRegion == 'international') {
        prefs.setRegion(ContentRegion.international);
      } else if (pRegion == 'desi') {
        prefs.setRegion(ContentRegion.desi);
      }
    }

    return data;
  }

  Future<void> selectJourney(String journeyId) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    UserPreferences.instance.setJourneyId(journeyId);
    final region = UserPreferences.instance.isDesi ? 'desi' : 'international';

    // Only clear onboarding when switching to a different journey.
    // Re-selecting the same journey must not lock the user out of home.
    final existing = await getProfile(uid);
    final sameJourney = existing?.activeJourneyId?.trim() == journeyId;
    final keepOnboarding =
        sameJourney && (existing?.onboardingComplete ?? false);

    final batch = _db.batch();
    batch.set(_userRef(uid), {
      'activeJourneyId': journeyId,
      'onboardingComplete': keepOnboarding,
      'region': region,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(_journeyRef(uid, journeyId), {
      'journeyId': journeyId,
      'startedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  Future<void> saveJourneyDates({
    required String journeyId,
    DateTime? lastPeriodDate,
    DateTime? dueDate,
    DateTime? weddingDate,
    DateTime? cycleStartDate,
    DateTime? miscarriageDate,
    String? miscarriageType,
    String? pregnancyWeeksAtLoss,
    DateTime? deliveryDate,
    int? weeksPregnant,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    final dates = <String, dynamic>{};
    if (lastPeriodDate != null) {
      dates['lastPeriodDate'] = Timestamp.fromDate(lastPeriodDate);
    }
    if (dueDate != null) {
      dates['dueDate'] = Timestamp.fromDate(dueDate);
    }
    if (weddingDate != null) {
      dates['weddingDate'] = Timestamp.fromDate(weddingDate);
    }
    if (cycleStartDate != null) {
      dates['cycleStartDate'] = Timestamp.fromDate(cycleStartDate);
    }
    if (miscarriageDate != null) {
      dates['miscarriageDate'] = Timestamp.fromDate(miscarriageDate);
    }
    if (miscarriageType != null && miscarriageType.trim().isNotEmpty) {
      dates['miscarriageType'] = miscarriageType.trim();
    }
    if (pregnancyWeeksAtLoss != null &&
        pregnancyWeeksAtLoss.trim().isNotEmpty) {
      dates['pregnancyWeeksAtLoss'] = pregnancyWeeksAtLoss.trim();
    }
    if (deliveryDate != null) {
      dates['deliveryDate'] = Timestamp.fromDate(deliveryDate);
    }

    final ref = _journeyRef(uid, journeyId);
    final updates = <String, dynamic>{
      'journeyId': journeyId,
      'updatedAt': FieldValue.serverTimestamp(),
      for (final entry in dates.entries) 'dates.${entry.key}': entry.value,
    };
    if (weeksPregnant != null) {
      updates['weeksPregnant'] = weeksPregnant;
    }

    try {
      await ref.update(updates);
    } on FirebaseException catch (error) {
      if (error.code != 'not-found') rethrow;
      await ref.set({
        'journeyId': journeyId,
        'dates': dates,
        'weeksPregnant': ?weeksPregnant,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    if (weeksPregnant != null) {
      final userUpdates = <String, dynamic>{
        'weeksPregnant': weeksPregnant,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await _userRef(uid).set(userUpdates, SetOptions(merge: true));
      UserPreferences.instance.ensureWeeksPregnant(weeksPregnant);
    }
  }

  Future<void> savePlan({
    required String journeyId,
    required String planTier,
    required bool planYearly,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    final batch = _db.batch();
    batch.set(_userRef(uid), {
      'activeJourneyId': journeyId,
      'planTier': planTier,
      'planYearly': planYearly,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(_journeyRef(uid, journeyId), {
      'journeyId': journeyId,
      'plan': {'tier': planTier, 'yearly': planYearly},
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  Future<void> savePersonalize({
    required String journeyId,
    required Map<String, dynamic> personalize,
    String? displayName,
    int? weeksPregnant,
    int? daysPostpartum,
    String? babyName,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    final region = UserPreferences.instance.isDesi ? 'desi' : 'international';

    // Merge with existing personalize so we don't wipe other fields.
    final existingJourney = await getJourney(journeyId);
    final mergedPersonalize = <String, dynamic>{};
    final prev = existingJourney?['personalize'];
    if (prev is Map) {
      mergedPersonalize.addAll(Map<String, dynamic>.from(prev));
    }
    personalize.forEach((key, value) {
      mergedPersonalize[key] = value;
    });

    final userPatch = <String, dynamic>{
      'activeJourneyId': journeyId,
      'region': region,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (displayName != null && displayName.trim().isNotEmpty) {
      userPatch['displayName'] = displayName.trim();
    }
    if (weeksPregnant != null) {
      userPatch['weeksPregnant'] = weeksPregnant;
    }
    if (daysPostpartum != null) {
      userPatch['daysPostpartum'] = daysPostpartum;
    }
    if (babyName != null && babyName.trim().isNotEmpty) {
      userPatch['babyName'] = babyName.trim();
    }

    final journeyPatch = <String, dynamic>{
      'journeyId': journeyId,
      'personalize': mergedPersonalize,
      'region': region,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (weeksPregnant != null) {
      journeyPatch['weeksPregnant'] = weeksPregnant;
    }
    if (daysPostpartum != null) {
      journeyPatch['daysPostpartum'] = daysPostpartum;
    }
    if (babyName != null && babyName.trim().isNotEmpty) {
      journeyPatch['babyName'] = babyName.trim();
    }

    final batch = _db.batch();
    batch.set(_userRef(uid), userPatch, SetOptions(merge: true));
    batch.set(
      _journeyRef(uid, journeyId),
      journeyPatch,
      SetOptions(merge: true),
    );
    await batch.commit();

    final name = displayName?.trim();
    if (name != null && name.isNotEmpty) {
      try {
        await _auth.currentUser?.updateDisplayName(name);
      } catch (_) {}
    }

    if (weeksPregnant != null) {
      UserPreferences.instance.ensureWeeksPregnant(weeksPregnant);
    }
  }

  Future<Map<String, dynamic>?> getJourney(String journeyId) async {
    final uid = _uid;
    if (uid == null) return null;
    final snap = await _journeyRef(uid, journeyId).get();
    if (!snap.exists) return null;
    return snap.data();
  }

  static String dailyTaskDateKey([DateTime? date]) {
    final d = date ?? DateTime.now();
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  DocumentReference<Map<String, dynamic>> _dailyTasksRef(
    String uid,
    String journeyId,
    String dateKey,
  ) => _journeyRef(uid, journeyId).collection('dailyTasks').doc(dateKey);

  String _localDailyTasksKey(String journeyId, String dateKey) =>
      'daily_tasks_${_cacheUid}_${journeyId}_$dateKey';

  Map<String, bool> _parseTaskMap(dynamic raw) {
    if (raw is! Map) return {};
    final result = <String, bool>{};
    for (final entry in raw.entries) {
      final value = entry.value;
      if (value is bool) {
        result[entry.key.toString()] = value;
      }
    }
    return result;
  }

  Future<Map<String, bool>> _readLocalDailyTasks(
    String journeyId,
    String dateKey,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localDailyTasksKey(journeyId, dateKey));
    if (raw == null || raw.isEmpty) return {};
    try {
      return _parseTaskMap(jsonDecode(raw));
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeLocalDailyTasks(
    String journeyId,
    String dateKey,
    Map<String, bool> completed,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localDailyTasksKey(journeyId, dateKey),
      jsonEncode(completed),
    );
  }

  /// Returns taskId → done for the given day (defaults to today).
  /// Prefers Firebase when signed in; falls back to local cache.
  Future<Map<String, bool>> getDailyTaskCompletion({
    required String journeyId,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final local = await _readLocalDailyTasks(journeyId, key);

    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _dailyTasksRef(uid, journeyId, key).get();
      if (!snap.exists || snap.data() == null) return local;

      final remote = _parseTaskMap(snap.data()!['tasks']);
      if (remote.isEmpty) return local;

      // Keep local in sync with the server source of truth.
      await _writeLocalDailyTasks(journeyId, key, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  /// Saves full completion map for the day (local + Firebase).
  Future<void> saveDailyTaskCompletion({
    required String journeyId,
    required Map<String, bool> completed,
    String? dateKey,
    int? totalCount,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    await _writeLocalDailyTasks(journeyId, key, completed);

    final uid = _uid;
    if (uid == null) return;

    final doneCount = completed.values.where((v) => v).length;
    final total = totalCount ?? completed.length;

    await _dailyTasksRef(uid, journeyId, key).set({
      'date': key,
      'journeyId': journeyId,
      'tasks': completed,
      'completedCount': doneCount,
      'totalCount': total,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Updates a single task completion flag for the day (local + Firebase).
  /// Writes the full `tasks` map so nested flags stay consistent in Firestore.
  Future<void> setDailyTaskDone({
    required String journeyId,
    required String taskId,
    required bool done,
    String? dateKey,
    int? totalCount,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final tasks = Map<String, bool>.from(
      await getDailyTaskCompletion(journeyId: journeyId, dateKey: key),
    );
    tasks[taskId] = done;
    await saveDailyTaskCompletion(
      journeyId: journeyId,
      completed: tasks,
      dateKey: key,
      totalCount: totalCount ?? tasks.length,
    );
  }

  /// Last [days] of daily task completion for weekly insight charts.
  /// Prefers Firebase docs; fills gaps from local cache.
  Future<List<Map<String, dynamic>>> getDailyTaskWeekHistory({
    required String journeyId,
    int days = 7,
    DateTime? endDate,
    int fallbackTotal = 6,
  }) async {
    final end = endDate ?? DateTime.now();
    final endDay = DateTime(end.year, end.month, end.day);
    final labels = const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final result = <Map<String, dynamic>>[];

    for (var i = days - 1; i >= 0; i--) {
      final day = endDay.subtract(Duration(days: i));
      final key = dailyTaskDateKey(day);
      var tasks = await _readLocalDailyTasks(journeyId, key);
      var completedCount = tasks.values.where((v) => v).length;
      var totalCount = fallbackTotal;
      var hasDoc = tasks.isNotEmpty;

      final uid = _uid;
      if (uid != null) {
        try {
          final snap = await _dailyTasksRef(uid, journeyId, key).get();
          if (snap.exists && snap.data() != null) {
            final data = snap.data()!;
            final remote = _parseTaskMap(data['tasks']);
            if (remote.isNotEmpty) {
              tasks = remote;
              await _writeLocalDailyTasks(journeyId, key, remote);
            }
            completedCount =
                (data['completedCount'] as num?)?.toInt() ??
                tasks.values.where((v) => v).length;
            totalCount =
                (data['totalCount'] as num?)?.toInt() ??
                (tasks.isEmpty ? fallbackTotal : tasks.length);
            if (totalCount < completedCount) totalCount = completedCount;
            if (totalCount <= 0) totalCount = fallbackTotal;
            hasDoc = true;
          }
        } catch (_) {}
      } else if (tasks.isNotEmpty) {
        totalCount = tasks.length > fallbackTotal
            ? tasks.length
            : fallbackTotal;
        if (totalCount < completedCount) totalCount = completedCount;
      }

      result.add({
        'date': key,
        'weekday': day.weekday,
        'label': labels[day.weekday - 1],
        'day': day.day,
        'completed': completedCount,
        'total': totalCount,
        'percent': totalCount <= 0
            ? 0.0
            : (completedCount / totalCount).clamp(0.0, 1.0),
        'hasData': hasDoc || completedCount > 0,
      });
    }

    return result;
  }

  DocumentReference<Map<String, dynamic>> _reportGuideRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('reportGuide').doc('selections');

  String _localReportGuideKey(String journeyId) =>
      'report_guide_selections_${_cacheUid}_$journeyId';

  Map<String, Set<String>> _parseReportGuideSelections(dynamic raw) {
    if (raw is! Map) return {};
    final result = <String, Set<String>>{};
    for (final entry in raw.entries) {
      final categoryId = entry.key.toString();
      final value = entry.value;
      if (value is Map) {
        result[categoryId] = {
          for (final test in value.entries)
            if (test.value == true) test.key.toString(),
        };
      } else if (value is List) {
        result[categoryId] = {for (final item in value) item.toString()};
      }
    }
    return result;
  }

  Future<Map<String, Set<String>>> _readLocalReportGuide(
    String journeyId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localReportGuideKey(journeyId));
    if (raw == null || raw.isEmpty) return {};
    try {
      return _parseReportGuideSelections(jsonDecode(raw));
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeLocalReportGuide(
    String journeyId,
    Map<String, Set<String>> selections,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = {
      for (final entry in selections.entries) entry.key: entry.value.toList(),
    };
    await prefs.setString(_localReportGuideKey(journeyId), jsonEncode(encoded));
  }

  /// CategoryId → selected testIds for the health reports guide.
  Future<Map<String, Set<String>>> getReportGuideSelections({
    required String journeyId,
  }) async {
    final local = await _readLocalReportGuide(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _reportGuideRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;

      final remote = _parseReportGuideSelections(snap.data()!['categories']);
      if (remote.isEmpty) return local;

      await _writeLocalReportGuide(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  /// Saves the full selected set for one guide category (local + Firebase).
  Future<void> saveReportGuideCategorySelection({
    required String journeyId,
    required String categoryId,
    required Iterable<String> allTestIds,
    required Set<String> selectedIds,
  }) async {
    final local = await _readLocalReportGuide(journeyId);
    local[categoryId] = {...selectedIds};
    await _writeLocalReportGuide(journeyId, local);

    final uid = _uid;
    if (uid == null) return;

    final categoryMap = <String, bool>{
      for (final id in allTestIds) id: selectedIds.contains(id),
    };

    await _reportGuideRef(uid, journeyId).set({
      'journeyId': journeyId,
      'categories.$categoryId': categoryMap,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Toggles one test selection inside a guide category.
  Future<void> setReportGuideTestSelected({
    required String journeyId,
    required String categoryId,
    required String testId,
    required bool selected,
  }) async {
    final local = await _readLocalReportGuide(journeyId);
    final set = local.putIfAbsent(categoryId, () => <String>{});
    if (selected) {
      set.add(testId);
    } else {
      set.remove(testId);
    }
    await _writeLocalReportGuide(journeyId, local);

    final uid = _uid;
    if (uid == null) return;

    await _reportGuideRef(uid, journeyId).set({
      'journeyId': journeyId,
      'categories.$categoryId.$testId': selected,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  DocumentReference<Map<String, dynamic>> _mealPlanRef(
    String uid,
    String journeyId,
    String dateKey,
  ) => _journeyRef(uid, journeyId).collection('mealPlans').doc(dateKey);

  String _localMealPlanKey(String journeyId, String planId, String dateKey) =>
      'meal_plan_${_cacheUid}_${journeyId}_${planId}_$dateKey';

  Future<Map<String, bool>> _readLocalMealPlan(
    String journeyId,
    String planId,
    String dateKey,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localMealPlanKey(journeyId, planId, dateKey));
    if (raw == null || raw.isEmpty) return {};
    try {
      return _parseTaskMap(jsonDecode(raw));
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeLocalMealPlan(
    String journeyId,
    String planId,
    String dateKey,
    Map<String, bool> meals,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localMealPlanKey(journeyId, planId, dateKey),
      jsonEncode(meals),
    );
  }

  /// Returns mealId → done for a bridal meal plan (defaults to today).
  /// [planId] examples: `nutrition`, `planner`.
  Future<Map<String, bool>> getMealPlanCompletion({
    required String journeyId,
    required String planId,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final local = await _readLocalMealPlan(journeyId, planId, key);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _mealPlanRef(uid, journeyId, key).get();
      if (!snap.exists || snap.data() == null) return local;

      final plans = snap.data()!['plans'];
      if (plans is! Map) return local;
      final remote = _parseTaskMap(plans[planId]);
      if (remote.isEmpty) return local;

      await _writeLocalMealPlan(journeyId, planId, key, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  /// Saves full meal completion map for one plan type (local + Firebase).
  Future<void> saveMealPlanCompletion({
    required String journeyId,
    required String planId,
    required Map<String, bool> meals,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    await _writeLocalMealPlan(journeyId, planId, key, meals);

    final uid = _uid;
    if (uid == null) return;

    await _mealPlanRef(uid, journeyId, key).set({
      'date': key,
      'journeyId': journeyId,
      'plans.$planId': meals,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Updates a single meal completion flag (local + Firebase).
  Future<void> setMealPlanDone({
    required String journeyId,
    required String planId,
    required String mealId,
    required bool done,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final local = await _readLocalMealPlan(journeyId, planId, key);
    local[mealId] = done;
    await _writeLocalMealPlan(journeyId, planId, key, local);

    final uid = _uid;
    if (uid == null) return;

    await _mealPlanRef(uid, journeyId, key).set({
      'date': key,
      'journeyId': journeyId,
      'plans.$planId.$mealId': done,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  DocumentReference<Map<String, dynamic>> _nutritionSettingsRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('nutrition').doc('settings');

  String _localNutritionSettingsKey(String journeyId) =>
      'nutrition_settings_${_cacheUid}_$journeyId';

  Future<Map<String, dynamic>> _readLocalNutritionSettings(
    String journeyId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localNutritionSettingsKey(journeyId));
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic>
          ? decoded
          : Map<String, dynamic>.from(decoded as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeLocalNutritionSettings(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localNutritionSettingsKey(journeyId),
      jsonEncode(data),
    );
  }

  Future<Map<String, dynamic>> _getNutritionSettings({
    required String journeyId,
  }) async {
    final local = await _readLocalNutritionSettings(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _nutritionSettingsRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = snap.data()!;
      await _writeLocalNutritionSettings(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> _saveNutritionSettings({
    required String journeyId,
    required Map<String, dynamic> patch,
  }) async {
    final local = await _readLocalNutritionSettings(journeyId);
    final merged = {...local, ...patch};
    await _writeLocalNutritionSettings(journeyId, merged);

    final uid = _uid;
    if (uid == null) return;

    await _nutritionSettingsRef(uid, journeyId).set({
      'journeyId': journeyId,
      ...patch,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// User-added meals for Bridal Nutrition (persist across days).
  Future<List<Map<String, dynamic>>> getNutritionCustomMeals({
    required String journeyId,
  }) async {
    final data = await _getNutritionSettings(journeyId: journeyId);
    final raw = data['customMeals'];
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  Future<void> saveNutritionCustomMeals({
    required String journeyId,
    required List<Map<String, dynamic>> meals,
  }) async {
    await _saveNutritionSettings(
      journeyId: journeyId,
      patch: {'customMeals': meals},
    );
  }

  /// Meal reminders configured from Nutrition Guide.
  Future<List<Map<String, dynamic>>> getNutritionReminders({
    required String journeyId,
  }) async {
    final data = await _getNutritionSettings(journeyId: journeyId);
    final raw = data['reminders'];
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  Future<void> saveNutritionReminders({
    required String journeyId,
    required List<Map<String, dynamic>> reminders,
  }) async {
    await _saveNutritionSettings(
      journeyId: journeyId,
      patch: {'reminders': reminders},
    );
  }

  /// Per-meal overrides (favorites, renamed meals, replacements).
  Future<Map<String, Map<String, dynamic>>> getNutritionMealState({
    required String journeyId,
  }) async {
    final data = await _getNutritionSettings(journeyId: journeyId);
    final raw = data['mealState'];
    if (raw is! Map) return {};
    final out = <String, Map<String, dynamic>>{};
    raw.forEach((key, value) {
      if (value is Map) {
        out[key.toString()] = Map<String, dynamic>.from(value);
      }
    });
    return out;
  }

  Future<void> upsertNutritionMealState({
    required String journeyId,
    required String mealId,
    required Map<String, dynamic> entry,
  }) async {
    final existing = await getNutritionMealState(journeyId: journeyId);
    existing[mealId] = {...?existing[mealId], ...entry};
    await _saveNutritionSettings(
      journeyId: journeyId,
      patch: {'mealState': existing},
    );
  }

  Future<Map<String, dynamic>> getDietPreferences({
    required String journeyId,
  }) async {
    final data = await _getNutritionSettings(journeyId: journeyId);
    final raw = data['dietPreferences'];
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return {};
  }

  Future<void> saveDietPreferences({
    required String journeyId,
    required Map<String, dynamic> preferences,
  }) async {
    await _saveNutritionSettings(
      journeyId: journeyId,
      patch: {'dietPreferences': preferences},
    );
  }

  Future<bool> getNutritionBookmark({
    required String journeyId,
    required String key,
  }) async {
    final data = await _getNutritionSettings(journeyId: journeyId);
    final raw = data['bookmarks'];
    if (raw is! Map) return false;
    return raw[key] == true;
  }

  Future<void> setNutritionBookmark({
    required String journeyId,
    required String key,
    required bool value,
  }) async {
    final data = await _getNutritionSettings(journeyId: journeyId);
    final bookmarks = <String, dynamic>{
      if (data['bookmarks'] is Map)
        ...Map<String, dynamic>.from(data['bookmarks'] as Map),
      key: value,
    };
    await _saveNutritionSettings(
      journeyId: journeyId,
      patch: {'bookmarks': bookmarks},
    );
  }

  // ─── Positive Affirmations (journey/affirmations/settings) ───────────────

  DocumentReference<Map<String, dynamic>> _affirmationSettingsRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('affirmations').doc('settings');

  String _localAffirmationSettingsKey(String journeyId) =>
      'affirmation_settings_${_cacheUid}_$journeyId';

  Future<Map<String, dynamic>> _readLocalAffirmationSettings(
    String journeyId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localAffirmationSettingsKey(journeyId));
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic>
          ? decoded
          : Map<String, dynamic>.from(decoded as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeLocalAffirmationSettings(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localAffirmationSettingsKey(journeyId),
      jsonEncode(data),
    );
  }

  Future<Map<String, dynamic>> getAffirmationSettings({
    required String journeyId,
  }) async {
    final local = await _readLocalAffirmationSettings(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _affirmationSettingsRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = snap.data()!;
      await _writeLocalAffirmationSettings(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveAffirmationSettings({
    required String journeyId,
    required Map<String, dynamic> patch,
  }) async {
    final local = await _readLocalAffirmationSettings(journeyId);
    final merged = {...local, ...patch};
    await _writeLocalAffirmationSettings(journeyId, merged);

    final uid = _uid;
    if (uid == null) return;

    await _affirmationSettingsRef(uid, journeyId).set({
      'journeyId': journeyId,
      ...patch,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ─── Guided Meditation (journey/meditation/settings) ─────────────────────

  DocumentReference<Map<String, dynamic>> _meditationSettingsRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('meditation').doc('settings');

  String _localMeditationSettingsKey(String journeyId) =>
      'meditation_settings_${_cacheUid}_$journeyId';

  Future<Map<String, dynamic>> _readLocalMeditationSettings(
    String journeyId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localMeditationSettingsKey(journeyId));
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic>
          ? decoded
          : Map<String, dynamic>.from(decoded as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeLocalMeditationSettings(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localMeditationSettingsKey(journeyId),
      jsonEncode(data),
    );
  }

  Future<Map<String, dynamic>> getMeditationSettings({
    required String journeyId,
  }) async {
    final local = await _readLocalMeditationSettings(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _meditationSettingsRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = snap.data()!;
      await _writeLocalMeditationSettings(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveMeditationSettings({
    required String journeyId,
    required Map<String, dynamic> patch,
  }) async {
    final local = await _readLocalMeditationSettings(journeyId);
    final merged = {...local, ...patch};
    await _writeLocalMeditationSettings(journeyId, merged);

    final uid = _uid;
    if (uid == null) return;

    await _meditationSettingsRef(uid, journeyId).set({
      'journeyId': journeyId,
      ...patch,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Marks a guided meditation as completed and bumps play count.
  Future<void> recordMeditationCompletion({
    required String journeyId,
    required String meditationId,
    required int minutes,
  }) async {
    final current = await getMeditationSettings(journeyId: journeyId);
    final completed = <String>{
      for (final item in (current['completedIds'] as List?) ?? const [])
        if ((item?.toString() ?? '').isNotEmpty) item.toString(),
    }..add(meditationId);

    final countsRaw = current['playCounts'];
    final playCounts = <String, dynamic>{
      if (countsRaw is Map) ...Map<String, dynamic>.from(countsRaw),
    };
    final prev = (playCounts[meditationId] as num?)?.toInt() ?? 0;
    playCounts[meditationId] = prev + 1;

    final totalMinutes =
        ((current['totalMinutes'] as num?)?.toInt() ?? 0) + minutes;

    await saveMeditationSettings(
      journeyId: journeyId,
      patch: {
        'bookmarked': current['bookmarked'] == true,
        'category': current['category']?.toString() ?? 'all',
        'completedIds': completed.toList(),
        'playCounts': playCounts,
        'totalMinutes': totalMinutes,
        'lastCompletedId': meditationId,
        'lastCompletedAt': DateTime.now().toIso8601String(),
      },
    );
  }

  // ─── Journal (journey/journalEntries + journal/settings) ────────────────

  DocumentReference<Map<String, dynamic>> _journalEntryRef(
    String uid,
    String journeyId,
    String entryId,
  ) => _journeyRef(uid, journeyId).collection('journalEntries').doc(entryId);

  DocumentReference<Map<String, dynamic>> _journalSettingsRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('journal').doc('settings');

  String _localJournalEntriesKey(String journeyId) =>
      'journal_entries_${_cacheUid}_$journeyId';

  String _localJournalSettingsKey(String journeyId) =>
      'journal_settings_${_cacheUid}_$journeyId';

  Map<String, dynamic> _normalizeJournalEntry(
    Map<String, dynamic> raw, {
    String? id,
  }) {
    final entryId =
        (raw['id'] ?? id)?.toString() ??
        DateTime.now().millisecondsSinceEpoch.toString();
    var createdAtMs = (raw['createdAtMs'] as num?)?.toInt();
    if (createdAtMs == null) {
      final iso = raw['createdAt']?.toString();
      createdAtMs = iso != null
          ? (DateTime.tryParse(iso)?.millisecondsSinceEpoch ??
                DateTime.now().millisecondsSinceEpoch)
          : DateTime.now().millisecondsSinceEpoch;
    }
    final updatedAtMs = (raw['updatedAtMs'] as num?)?.toInt() ?? createdAtMs;
    return <String, dynamic>{
      'id': entryId,
      'text': raw['text']?.toString() ?? '',
      'kind': raw['kind']?.toString() ?? 'freeWrite',
      'createdAtMs': createdAtMs,
      'updatedAtMs': updatedAtMs,
    };
  }

  Future<List<Map<String, dynamic>>> _readLocalJournalEntries(
    String journeyId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localJournalEntriesKey(journeyId));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map)
            _normalizeJournalEntry(Map<String, dynamic>.from(item)),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> _writeLocalJournalEntries(
    String journeyId,
    List<Map<String, dynamic>> entries,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localJournalEntriesKey(journeyId),
      jsonEncode(entries),
    );
  }

  Future<List<Map<String, dynamic>>> getJournalEntries({
    required String journeyId,
  }) async {
    final local = await _readLocalJournalEntries(journeyId);
    final uid = _uid;
    if (uid == null) {
      return [...local]..sort(
        (a, b) => ((b['createdAtMs'] as num?)?.toInt() ?? 0).compareTo(
          (a['createdAtMs'] as num?)?.toInt() ?? 0,
        ),
      );
    }

    try {
      final snap = await _journeyRef(
        uid,
        journeyId,
      ).collection('journalEntries').get();
      final remote =
          [
            for (final doc in snap.docs)
              _normalizeJournalEntry(doc.data(), id: doc.id),
          ]..sort(
            (a, b) => ((b['createdAtMs'] as num?)?.toInt() ?? 0).compareTo(
              (a['createdAtMs'] as num?)?.toInt() ?? 0,
            ),
          );
      await _writeLocalJournalEntries(journeyId, remote);
      return remote;
    } catch (_) {
      return [...local]..sort(
        (a, b) => ((b['createdAtMs'] as num?)?.toInt() ?? 0).compareTo(
          (a['createdAtMs'] as num?)?.toInt() ?? 0,
        ),
      );
    }
  }

  Future<Map<String, dynamic>> saveJournalEntry({
    required String journeyId,
    required Map<String, dynamic> entry,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    final now = DateTime.now().millisecondsSinceEpoch;
    final existingId = entry['id']?.toString();
    final id = (existingId != null && existingId.isNotEmpty)
        ? existingId
        : '${now}_${uid.substring(0, uid.length.clamp(0, 6))}';

    final text = entry['text']?.toString().trim() ?? '';
    if (text.isEmpty) throw StateError('Write something first');

    final cleaned = _normalizeJournalEntry({
      ...entry,
      'id': id,
      'text': text,
      'createdAtMs': entry['createdAtMs'] ?? now,
      'updatedAtMs': now,
    }, id: id);

    final all = await getJournalEntries(journeyId: journeyId);
    final next = <Map<String, dynamic>>[
      cleaned,
      for (final e in all)
        if (e['id']?.toString() != id) e,
    ];
    await _writeLocalJournalEntries(journeyId, next);

    await _journalEntryRef(uid, journeyId, id).set({
      'journeyId': journeyId,
      ...cleaned,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return cleaned;
  }

  Future<void> deleteJournalEntry({
    required String journeyId,
    required String entryId,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    final all = await getJournalEntries(journeyId: journeyId);
    final next = [
      for (final e in all)
        if (e['id']?.toString() != entryId) e,
    ];
    await _writeLocalJournalEntries(journeyId, next);
    await _journalEntryRef(uid, journeyId, entryId).delete();
  }

  Future<Map<String, dynamic>> getJournalSettings({
    required String journeyId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final localRaw = prefs.getString(_localJournalSettingsKey(journeyId));
    var local = <String, dynamic>{};
    if (localRaw != null && localRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(localRaw);
        if (decoded is Map) local = Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }

    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _journalSettingsRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = snap.data()!;
      await prefs.setString(
        _localJournalSettingsKey(journeyId),
        jsonEncode(remote),
      );
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveJournalSettings({
    required String journeyId,
    required Map<String, dynamic> patch,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await getJournalSettings(journeyId: journeyId);
    final merged = {...current, ...patch};
    await prefs.setString(
      _localJournalSettingsKey(journeyId),
      jsonEncode(merged),
    );

    final uid = _uid;
    if (uid == null) return;

    await _journalSettingsRef(uid, journeyId).set({
      'journeyId': journeyId,
      ...patch,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  DocumentReference<Map<String, dynamic>> _dailyPlanSettingsRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('dailyPlan').doc('settings');

  String _localDailyPlanSettingsKey(String journeyId) =>
      'daily_plan_settings_${_cacheUid}_$journeyId';

  Future<Map<String, dynamic>> _readLocalDailyPlanSettings(
    String journeyId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localDailyPlanSettingsKey(journeyId));
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic>
          ? decoded
          : Map<String, dynamic>.from(decoded as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeLocalDailyPlanSettings(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localDailyPlanSettingsKey(journeyId),
      jsonEncode(data),
    );
  }

  Future<Map<String, dynamic>> _getDailyPlanSettings({
    required String journeyId,
  }) async {
    final local = await _readLocalDailyPlanSettings(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _dailyPlanSettingsRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = snap.data()!;
      await _writeLocalDailyPlanSettings(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> _saveDailyPlanSettings({
    required String journeyId,
    required Map<String, dynamic> patch,
  }) async {
    final local = await _readLocalDailyPlanSettings(journeyId);
    final merged = {...local, ...patch};
    await _writeLocalDailyPlanSettings(journeyId, merged);

    final uid = _uid;
    if (uid == null) return;

    await _dailyPlanSettingsRef(uid, journeyId).set({
      'journeyId': journeyId,
      ...patch,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// User-added Today's Plan checklist items.
  Future<List<Map<String, dynamic>>> getPlanCustomTasks({
    required String journeyId,
  }) async {
    final data = await _getDailyPlanSettings(journeyId: journeyId);
    final raw = data['customTasks'];
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  Future<void> savePlanCustomTasks({
    required String journeyId,
    required List<Map<String, dynamic>> tasks,
  }) async {
    await _saveDailyPlanSettings(
      journeyId: journeyId,
      patch: {'customTasks': tasks},
    );
  }

  /// Reminders for Today's Plan checklist items.
  Future<List<Map<String, dynamic>>> getPlanReminders({
    required String journeyId,
  }) async {
    final data = await _getDailyPlanSettings(journeyId: journeyId);
    final raw = data['reminders'];
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  Future<void> savePlanReminders({
    required String journeyId,
    required List<Map<String, dynamic>> reminders,
  }) async {
    await _saveDailyPlanSettings(
      journeyId: journeyId,
      patch: {'reminders': reminders},
    );
  }

  DocumentReference<Map<String, dynamic>> _workoutDayRef(
    String uid,
    String journeyId,
    String dateKey,
  ) => _journeyRef(uid, journeyId).collection('workouts').doc(dateKey);

  String _localWorkoutDayKey(String journeyId, String dateKey) =>
      'workout_day_${_cacheUid}_${journeyId}_$dateKey';

  Future<Map<String, bool>> _readLocalWorkoutDay(
    String journeyId,
    String dateKey,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localWorkoutDayKey(journeyId, dateKey));
    if (raw == null || raw.isEmpty) return {};
    try {
      return _parseTaskMap(jsonDecode(raw));
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeLocalWorkoutDay(
    String journeyId,
    String dateKey,
    Map<String, bool> exercises,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localWorkoutDayKey(journeyId, dateKey),
      jsonEncode(exercises),
    );
  }

  /// Returns exerciseId → done for today's bridal workout.
  Future<Map<String, bool>> getWorkoutCompletion({
    required String journeyId,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final local = await _readLocalWorkoutDay(journeyId, key);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _workoutDayRef(uid, journeyId, key).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _parseTaskMap(snap.data()!['exercises']);
      if (remote.isEmpty) return local;
      await _writeLocalWorkoutDay(journeyId, key, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  /// Updates a single exercise completion flag (local + Firebase).
  Future<void> setWorkoutDone({
    required String journeyId,
    required String exerciseId,
    required bool done,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final local = await _readLocalWorkoutDay(journeyId, key);
    local[exerciseId] = done;
    await _writeLocalWorkoutDay(journeyId, key, local);

    final uid = _uid;
    if (uid == null) return;

    await _workoutDayRef(uid, journeyId, key).set({
      'date': key,
      'journeyId': journeyId,
      'exercises.$exerciseId': done,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  DocumentReference<Map<String, dynamic>> _workoutPlanSettingsRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('workoutPlan').doc('settings');

  String _localWorkoutPlanSettingsKey(String journeyId) =>
      'workout_plan_settings_${_cacheUid}_$journeyId';

  Future<Map<String, dynamic>> _readLocalWorkoutPlanSettings(
    String journeyId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localWorkoutPlanSettingsKey(journeyId));
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic>
          ? decoded
          : Map<String, dynamic>.from(decoded as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeLocalWorkoutPlanSettings(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localWorkoutPlanSettingsKey(journeyId),
      jsonEncode(data),
    );
  }

  Future<Map<String, dynamic>> _getWorkoutPlanSettings({
    required String journeyId,
  }) async {
    final local = await _readLocalWorkoutPlanSettings(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _workoutPlanSettingsRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = snap.data()!;
      await _writeLocalWorkoutPlanSettings(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> _saveWorkoutPlanSettings({
    required String journeyId,
    required Map<String, dynamic> patch,
  }) async {
    final local = await _readLocalWorkoutPlanSettings(journeyId);
    final merged = {...local, ...patch};
    await _writeLocalWorkoutPlanSettings(journeyId, merged);

    final uid = _uid;
    if (uid == null) return;

    await _workoutPlanSettingsRef(uid, journeyId).set({
      'journeyId': journeyId,
      ...patch,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// User-added bridal workout exercises.
  Future<List<Map<String, dynamic>>> getWorkoutCustomExercises({
    required String journeyId,
  }) async {
    final data = await _getWorkoutPlanSettings(journeyId: journeyId);
    final raw = data['customExercises'];
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  Future<void> saveWorkoutCustomExercises({
    required String journeyId,
    required List<Map<String, dynamic>> exercises,
  }) async {
    await _saveWorkoutPlanSettings(
      journeyId: journeyId,
      patch: {'customExercises': exercises},
    );
  }

  /// Reminders for bridal workout exercises.
  Future<List<Map<String, dynamic>>> getWorkoutReminders({
    required String journeyId,
  }) async {
    final data = await _getWorkoutPlanSettings(journeyId: journeyId);
    final raw = data['reminders'];
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  Future<void> saveWorkoutReminders({
    required String journeyId,
    required List<Map<String, dynamic>> reminders,
  }) async {
    await _saveWorkoutPlanSettings(
      journeyId: journeyId,
      patch: {'reminders': reminders},
    );
  }

  DocumentReference<Map<String, dynamic>> _budgetPlanRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('budget').doc('plan');

  String _localBudgetPlanKey(String journeyId) =>
      'budget_plan_${_cacheUid}_$journeyId';

  Future<Map<String, dynamic>> _readLocalBudgetPlan(String journeyId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localBudgetPlanKey(journeyId));
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic>
          ? decoded
          : Map<String, dynamic>.from(decoded as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeLocalBudgetPlan(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localBudgetPlanKey(journeyId), jsonEncode(data));
  }

  /// Bridal wedding budget plan (total + expense categories).
  Future<Map<String, dynamic>> getBudgetPlan({
    required String journeyId,
  }) async {
    final local = await _readLocalBudgetPlan(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _budgetPlanRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = snap.data()!;
      await _writeLocalBudgetPlan(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveBudgetPlan({
    required String journeyId,
    required int totalBudget,
    required List<Map<String, dynamic>> expenses,
  }) async {
    final data = <String, dynamic>{
      'journeyId': journeyId,
      'totalBudget': totalBudget,
      'expenses': expenses,
    };
    await _writeLocalBudgetPlan(journeyId, data);

    final uid = _uid;
    if (uid == null) return;

    await _budgetPlanRef(uid, journeyId).set({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  DocumentReference<Map<String, dynamic>> _venuesShortlistRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('venues').doc('shortlist');

  String _localVenuesShortlistKey(String journeyId) =>
      'venues_shortlist_${_cacheUid}_$journeyId';

  Future<List<String>> _readLocalVenueShortlist(String journeyId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localVenuesShortlistKey(journeyId));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final id in decoded)
          if (id != null && id.toString().isNotEmpty) id.toString(),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> _writeLocalVenueShortlist(
    String journeyId,
    List<String> venueIds,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localVenuesShortlistKey(journeyId),
      jsonEncode(venueIds),
    );
  }

  /// Saved bridal venue shortlist IDs.
  Future<List<String>> getVenueShortlist({required String journeyId}) async {
    final local = await _readLocalVenueShortlist(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _venuesShortlistRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final raw = snap.data()!['venueIds'];
      if (raw is! List) return local;
      final remote = [
        for (final id in raw)
          if (id != null && id.toString().isNotEmpty) id.toString(),
      ];
      await _writeLocalVenueShortlist(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveVenueShortlist({
    required String journeyId,
    required List<String> venueIds,
  }) async {
    await _writeLocalVenueShortlist(journeyId, venueIds);

    final uid = _uid;
    if (uid == null) return;

    await _venuesShortlistRef(uid, journeyId).set({
      'journeyId': journeyId,
      'venueIds': venueIds,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  DocumentReference<Map<String, dynamic>> _weddingChecklistRef(
    String uid,
    String journeyId,
  ) => _journeyRef(
    uid,
    journeyId,
  ).collection('weddingChecklist').doc('progress');

  String _localWeddingChecklistKey(String journeyId) =>
      'wedding_checklist_${_cacheUid}_$journeyId';

  Future<Map<String, dynamic>> _readLocalWeddingChecklist(
    String journeyId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localWeddingChecklistKey(journeyId));
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic>
          ? decoded
          : Map<String, dynamic>.from(decoded as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeLocalWeddingChecklist(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localWeddingChecklistKey(journeyId),
      jsonEncode(data),
    );
  }

  Future<Map<String, dynamic>> getWeddingChecklist({
    required String journeyId,
  }) async {
    final local = await _readLocalWeddingChecklist(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _weddingChecklistRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = snap.data()!;
      // Don't persist Timestamp objects into SharedPreferences JSON.
      final sanitized = Map<String, dynamic>.from(remote)..remove('updatedAt');
      await _writeLocalWeddingChecklist(journeyId, sanitized);
      return sanitized;
    } catch (_) {
      return local;
    }
  }

  Future<Map<String, bool>> getWeddingChecklistTasks({
    required String journeyId,
  }) async {
    final data = await getWeddingChecklist(journeyId: journeyId);
    return _parseTaskMap(data['tasks']);
  }

  Future<void> setWeddingChecklistTaskDone({
    required String journeyId,
    required String taskId,
    required bool done,
  }) async {
    final local = await _readLocalWeddingChecklist(journeyId);
    final tasks = _parseTaskMap(local['tasks']);
    tasks[taskId] = done;
    local['tasks'] = tasks;
    await _writeLocalWeddingChecklist(journeyId, local);

    final uid = _uid;
    if (uid == null) return;

    await _weddingChecklistRef(uid, journeyId).set({
      'journeyId': journeyId,
      'tasks.$taskId': done,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<List<Map<String, dynamic>>> getWeddingChecklistCustomTasks({
    required String journeyId,
  }) async {
    final data = await getWeddingChecklist(journeyId: journeyId);
    final raw = data['customTasks'];
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  Future<void> saveWeddingChecklistCustomTasks({
    required String journeyId,
    required List<Map<String, dynamic>> tasks,
  }) async {
    final local = await _readLocalWeddingChecklist(journeyId);
    local['customTasks'] = tasks;
    await _writeLocalWeddingChecklist(journeyId, local);

    final uid = _uid;
    if (uid == null) return;

    await _weddingChecklistRef(uid, journeyId).set({
      'journeyId': journeyId,
      'customTasks': tasks,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> saveWeddingChecklistDate({
    required String journeyId,
    required DateTime date,
  }) async {
    final clean = DateTime(date.year, date.month, date.day);
    final iso =
        '${clean.year.toString().padLeft(4, '0')}-${clean.month.toString().padLeft(2, '0')}-${clean.day.toString().padLeft(2, '0')}';

    final local = await _readLocalWeddingChecklist(journeyId);
    local['weddingDate'] = iso;
    await _writeLocalWeddingChecklist(journeyId, local);
    UserPreferences.instance.setWeddingDate(clean);

    final uid = _uid;
    if (uid == null) return;

    await _weddingChecklistRef(uid, journeyId).set({
      'journeyId': journeyId,
      'weddingDate': iso,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  DocumentReference<Map<String, dynamic>> _bridalJourneyRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('bridalJourney').doc('progress');

  String _localBridalJourneyKey(String journeyId) =>
      'bridal_journey_${_cacheUid}_$journeyId';

  Future<Map<String, dynamic>> _readLocalBridalJourney(String journeyId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localBridalJourneyKey(journeyId));
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic>
          ? decoded
          : Map<String, dynamic>.from(decoded as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeLocalBridalJourney(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localBridalJourneyKey(journeyId), jsonEncode(data));
  }

  /// Bridal My Journey progress (start date + phase milestones).
  Future<Map<String, dynamic>> getBridalJourneyProgress({
    required String journeyId,
  }) async {
    final local = await _readLocalBridalJourney(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _bridalJourneyRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = Map<String, dynamic>.from(snap.data()!)
        ..remove('updatedAt');
      await _writeLocalBridalJourney(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveBridalJourneyStartDate({
    required String journeyId,
    required DateTime date,
  }) async {
    final clean = DateTime(date.year, date.month, date.day);
    final iso =
        '${clean.year.toString().padLeft(4, '0')}-${clean.month.toString().padLeft(2, '0')}-${clean.day.toString().padLeft(2, '0')}';

    final local = await _readLocalBridalJourney(journeyId);
    local['startDate'] = iso;
    await _writeLocalBridalJourney(journeyId, local);

    final uid = _uid;
    if (uid == null) return;

    await _bridalJourneyRef(uid, journeyId).set({
      'journeyId': journeyId,
      'startDate': iso,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> saveBridalJourneyHorizonDays({
    required String journeyId,
    required int horizonDays,
  }) async {
    final days = horizonDays.clamp(1, 800);
    final local = await _readLocalBridalJourney(journeyId);
    local['horizonDays'] = days;
    await _writeLocalBridalJourney(journeyId, local);

    final uid = _uid;
    if (uid == null) return;

    await _bridalJourneyRef(uid, journeyId).set({
      'journeyId': journeyId,
      'horizonDays': days,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> saveBridalJourneyNote({
    required String journeyId,
    required String note,
  }) async {
    final trimmed = note.trim();
    final local = await _readLocalBridalJourney(journeyId);
    local['note'] = trimmed;
    await _writeLocalBridalJourney(journeyId, local);

    final uid = _uid;
    if (uid == null) return;

    await _bridalJourneyRef(uid, journeyId).set({
      'journeyId': journeyId,
      'note': trimmed,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> setBridalJourneyMilestoneDone({
    required String journeyId,
    required String milestoneId,
    required bool done,
  }) async {
    final local = await _readLocalBridalJourney(journeyId);
    final milestones = _parseTaskMap(local['milestones']);
    milestones[milestoneId] = done;
    local['milestones'] = milestones;
    await _writeLocalBridalJourney(journeyId, local);

    final uid = _uid;
    if (uid == null) return;

    await _bridalJourneyRef(uid, journeyId).set({
      'journeyId': journeyId,
      'milestones.$milestoneId': done,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  DocumentReference<Map<String, dynamic>> _pregnantJourneyRef(
    String uid,
    String journeyId,
  ) =>
      _journeyRef(uid, journeyId).collection('pregnantJourney').doc('progress');

  String _localPregnantJourneyKey(String journeyId) =>
      'pregnant_journey_${_cacheUid}_$journeyId';

  Future<Map<String, dynamic>> _readLocalPregnantJourney(
    String journeyId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localPregnantJourneyKey(journeyId));
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic>
          ? decoded
          : Map<String, dynamic>.from(decoded as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeLocalPregnantJourney(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localPregnantJourneyKey(journeyId),
      jsonEncode(data),
    );
  }

  /// Pregnancy My Journey progress (start date + trimester milestones).
  Future<Map<String, dynamic>> getPregnantJourneyProgress({
    required String journeyId,
  }) async {
    final local = await _readLocalPregnantJourney(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _pregnantJourneyRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = Map<String, dynamic>.from(snap.data()!)
        ..remove('updatedAt');
      await _writeLocalPregnantJourney(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> savePregnantJourneyStartDate({
    required String journeyId,
    required DateTime date,
  }) async {
    final clean = DateTime(date.year, date.month, date.day);
    final iso =
        '${clean.year.toString().padLeft(4, '0')}-${clean.month.toString().padLeft(2, '0')}-${clean.day.toString().padLeft(2, '0')}';

    final local = await _readLocalPregnantJourney(journeyId);
    local['startDate'] = iso;
    await _writeLocalPregnantJourney(journeyId, local);

    final uid = _uid;
    if (uid == null) return;

    await _pregnantJourneyRef(uid, journeyId).set({
      'journeyId': journeyId,
      'startDate': iso,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> savePregnantJourneyNote({
    required String journeyId,
    required String note,
  }) async {
    final trimmed = note.trim();
    final local = await _readLocalPregnantJourney(journeyId);
    local['note'] = trimmed;
    await _writeLocalPregnantJourney(journeyId, local);

    final uid = _uid;
    if (uid == null) return;

    await _pregnantJourneyRef(uid, journeyId).set({
      'journeyId': journeyId,
      'note': trimmed,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> setPregnantJourneyMilestoneDone({
    required String journeyId,
    required String milestoneId,
    required bool done,
  }) async {
    final local = await _readLocalPregnantJourney(journeyId);
    final milestones = _parseTaskMap(local['milestones']);
    milestones[milestoneId] = done;
    local['milestones'] = milestones;
    await _writeLocalPregnantJourney(journeyId, local);

    final uid = _uid;
    if (uid == null) return;

    await _pregnantJourneyRef(uid, journeyId).set({
      'journeyId': journeyId,
      'milestones.$milestoneId': done,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  DocumentReference<Map<String, dynamic>> _profileToolsRef(
    String uid,
    String journeyId,
    String toolType,
  ) => _journeyRef(uid, journeyId).collection('profileTools').doc(toolType);

  String _localProfileToolsKey(String journeyId, String toolType) =>
      'profile_tools_${_cacheUid}_${journeyId}_$toolType';

  Future<List<Map<String, dynamic>>> _readLocalProfileTools(
    String journeyId,
    String toolType,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localProfileToolsKey(journeyId, toolType));
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _writeLocalProfileTools(
    String journeyId,
    String toolType,
    List<Map<String, dynamic>> items,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localProfileToolsKey(journeyId, toolType),
      jsonEncode(items),
    );
  }

  /// Profile hub tools: reminders / notes / bookmarks / calendar / checkups.
  Future<List<Map<String, dynamic>>> getProfileToolItems({
    required String journeyId,
    required String toolType,
  }) async {
    final local = await _readLocalProfileTools(journeyId, toolType);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _profileToolsRef(uid, journeyId, toolType).get();
      if (!snap.exists || snap.data() == null) return local;
      final raw = snap.data()!['items'];
      if (raw is! List) return local;
      final remote = raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      await _writeLocalProfileTools(journeyId, toolType, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Map<String, dynamic> _sanitizeProfileToolItem(
    Map<String, dynamic> e, {
    required String toolType,
  }) {
    final id = e['id']?.toString().trim().isNotEmpty == true
        ? e['id'].toString()
        : DateTime.now().millisecondsSinceEpoch.toString();
    final title = (e['title'] ?? '').toString().trim();

    if (toolType == 'checkups') {
      return <String, dynamic>{
        'id': id,
        'title': title,
        'note': (e['note'] ?? e['subtitle'] ?? '').toString(),
        'done': e['done'] == true,
        if (e['dateMs'] != null) 'dateMs': (e['dateMs'] as num?)?.toInt(),
        if (e['hour'] != null) 'hour': (e['hour'] as num?)?.toInt(),
        if (e['minute'] != null) 'minute': (e['minute'] as num?)?.toInt(),
        'reminderEnabled': e['reminderEnabled'] == true,
        if (e['reminderHour'] != null)
          'reminderHour': (e['reminderHour'] as num?)?.toInt(),
        if (e['reminderMinute'] != null)
          'reminderMinute': (e['reminderMinute'] as num?)?.toInt(),
        'days': _parseReminderDays(e['days']),
        'isCustom': e['isCustom'] == true,
        if (e['kind'] != null) 'kind': e['kind'].toString(),
        if (e['dayOffset'] != null)
          'dayOffset': (e['dayOffset'] as num?)?.toInt(),
        if (e['basedOnDeliveryMs'] != null)
          'basedOnDeliveryMs': (e['basedOnDeliveryMs'] as num?)?.toInt(),
        if (e['basedOnLossMs'] != null)
          'basedOnLossMs': (e['basedOnLossMs'] as num?)?.toInt(),
        if (e['weekStart'] != null)
          'weekStart': (e['weekStart'] as num?)?.toInt(),
        if (e['weekEnd'] != null) 'weekEnd': (e['weekEnd'] as num?)?.toInt(),
        if (e['trimester'] != null)
          'trimester': (e['trimester'] as num?)?.toInt(),
        'recommended': e['recommended'] == true,
        if (e['templateId'] != null) 'templateId': e['templateId'].toString(),
      };
    }

    if (toolType == 'baby_checkups') {
      final prep = <String>[];
      final rawPrep = e['prepDone'];
      if (rawPrep is List) {
        for (final item in rawPrep) {
          final text = item?.toString().trim() ?? '';
          if (text.isNotEmpty) prep.add(text);
        }
      }
      return <String, dynamic>{
        'id': id,
        'title': title.isEmpty ? 'Baby checkup' : title,
        'typeId': (e['typeId'] ?? 'well_baby').toString(),
        'note': (e['note'] ?? '').toString(),
        'hospital': (e['hospital'] ?? e['place'] ?? e['doctor'] ?? '')
            .toString(),
        'done': e['done'] == true,
        'kind': 'baby_checkup',
        'reminderEnabled': e['reminderEnabled'] == true,
        if (e['dateMs'] != null) 'dateMs': (e['dateMs'] as num?)?.toInt(),
        if (e['hour'] != null) 'hour': (e['hour'] as num?)?.toInt(),
        if (e['minute'] != null) 'minute': (e['minute'] as num?)?.toInt(),
        if (e['reminderHour'] != null)
          'reminderHour': (e['reminderHour'] as num?)?.toInt(),
        if (e['reminderMinute'] != null)
          'reminderMinute': (e['reminderMinute'] as num?)?.toInt(),
        if (e['guideId'] != null && e['guideId'].toString().trim().isNotEmpty)
          'guideId': e['guideId'].toString(),
        if (e['completedAtMs'] != null)
          'completedAtMs': (e['completedAtMs'] as num?)?.toInt(),
        'prepDone': prep,
      };
    }

    if (toolType == 'reminders') {
      return <String, dynamic>{
        'id': id,
        'title': title,
        'subtitle': (e['subtitle'] ?? '').toString(),
        'hour': (e['hour'] as num?)?.toInt() ?? 9,
        'minute': (e['minute'] as num?)?.toInt() ?? 0,
        'days': _parseReminderDays(e['days']),
        'enabled': e['enabled'] != false,
        if (e['createdAtMs'] != null)
          'createdAtMs': (e['createdAtMs'] as num?)?.toInt(),
      };
    }

    if (toolType == 'baby_daily') {
      return <String, dynamic>{
        'id': id,
        'title': title.isEmpty ? 'Baby care' : title,
        'note': (e['note'] ?? '').toString(),
        'done': e['done'] == true,
        if (e['dateMs'] != null) 'dateMs': (e['dateMs'] as num?)?.toInt(),
        'feedCount': ((e['feedCount'] as num?)?.toInt() ?? 0).clamp(0, 40),
        'diaperCount': ((e['diaperCount'] as num?)?.toInt() ?? 0).clamp(0, 40),
        'sleepHours': ((e['sleepHours'] as num?)?.toInt() ?? 0).clamp(0, 24),
        'tummyMin': ((e['tummyMin'] as num?)?.toInt() ?? 0).clamp(0, 120),
        if (e['tempC'] != null) 'tempC': (e['tempC'] as num?)?.toDouble(),
        if (e['updatedAtMs'] != null)
          'updatedAtMs': (e['updatedAtMs'] as num?)?.toInt(),
      };
    }

    if (toolType == 'baby_milestones') {
      final statusRaw = (e['status'] ?? e['subtitle'] ?? 'notAchieved')
          .toString()
          .trim();
      final status = switch (statusRaw) {
        'achieved' || 'done' || 'Achieved' => 'achieved',
        'inProgress' || 'in_progress' || 'In Progress' => 'inProgress',
        _ => 'notAchieved',
      };
      return <String, dynamic>{
        'id': id,
        'title': title.isEmpty ? 'Milestone' : title,
        'ageKey': (e['ageKey'] ?? e['note'] ?? '').toString(),
        'status': status,
        'subtitle': status,
        'done': status == 'achieved',
        if (e['achievedAtMs'] != null)
          'achievedAtMs': (e['achievedAtMs'] as num?)?.toInt(),
        if (e['updatedAtMs'] != null)
          'updatedAtMs': (e['updatedAtMs'] as num?)?.toInt(),
      };
    }

    if (toolType == 'pelvic_floor' || toolType == 'recovery_movement') {
      return <String, dynamic>{
        'id': id,
        'title': title.isEmpty
            ? (toolType == 'recovery_movement'
                  ? 'Recovery movement'
                  : 'Pelvic exercise')
            : title,
        'kind': (e['kind'] ?? 'exercise').toString(),
        'note': (e['note'] ?? '').toString(),
        'done': e['done'] == true,
        if (e['dateKey'] != null) 'dateKey': e['dateKey'].toString(),
        if (e['dateMs'] != null) 'dateMs': (e['dateMs'] as num?)?.toInt(),
        'reps': ((e['reps'] as num?)?.toInt() ?? 0).clamp(0, 100),
        'holdSec': ((e['holdSec'] as num?)?.toInt() ?? 0).clamp(0, 120),
        if (e['updatedAtMs'] != null)
          'updatedAtMs': (e['updatedAtMs'] as num?)?.toInt(),
      };
    }

    if (toolType == 'mother_recovery') {
      final kind = (e['kind'] ?? 'checkin').toString().trim();
      return <String, dynamic>{
        'id': id,
        'title': title.isEmpty
            ? (kind == 'milestone' ? 'Milestone' : 'Recovery check-in')
            : title,
        'kind': kind == 'milestone' ? 'milestone' : 'checkin',
        'subtitle': (e['subtitle'] ?? '').toString(),
        'note': (e['note'] ?? '').toString(),
        'done': e['done'] == true,
        'mood': ((e['mood'] as num?)?.toInt() ?? 2).clamp(0, 4),
        'energy': ((e['energy'] as num?)?.toInt() ?? 2).clamp(0, 4),
        'pain': (e['pain'] ?? 'Mild').toString(),
        'bleeding': (e['bleeding'] ?? 'Light').toString(),
        'healing': (e['healing'] ?? 'Healing well').toString(),
        'pelvic': (e['pelvic'] ?? 'Gentle practice').toString(),
        if (e['dateKey'] != null) 'dateKey': e['dateKey'].toString(),
        if (e['dateMs'] != null) 'dateMs': (e['dateMs'] as num?)?.toInt(),
        if (e['achievedAtMs'] != null)
          'achievedAtMs': (e['achievedAtMs'] as num?)?.toInt(),
        if (e['updatedAtMs'] != null)
          'updatedAtMs': (e['updatedAtMs'] as num?)?.toInt(),
      };
    }

    if (toolType == 'miscarriage_prevention') {
      final kind = (e['kind'] ?? 'habit').toString().trim();
      return <String, dynamic>{
        'id': id,
        'title': title.isEmpty ? 'Prevention habit' : title,
        'kind': kind == 'prep' ? 'prep' : 'habit',
        'note': (e['note'] ?? '').toString(),
        'category': (e['category'] ?? '').toString(),
        'done': e['done'] == true,
        if (e['dateKey'] != null) 'dateKey': e['dateKey'].toString(),
        if (e['dateMs'] != null) 'dateMs': (e['dateMs'] as num?)?.toInt(),
        if (e['updatedAtMs'] != null)
          'updatedAtMs': (e['updatedAtMs'] as num?)?.toInt(),
      };
    }

    if (toolType == 'symptom_checker') {
      final symptoms = <String>[];
      final rawSymptoms = e['symptoms'];
      if (rawSymptoms is List) {
        for (final s in rawSymptoms) {
          final t = s.toString().trim();
          if (t.isNotEmpty) symptoms.add(t);
        }
      } else {
        final note = (e['note'] ?? '').toString();
        if (note.isNotEmpty) {
          symptoms.addAll(
            note.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty),
          );
        }
      }
      return <String, dynamic>{
        'id': id,
        'title': title.isEmpty ? 'Symptom check' : title,
        'kind': 'assessment',
        'note': symptoms.join(','),
        'symptoms': symptoms,
        'severity': (e['severity'] ?? '').toString(),
        'duration': (e['duration'] ?? '').toString(),
        'bleedingAmount': (e['bleedingAmount'] ?? '').toString(),
        'level': (e['level'] ?? e['subtitle'] ?? 'monitor').toString(),
        'subtitle': (e['level'] ?? e['subtitle'] ?? 'monitor').toString(),
        'guidance': (e['guidance'] ?? '').toString(),
        'done': true,
        if (e['dateKey'] != null) 'dateKey': e['dateKey'].toString(),
        if (e['dateMs'] != null) 'dateMs': (e['dateMs'] as num?)?.toInt(),
        if (e['updatedAtMs'] != null)
          'updatedAtMs': (e['updatedAtMs'] as num?)?.toInt(),
      };
    }

    if (toolType == 'baby_skin_care' || toolType == 'baby_oral_care') {
      final products = <String>[];
      final rawProducts = e['products'];
      if (rawProducts is List) {
        for (final item in rawProducts) {
          final text = item?.toString().trim() ?? '';
          if (text.isNotEmpty) products.add(text);
        }
      }
      return <String, dynamic>{
        'id': id,
        'title': title,
        'note': (e['note'] ?? '').toString(),
        'done': e['done'] == true,
        'kind': toolType,
        'observation': (e['observation'] ?? '').toString(),
        'products': products,
        if (e['productName'] != null)
          'productName': e['productName'].toString(),
        if (e['dateKey'] != null) 'dateKey': e['dateKey'].toString(),
        if (e['dateMs'] != null) 'dateMs': (e['dateMs'] as num?)?.toInt(),
        if (e['hour'] != null) 'hour': (e['hour'] as num?)?.toInt(),
        if (e['minute'] != null) 'minute': (e['minute'] as num?)?.toInt(),
      };
    }

    if (toolType == 'baby_baths') {
      final skinCare = <String>[];
      final rawSkin = e['skinCare'];
      if (rawSkin is List) {
        for (final item in rawSkin) {
          final text = item?.toString().trim() ?? '';
          if (text.isNotEmpty) skinCare.add(text);
        }
      }
      return <String, dynamic>{
        'id': id,
        'title': title,
        'note': (e['note'] ?? '').toString(),
        'done': e['done'] == true,
        'kind': (e['kind'] ?? 'baby_bath').toString(),
        'bathType': (e['bathType'] ?? 'regular').toString(),
        'skinCare': skinCare,
        if (e['dateKey'] != null) 'dateKey': e['dateKey'].toString(),
        if (e['dateMs'] != null) 'dateMs': (e['dateMs'] as num?)?.toInt(),
        if (e['hour'] != null) 'hour': (e['hour'] as num?)?.toInt(),
        if (e['minute'] != null) 'minute': (e['minute'] as num?)?.toInt(),
      };
    }

    if (toolType == 'baby_illness_log') {
      return <String, dynamic>{
        'id': id,
        'title': title.isEmpty ? 'Symptom' : title,
        'note': (e['note'] ?? e['observation'] ?? '').toString(),
        'done': e['done'] != false,
        'kind': (e['kind'] ?? 'baby_illness').toString(),
        'symptom': (e['symptom'] ?? title).toString(),
        if (e['dateKey'] != null) 'dateKey': e['dateKey'].toString(),
        if (e['dateMs'] != null) 'dateMs': (e['dateMs'] as num?)?.toInt(),
        if (e['hour'] != null) 'hour': (e['hour'] as num?)?.toInt(),
        if (e['minute'] != null) 'minute': (e['minute'] as num?)?.toInt(),
        if (e['onsetDateMs'] != null)
          'onsetDateMs': (e['onsetDateMs'] as num?)?.toInt(),
        if (e['onsetHour'] != null)
          'onsetHour': (e['onsetHour'] as num?)?.toInt(),
        if (e['onsetMinute'] != null)
          'onsetMinute': (e['onsetMinute'] as num?)?.toInt(),
      };
    }

    return <String, dynamic>{
      'id': id,
      'title': title,
      'subtitle': (e['subtitle'] ?? '').toString(),
      'enabled': e['enabled'] == true,
    };
  }

  Future<void> saveProfileToolItems({
    required String journeyId,
    required String toolType,
    required List<Map<String, dynamic>> items,
  }) async {
    final cleaned = items
        .map((e) => _sanitizeProfileToolItem(e, toolType: toolType))
        .where((e) => (e['title'] as String).trim().isNotEmpty)
        .toList();

    await _writeLocalProfileTools(journeyId, toolType, cleaned);

    final uid = _uid;
    if (uid == null) return;

    await _profileToolsRef(uid, journeyId, toolType).set({
      'journeyId': journeyId,
      'toolType': toolType,
      'items': cleaned,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ── Mother Health Recovery settings + check-ins ─────────────────────────

  DocumentReference<Map<String, dynamic>> _recoverySettingsRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('motherRecovery').doc('settings');

  String _localRecoverySettingsKey(String journeyId) =>
      'mother_recovery_settings_${_cacheUid}_$journeyId';

  Future<Map<String, dynamic>> _readLocalRecoverySettings(
    String journeyId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localRecoverySettingsKey(journeyId));
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic>
          ? decoded
          : Map<String, dynamic>.from(decoded as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeLocalRecoverySettings(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localRecoverySettingsKey(journeyId),
      jsonEncode(data),
    );
  }

  Future<Map<String, dynamic>> getRecoverySettings({
    required String journeyId,
  }) async {
    final local = await _readLocalRecoverySettings(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _recoverySettingsRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = snap.data()!;
      await _writeLocalRecoverySettings(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveRecoverySettings({
    required String journeyId,
    required Map<String, dynamic> patch,
  }) async {
    final local = await _readLocalRecoverySettings(journeyId);
    final merged = {...local, ...patch};
    await _writeLocalRecoverySettings(journeyId, merged);

    final uid = _uid;
    if (uid == null) return;

    await _recoverySettingsRef(uid, journeyId).set({
      'journeyId': journeyId,
      ...patch,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Saves today's recovery check-in into profile tools (`mother_recovery`).
  Future<void> saveMotherRecoveryCheckin({
    required String journeyId,
    required Map<String, dynamic> entry,
  }) async {
    final todayKey = dailyTaskDateKey();
    final id = 'checkin_$todayKey';
    final items = await getProfileToolItems(
      journeyId: journeyId,
      toolType: 'mother_recovery',
    );
    final next = List<Map<String, dynamic>>.from(items);
    final idx = next.indexWhere((e) => e['id']?.toString() == id);
    final row = <String, dynamic>{
      'id': id,
      'kind': 'checkin',
      'title': (entry['title'] ?? 'Recovery check-in').toString(),
      'subtitle': (entry['subtitle'] ?? '').toString(),
      'note': (entry['note'] ?? '').toString(),
      'mood': ((entry['mood'] as num?)?.toInt() ?? 2).clamp(0, 4),
      'energy': ((entry['energy'] as num?)?.toInt() ?? 2).clamp(0, 4),
      'pain': (entry['pain'] ?? 'Mild').toString(),
      'dateKey': todayKey,
      'dateMs': DateTime.now().millisecondsSinceEpoch,
      'done': true,
      'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
    };
    if (idx >= 0) {
      next[idx] = {...next[idx], ...row};
    } else {
      next.add(row);
    }
    await saveProfileToolItems(
      journeyId: journeyId,
      toolType: 'mother_recovery',
      items: next,
    );
  }

  DocumentReference<Map<String, dynamic>> _noteRef(
    String uid,
    String journeyId,
    String noteId,
  ) => _journeyRef(uid, journeyId).collection('notes').doc(noteId);

  String _localNotesKey(String journeyId) =>
      'notes_list_${_cacheUid}_$journeyId';

  Map<String, dynamic> _normalizeNote(Map<String, dynamic> raw, {String? id}) {
    final noteId =
        (raw['id'] ?? id)?.toString() ??
        DateTime.now().millisecondsSinceEpoch.toString();
    final updatedAtMs =
        (raw['updatedAtMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final createdAtMs = (raw['createdAtMs'] as num?)?.toInt() ?? updatedAtMs;
    return <String, dynamic>{
      'id': noteId,
      'title': raw['title']?.toString() ?? '',
      'body': raw['body']?.toString() ?? '',
      'createdAtMs': createdAtMs,
      'updatedAtMs': updatedAtMs,
    };
  }

  Future<List<Map<String, dynamic>>> _readLocalNotes(String journeyId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localNotesKey(journeyId));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map) _normalizeNote(Map<String, dynamic>.from(item)),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> _writeLocalNotes(
    String journeyId,
    List<Map<String, dynamic>> notes,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localNotesKey(journeyId), jsonEncode(notes));
  }

  Future<List<Map<String, dynamic>>> getNotes({
    required String journeyId,
  }) async {
    final local = await _readLocalNotes(journeyId);
    final uid = _uid;
    if (uid == null) {
      return [...local]..sort(
        (a, b) => ((b['updatedAtMs'] as num?)?.toInt() ?? 0).compareTo(
          (a['updatedAtMs'] as num?)?.toInt() ?? 0,
        ),
      );
    }

    try {
      final snap = await _journeyRef(uid, journeyId).collection('notes').get();
      final remote =
          [for (final doc in snap.docs) _normalizeNote(doc.data(), id: doc.id)]
            ..sort(
              (a, b) => ((b['updatedAtMs'] as num?)?.toInt() ?? 0).compareTo(
                (a['updatedAtMs'] as num?)?.toInt() ?? 0,
              ),
            );
      await _writeLocalNotes(journeyId, remote);
      return remote;
    } catch (_) {
      return [...local]..sort(
        (a, b) => ((b['updatedAtMs'] as num?)?.toInt() ?? 0).compareTo(
          (a['updatedAtMs'] as num?)?.toInt() ?? 0,
        ),
      );
    }
  }

  Future<Map<String, dynamic>> saveNote({
    required String journeyId,
    required Map<String, dynamic> note,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    final now = DateTime.now().millisecondsSinceEpoch;
    final existingId = note['id']?.toString();
    final id = (existingId != null && existingId.isNotEmpty)
        ? existingId
        : '${now}_${uid.substring(0, uid.length.clamp(0, 6))}';

    final cleaned = _normalizeNote({
      ...note,
      'id': id,
      'createdAtMs': note['createdAtMs'] ?? now,
      'updatedAtMs': now,
    }, id: id);

    final title = cleaned['title']?.toString().trim() ?? '';
    final body = cleaned['body']?.toString().trim() ?? '';
    if (title.isEmpty && body.isEmpty) {
      throw StateError('Write a title or note first');
    }
    if (title.isEmpty) {
      cleaned['title'] = body.length > 28 ? '${body.substring(0, 28)}…' : body;
    }

    final all = await getNotes(journeyId: journeyId);
    final next = <Map<String, dynamic>>[
      cleaned,
      for (final n in all)
        if (n['id']?.toString() != id) n,
    ];
    await _writeLocalNotes(journeyId, next);

    await _noteRef(uid, journeyId, id).set({
      'journeyId': journeyId,
      ...cleaned,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return cleaned;
  }

  Future<void> deleteNote({
    required String journeyId,
    required String noteId,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    final all = await getNotes(journeyId: journeyId);
    await _writeLocalNotes(journeyId, [
      for (final n in all)
        if (n['id']?.toString() != noteId) n,
    ]);
    await _noteRef(uid, journeyId, noteId).delete();
  }

  DocumentReference<Map<String, dynamic>> _appSettingsRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('appSettings').doc('preferences');

  String _localAppSettingsKey(String journeyId) =>
      'app_settings_${_cacheUid}_$journeyId';

  Map<String, dynamic> _normalizeAppSettings(Map<String, dynamic> raw) {
    return <String, dynamic>{
      'pushNotifications': raw['pushNotifications'] != false,
      'emailUpdates': raw['emailUpdates'] == true,
      'habitReminders': raw['habitReminders'] != false,
      'feedingReminders': raw['feedingReminders'] != false,
      'recoveryReminders': raw['recoveryReminders'] != false,
      'appointmentAlerts': raw['appointmentAlerts'] != false,
      // Opt-in: community alerts stay off until the user enables them.
      'communityAlerts': raw['communityAlerts'] == true,
      'privateProfile': raw['privateProfile'] != false,
      'language': raw['language']?.toString() ?? 'en',
    };
  }

  Future<Map<String, dynamic>> getAppSettings({
    required String journeyId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final localRaw = prefs.getString(_localAppSettingsKey(journeyId));
    var local = _normalizeAppSettings(const {});
    if (localRaw != null && localRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(localRaw);
        if (decoded is Map) {
          local = _normalizeAppSettings(Map<String, dynamic>.from(decoded));
        }
      } catch (_) {}
    }

    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _appSettingsRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeAppSettings(snap.data()!);
      await prefs.setString(
        _localAppSettingsKey(journeyId),
        jsonEncode(remote),
      );
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveAppSettings({
    required String journeyId,
    required Map<String, dynamic> settings,
  }) async {
    final cleaned = _normalizeAppSettings(settings);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localAppSettingsKey(journeyId), jsonEncode(cleaned));

    // Mirror privacy / alert flags on the user doc for community writers.
    final uid = _uid;
    if (uid == null) return;

    await _appSettingsRef(uid, journeyId).set({
      'journeyId': journeyId,
      ...cleaned,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    try {
      await _userRef(uid).set({
        'privateProfile': cleaned['privateProfile'] == true,
        'communityAlerts': cleaned['communityAlerts'] == true,
        'pushNotifications': cleaned['pushNotifications'] == true,
        'emailUpdates': cleaned['emailUpdates'] == true,
        'language': cleaned['language']?.toString() ?? 'en',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  Future<Map<String, int>> getProfileToolCounts({
    required String journeyId,
  }) async {
    const types = ['reminders', 'notes', 'bookmarks', 'calendar'];
    final out = <String, int>{for (final t in types) t: 0};
    for (final type in types) {
      if (type == 'reminders') {
        final reminders = await getAllUserReminders(journeyId: journeyId);
        out[type] = reminders.where((e) => e['enabled'] == true).length;
        continue;
      }
      if (type == 'notes') {
        final notes = await getNotes(journeyId: journeyId);
        out[type] = notes.length;
        continue;
      }
      final items = await getProfileToolItems(
        journeyId: journeyId,
        toolType: type,
      );
      out[type] = items.length;
    }
    return out;
  }

  String _formatReminderClock(int hour, int minute) {
    final h = hour % 12 == 0 ? 12 : hour % 12;
    final m = minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }

  List<int> _parseReminderDays(dynamic raw) {
    if (raw is List && raw.isNotEmpty) {
      final days = <int>[];
      for (final d in raw) {
        if (d == null) continue;
        final v = d is num ? d.toInt() : int.tryParse(d.toString());
        if (v != null && v >= 1 && v <= 7) days.add(v);
      }
      final unique = days.toSet().toList()..sort();
      if (unique.isNotEmpty) return unique;
    }
    return const [1, 2, 3, 4, 5, 6, 7];
  }

  String formatReminderDaysLabel(List<int> days) {
    if (days.length >= 7) return 'Every day';
    const labels = {
      1: 'Mon',
      2: 'Tue',
      3: 'Wed',
      4: 'Thu',
      5: 'Fri',
      6: 'Sat',
      7: 'Sun',
    };
    if (days.length == 5 &&
        !days.contains(6) &&
        !days.contains(7) &&
        days.contains(1) &&
        days.contains(5)) {
      return 'Weekdays';
    }
    if (days.length == 2 && days.contains(6) && days.contains(7)) {
      return 'Weekends';
    }
    return [for (final d in days) labels[d] ?? '$d'].join(' · ');
  }

  CollectionReference<Map<String, dynamic>> _notificationsCol(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('notifications');

  Map<String, dynamic> _normalizeJourneyNotification(
    Map<String, dynamic> raw, {
    required String id,
  }) {
    int createdAtMs = (raw['createdAtMs'] as num?)?.toInt() ?? 0;
    final createdRaw = raw['createdAt'];
    if (createdAtMs <= 0 && createdRaw is Timestamp) {
      createdAtMs = createdRaw.millisecondsSinceEpoch;
    }
    return <String, dynamic>{
      'id': id,
      'title': raw['title']?.toString() ?? 'Notification',
      'body': raw['body']?.toString() ?? '',
      'type': raw['type']?.toString() ?? 'system',
      'sourceId': raw['sourceId']?.toString() ?? '',
      'screen': raw['screen']?.toString() ?? '',
      'peerName': raw['peerName']?.toString() ?? '',
      'deepLink': raw['deepLink']?.toString() ?? '',
      'actionStatus': raw['actionStatus']?.toString() ?? '',
      'isRead': raw['isRead'] == true,
      'dismissed': raw['dismissed'] == true,
      'enabled': raw['enabled'] != false,
      'createdAtMs': createdAtMs,
    };
  }

  Stream<List<Map<String, dynamic>>> watchJourneyNotifications({
    required String journeyId,
    int limit = 60,
  }) {
    final uid = _uid;
    if (uid == null) return Stream.value(const []);
    return _notificationsCol(uid, journeyId)
        .orderBy('createdAtMs', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) {
          return [
            for (final doc in snap.docs)
              if (doc.data()['dismissed'] != true)
                _normalizeJourneyNotification(doc.data(), id: doc.id),
          ];
        });
  }

  Stream<int> watchUnreadNotificationCount({required String journeyId}) {
    final uid = _uid;
    if (uid == null) return Stream.value(0);
    return _notificationsCol(uid, journeyId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.where((d) => d.data()['dismissed'] != true).length,
        );
  }

  Future<int> getUnreadNotificationCount({required String journeyId}) async {
    final uid = _uid;
    if (uid == null) return 0;
    try {
      final snap = await _notificationsCol(
        uid,
        journeyId,
      ).where('isRead', isEqualTo: false).get();
      return snap.docs.where((d) => d.data()['dismissed'] != true).length;
    } catch (_) {
      return 0;
    }
  }

  Future<void> markNotificationRead({
    required String journeyId,
    required String notificationId,
  }) async {
    final uid = _uid;
    if (uid == null || notificationId.isEmpty) return;
    await _notificationsCol(uid, journeyId).doc(notificationId).set({
      'isRead': true,
      'readAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> markAllNotificationsRead({required String journeyId}) async {
    final uid = _uid;
    if (uid == null) return;
    final snap = await _notificationsCol(
      uid,
      journeyId,
    ).where('isRead', isEqualTo: false).get();
    if (snap.docs.isEmpty) return;
    final batch = _db.batch();
    for (final doc in snap.docs) {
      if (doc.data()['dismissed'] == true) continue;
      batch.set(doc.reference, {
        'isRead': true,
        'readAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    await batch.commit();
  }

  /// Soft-deletes an inbox notification so sync will not revive it.
  Future<void> deleteJourneyNotification({
    required String journeyId,
    required String notificationId,
  }) async {
    final uid = _uid;
    if (uid == null || notificationId.isEmpty) return;
    await _notificationsCol(uid, journeyId).doc(notificationId).set({
      'dismissed': true,
      'isRead': true,
      'enabled': false,
      'dismissedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> setJourneyNotificationEnabled({
    required String journeyId,
    required String notificationId,
    required bool enabled,
  }) async {
    final uid = _uid;
    if (uid == null || notificationId.isEmpty) return;
    await _notificationsCol(uid, journeyId).doc(notificationId).set({
      'enabled': enabled,
      if (!enabled) 'isRead': true,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> _upsertJourneyNotification({
    required String uid,
    required String journeyId,
    required String id,
    required String title,
    required String body,
    required String type,
    String sourceId = '',
    String deepLink = '',
    int? createdAtMs,
  }) async {
    final ref = _notificationsCol(uid, journeyId).doc(id);
    final existing = await ref.get();
    final nowMs = createdAtMs ?? DateTime.now().millisecondsSinceEpoch;
    if (existing.exists) {
      final data = existing.data();
      // Keep user deletions / mutes — do not revive dismissed rows.
      if (data?['dismissed'] == true) return;
      await ref.set({
        'title': title,
        'body': body,
        'type': type,
        'sourceId': sourceId,
        'deepLink': deepLink,
        'journeyId': journeyId,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return;
    }
    await ref.set({
      'title': title,
      'body': body,
      'type': type,
      'sourceId': sourceId,
      'deepLink': deepLink,
      'journeyId': journeyId,
      'isRead': false,
      'dismissed': false,
      'enabled': true,
      'createdAtMs': nowMs,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static const communityAlertTypes = {
    'help_message',
    'help_offer',
    'community_reply',
    'group_message',
    'support_message',
  };

  bool isCommunityAlert(Map<String, dynamic> item) {
    return communityAlertTypes.contains(item['type']?.toString()) &&
        item['isRead'] != true &&
        item['dismissed'] != true;
  }

  String _alertPreview(String text) {
    final cleaned = text.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (cleaned.length <= 90) return cleaned;
    return '${cleaned.substring(0, 87)}...';
  }

  Future<void> _writeCommunityAlert({
    required String recipientId,
    required String journeyId,
    required String notificationId,
    required String title,
    required String body,
    required String type,
    required String sourceId,
    required String screen,
    String messageId = '',
    String peerName = '',
  }) async {
    final uid = _uid;
    if (uid == null || recipientId.isEmpty || recipientId == uid) return;
    if (notificationId.isEmpty || journeyId.isEmpty) return;

    // Honor recipient App Settings when available (default: allow).
    try {
      final profile = await _userRef(recipientId).get();
      final data = profile.data();
      if (data != null) {
        if (data['communityAlerts'] == false) return;
        if (data['pushNotifications'] == false) return;
      }
    } catch (_) {}

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    try {
      await _notificationsCol(recipientId, journeyId).doc(notificationId).set({
        'title': title,
        'body': body,
        'type': type,
        'sourceId': sourceId,
        'screen': screen,
        'messageId': messageId,
        'peerName': peerName,
        'deepLink': screen,
        'journeyId': journeyId,
        'isRead': false,
        'dismissed': false,
        'enabled': true,
        'createdAtMs': nowMs,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  /// Clears community alerts for one screen. A source id limits that to one
  /// chat, post, or group, so the bottom-bar dot stays until each is opened.
  Future<void> markCommunityAlertsSeen({
    required String journeyId,
    required String screen,
    String sourceId = '',
  }) async {
    final uid = _uid;
    if (uid == null || journeyId.isEmpty || screen.isEmpty) return;
    try {
      final snap = await _notificationsCol(
        uid,
        journeyId,
      ).where('isRead', isEqualTo: false).limit(80).get();
      final batch = _db.batch();
      var count = 0;
      for (final doc in snap.docs) {
        final data = doc.data();
        if (data['dismissed'] == true) continue;
        final type = data['type']?.toString() ?? '';
        if (!communityAlertTypes.contains(type)) continue;
        if (sourceId.isNotEmpty && data['sourceId']?.toString() != sourceId) {
          continue;
        }
        final itemScreen = data['screen']?.toString() ?? '';
        final chat =
            screen == 'chat' &&
            (itemScreen == 'chat' || type == 'support_message');
        if (itemScreen != screen && !chat) continue;
        batch.set(doc.reference, {
          'isRead': true,
          'readAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        count++;
      }
      if (count > 0) await batch.commit();
    } catch (_) {}
  }

  /// Seeds / refreshes inbox *events* (not schedule settings).
  /// Reminders screen = schedules; this inbox = due/upcoming alerts.
  Future<void> syncJourneyNotificationsInbox({
    required String journeyId,
  }) async {
    final uid = _uid;
    if (uid == null) return;

    final now = DateTime.now();
    final dateKey = dailyTaskDateKey(now);
    final weeks = UserPreferences.instance.weeksPregnant;
    final col = _notificationsCol(uid, journeyId);

    // Clean legacy schedule-style rows that duplicated the Reminders list.
    try {
      final legacy = await col.get();
      final batch = _db.batch();
      var ops = 0;
      for (final doc in legacy.docs) {
        final id = doc.id;
        final type = doc.data()['type']?.toString() ?? '';
        final isLegacyReminder =
            id.startsWith('reminder_') && type == 'reminder';
        final isOldDue =
            id.startsWith('due_') &&
            !id.startsWith('due_${dateKey}_') &&
            type == 'reminder';
        if (isLegacyReminder || isOldDue) {
          batch.delete(doc.reference);
          ops++;
        }
      }
      if (ops > 0) await batch.commit();
    } catch (_) {}

    try {
      final reminders = await getAllUserReminders(journeyId: journeyId);
      final enabled = reminders.where((e) => e['enabled'] == true).toList();
      final disabled = reminders.where((e) => e['enabled'] != true).toList();

      for (final r in disabled) {
        final id = r['id']?.toString() ?? '';
        final source = r['source']?.toString() ?? 'reminder';
        if (id.isEmpty) continue;
        try {
          await col.doc('due_${dateKey}_${source}_$id').delete();
        } catch (_) {}
      }

      for (final r in enabled.take(12)) {
        final id = r['id']?.toString() ?? '';
        final source = r['source']?.toString() ?? 'reminder';
        if (id.isEmpty) continue;
        final hour = (r['hour'] as num?)?.toInt() ?? 9;
        final minute = (r['minute'] as num?)?.toInt() ?? 0;
        final dueAt = DateTime(now.year, now.month, now.day, hour, minute);
        final clock = _formatReminderClock(hour, minute);
        final titleText = (r['title']?.toString() ?? 'Reminder').trim();
        final subtitleText = (r['subtitle']?.toString() ?? '').trim();
        final isPast = !dueAt.isAfter(now);
        await _upsertJourneyNotification(
          uid: uid,
          journeyId: journeyId,
          id: 'due_${dateKey}_${source}_$id',
          title: isPast ? titleText : 'Upcoming: $titleText',
          body: isPast
              ? (subtitleText.isNotEmpty
                    ? '$subtitleText · Due at $clock'
                    : 'Was due at $clock · Tap to manage')
              : (subtitleText.isNotEmpty
                    ? '$subtitleText · Today at $clock'
                    : 'Today at $clock'),
          type: 'reminder',
          sourceId: id,
          deepLink: source,
          createdAtMs: now.millisecondsSinceEpoch,
        );
      }
    } catch (_) {}

    try {
      final checkups = await getProfileToolItems(
        journeyId: journeyId,
        toolType: 'checkups',
      );
      final upcoming = checkups.where((c) => c['done'] != true).toList()
        ..sort((a, b) {
          final aMs = (a['dateMs'] as num?)?.toInt() ?? 1 << 62;
          final bMs = (b['dateMs'] as num?)?.toInt() ?? 1 << 62;
          return aMs.compareTo(bMs);
        });
      for (final c in upcoming.take(3)) {
        final id = c['id']?.toString().isNotEmpty == true
            ? c['id'].toString()
            : (c['title']?.toString() ?? 'checkup');
        final dateMs = (c['dateMs'] as num?)?.toInt();
        var body = c['note']?.toString() ?? 'Upcoming checkup';
        if (dateMs != null) {
          final d = DateTime.fromMillisecondsSinceEpoch(dateMs);
          body =
              '${d.day}/${d.month}/${d.year} · ${c['note']?.toString() ?? 'Appointment'}';
          final days = DateTime(
            d.year,
            d.month,
            d.day,
          ).difference(DateTime(now.year, now.month, now.day)).inDays;
          if (days < 0) {
            body = 'Past due · $body';
          } else if (days == 0) {
            body = 'Today · $body';
          } else if (days == 1) {
            body = 'Tomorrow · $body';
          } else {
            body = 'In $days days · $body';
          }
        }
        await _upsertJourneyNotification(
          uid: uid,
          journeyId: journeyId,
          id: 'checkup_$id',
          title: c['title']?.toString() ?? 'Checkup',
          body: body,
          type: 'checkup',
          sourceId: id,
          deepLink: 'checkups',
          createdAtMs: now.millisecondsSinceEpoch,
        );
      }
    } catch (_) {}

    if (journeyId == 'new_mother') {
      var daysPp = 0;
      try {
        final journey = await getJourney(journeyId);
        final days = journey?['daysPostpartum'];
        if (days is num && days >= 0) {
          daysPp = days.round();
        } else {
          final dates = journey?['dates'];
          if (dates is Map) {
            final raw = dates['deliveryDate'];
            DateTime? d;
            if (raw is Timestamp) {
              d = raw.toDate();
            } else if (raw is DateTime) {
              d = raw;
            } else if (raw is String) {
              d = DateTime.tryParse(raw);
            }
            if (d != null) {
              final a = DateTime(now.year, now.month, now.day);
              final b = DateTime(d.year, d.month, d.day);
              daysPp = a.difference(b).inDays.clamp(0, 9999);
            }
          }
        }
      } catch (_) {}
      final week = ((daysPp - 1).clamp(0, 9999) ~/ 7) + 1;
      final tipBody = daysPp <= 14
          ? 'Rest when baby sleeps and sip water with every feed.'
          : daysPp <= 42
          ? 'Short walks and protein-rich meals support healing.'
          : 'Keep gentle pelvic work and check in on your mood.';
      await _upsertJourneyNotification(
        uid: uid,
        journeyId: journeyId,
        id: 'tip_pp_week_$week',
        title: 'Recovery tip · Week $week',
        body: tipBody,
        type: 'tip',
        sourceId: 'pp_week_$week',
        deepLink: 'plan',
        createdAtMs: now.millisecondsSinceEpoch,
      );
    } else if (journeyId == 'miscarriage_support') {
      var daysLoss = 0;
      try {
        final journey = await getJourney(journeyId);
        final days = journey?['daysSinceLoss'];
        if (days is num && days >= 0) {
          daysLoss = days.round();
        } else {
          final dates = journey?['dates'];
          if (dates is Map) {
            final raw = dates['miscarriageDate'] ?? dates['lossDate'];
            DateTime? d;
            if (raw is Timestamp) {
              d = raw.toDate();
            } else if (raw is DateTime) {
              d = raw;
            } else if (raw is String) {
              d = DateTime.tryParse(raw);
            }
            if (d != null) {
              final a = DateTime(now.year, now.month, now.day);
              final b = DateTime(d.year, d.month, d.day);
              daysLoss = a.difference(b).inDays.clamp(0, 9999);
            }
          }
          final personalize = journey?['personalize'];
          if (daysLoss == 0 && personalize is Map) {
            final pd = personalize['daysSinceLoss'];
            if (pd is num && pd >= 0) daysLoss = pd.round();
          }
        }
      } catch (_) {}
      final week = ((daysLoss - 1).clamp(0, 9999) ~/ 7) + 1;
      final tipBody = daysLoss <= 7
          ? 'Rest is healing. Soft foods, water, and short rests are enough today.'
          : daysLoss <= 21
          ? 'Gentle walks and warm meals can help energy return slowly.'
          : daysLoss <= 42
          ? 'Keep follow-up checkups and notice how your body feels day by day.'
          : 'When you feel ready, talk with your clinician about next steps.';
      await _upsertJourneyNotification(
        uid: uid,
        journeyId: journeyId,
        id: 'tip_ms_week_$week',
        title: 'Healing tip · Week $week',
        body: tipBody,
        type: 'tip',
        sourceId: 'ms_week_$week',
        deepLink: 'plan',
        createdAtMs: now.millisecondsSinceEpoch,
      );
    } else {
      await _upsertJourneyNotification(
        uid: uid,
        journeyId: journeyId,
        id: 'tip_week_$weeks',
        title: 'Week $weeks tip unlocked',
        body: 'See what changes this week for you and baby.',
        type: 'tip',
        sourceId: 'week_$weeks',
        deepLink: 'insights',
        createdAtMs: now.millisecondsSinceEpoch,
      );
    }
  }

  /// All reminders the user configured across tools (vitamins, meals, etc.).
  Future<List<Map<String, dynamic>>> getAllUserReminders({
    required String journeyId,
  }) async {
    final items = <Map<String, dynamic>>[];

    void addMapped({
      required String source,
      required String sourceLabel,
      required List<Map<String, dynamic>> raw,
      required String Function(Map<String, dynamic>) titleOf,
    }) {
      for (final r in raw) {
        final id = r['id']?.toString() ?? '';
        if (id.isEmpty) continue;
        final hour = (r['hour'] as num?)?.toInt() ?? 9;
        final minute = (r['minute'] as num?)?.toInt() ?? 0;
        items.add({
          'id': id,
          'source': source,
          'sourceLabel': sourceLabel,
          'title': titleOf(r),
          'subtitle': '$sourceLabel · ${_formatReminderClock(hour, minute)}',
          'hour': hour,
          'minute': minute,
          'enabled': r['enabled'] != false,
          'days': _parseReminderDays(r['days']),
          'createdAtMs': (r['createdAtMs'] as num?)?.toInt() ?? 0,
          'raw': r,
        });
      }
    }

    // Fetch every source in parallel so the Reminders screen opens quickly.
    final results = await Future.wait<Object?>([
      getVitaminReminders(
        journeyId: journeyId,
      ).catchError((_) => <Map<String, dynamic>>[]),
      getMedicineReminders(
        journeyId: journeyId,
      ).catchError((_) => <Map<String, dynamic>>[]),
      getNutritionReminders(
        journeyId: journeyId,
      ).catchError((_) => <Map<String, dynamic>>[]),
      getWorkoutReminders(
        journeyId: journeyId,
      ).catchError((_) => <Map<String, dynamic>>[]),
      getPlanReminders(
        journeyId: journeyId,
      ).catchError((_) => <Map<String, dynamic>>[]),
      getAffirmationSettings(
        journeyId: journeyId,
      ).catchError((_) => <String, dynamic>{}),
      getProfileToolItems(
        journeyId: journeyId,
        toolType: 'checkups',
      ).catchError((_) => <Map<String, dynamic>>[]),
      getWaterSettings(
        journeyId: journeyId,
      ).catchError((_) => <String, dynamic>{}),
      getProfileToolItems(
        journeyId: journeyId,
        toolType: 'reminders',
      ).catchError((_) => <Map<String, dynamic>>[]),
    ]);

    addMapped(
      source: 'vitamins',
      sourceLabel: 'Vitamins',
      raw: (results[0] as List).cast<Map<String, dynamic>>(),
      titleOf: (r) => r['title']?.toString() ?? 'Vitamin reminder',
    );
    addMapped(
      source: 'medicine',
      sourceLabel: 'Medicine',
      raw: (results[1] as List).cast<Map<String, dynamic>>(),
      titleOf: (r) => r['name']?.toString() ?? 'Medicine reminder',
    );
    addMapped(
      source: 'nutrition',
      sourceLabel: 'Meals',
      raw: (results[2] as List).cast<Map<String, dynamic>>(),
      titleOf: (r) => r['title']?.toString() ?? 'Meal reminder',
    );
    addMapped(
      source: 'workout',
      sourceLabel: 'Workout',
      raw: (results[3] as List).cast<Map<String, dynamic>>(),
      titleOf: (r) => r['title']?.toString() ?? 'Workout reminder',
    );
    addMapped(
      source: 'plan',
      sourceLabel: 'Daily plan',
      raw: (results[4] as List).cast<Map<String, dynamic>>(),
      titleOf: (r) => r['title']?.toString() ?? 'Plan reminder',
    );

    final affirm = Map<String, dynamic>.from(results[5] as Map? ?? const {});
    if (affirm.isNotEmpty) {
      final hour = (affirm['reminderHour'] as num?)?.toInt() ?? 9;
      final minute = (affirm['reminderMinute'] as num?)?.toInt() ?? 0;
      items.add({
        'id': 'affirmation_daily',
        'source': 'affirmation',
        'sourceLabel': 'Affirmations',
        'title': 'Daily affirmation',
        'subtitle': 'Affirmations · ${_formatReminderClock(hour, minute)}',
        'hour': hour,
        'minute': minute,
        'enabled': affirm['reminderOn'] == true,
        'days': _parseReminderDays(affirm['reminderDays']),
        'createdAtMs':
            (affirm['updatedAtMs'] as num?)?.toInt() ??
            (affirm['createdAtMs'] as num?)?.toInt() ??
            0,
        'raw': affirm,
      });
    }

    final checkups = (results[6] as List).cast<Map<String, dynamic>>();
    for (final c in checkups) {
      if (c['done'] == true) continue;
      if (c['reminderEnabled'] != true) continue;
      final id = c['id']?.toString() ?? '';
      if (id.isEmpty) continue;
      final dateMs = (c['dateMs'] as num?)?.toInt() ?? 0;
      if (dateMs <= 0) continue;
      final hour =
          (c['reminderHour'] as num?)?.toInt() ??
          (c['hour'] as num?)?.toInt() ??
          9;
      final minute =
          (c['reminderMinute'] as num?)?.toInt() ??
          (c['minute'] as num?)?.toInt() ??
          0;
      final when = DateTime.fromMillisecondsSinceEpoch(dateMs);
      final dateLabel =
          '${when.day}/${when.month}/${when.year} · ${_formatReminderClock(hour, minute)}';
      items.add({
        'id': id,
        'source': 'checkups',
        'sourceLabel': 'Checkups',
        'title': c['title']?.toString() ?? 'Checkup reminder',
        'subtitle': 'Postpartum checkup · $dateLabel',
        'hour': hour,
        'minute': minute,
        'dateMs': dateMs,
        'oneShot': true,
        'enabled': true,
        'days': const <int>[],
        'createdAtMs': dateMs,
        'raw': c,
      });
    }

    try {
      final babyCheckups = await getProfileToolItems(
        journeyId: journeyId,
        toolType: 'baby_checkups',
      );
      for (final c in babyCheckups) {
        if (c['done'] == true) continue;
        if (c['reminderEnabled'] != true) continue;
        final id = c['id']?.toString() ?? '';
        if (id.isEmpty) continue;
        final dateMs = (c['dateMs'] as num?)?.toInt() ?? 0;
        if (dateMs <= 0) continue;
        final hour =
            (c['reminderHour'] as num?)?.toInt() ??
            (c['hour'] as num?)?.toInt() ??
            10;
        final minute =
            (c['reminderMinute'] as num?)?.toInt() ??
            (c['minute'] as num?)?.toInt() ??
            0;
        final when = DateTime.fromMillisecondsSinceEpoch(dateMs);
        final dateLabel =
            '${when.day}/${when.month}/${when.year} · ${_formatReminderClock(hour, minute)}';
        items.add({
          'id': id,
          'source': 'baby_checkups',
          'sourceLabel': 'Baby checkup',
          'title': c['title']?.toString() ?? 'Baby checkup',
          'subtitle': 'Baby checkup · $dateLabel',
          'hour': hour,
          'minute': minute,
          'dateMs': dateMs,
          'oneShot': true,
          'enabled': true,
          'days': const <int>[],
          'createdAtMs': dateMs,
          'raw': c,
        });
      }
    } catch (_) {}

    if (journeyId == 'new_mother') {
      try {
        final schedule = await getBabyVaccineSchedule(journeyId: journeyId);
        for (final item in ((schedule['items'] as List?) ?? const [])) {
          if (item is! Map) continue;
          final vaccine = Map<String, dynamic>.from(item);
          if (vaccine['status']?.toString() == 'completed') continue;
          if (vaccine['reminderEnabled'] != true) continue;
          final id = vaccine['id']?.toString() ?? '';
          final dateMs = (vaccine['dateMs'] as num?)?.toInt() ?? 0;
          if (id.isEmpty || dateMs <= 0) continue;
          final hour = (vaccine['hour'] as num?)?.toInt() ?? 9;
          final minute = (vaccine['minute'] as num?)?.toInt() ?? 0;
          items.add({
            'id': id,
            'source': 'vaccines',
            'sourceLabel': 'Vaccine',
            'title': vaccine['name']?.toString() ?? 'Vaccine reminder',
            'subtitle': 'Vaccine reminder',
            'hour': hour,
            'minute': minute,
            'dateMs': dateMs,
            'oneShot': true,
            'remindBeforeDays':
                (vaccine['remindBeforeDays'] as num?)?.toInt() ?? 1,
            'enabled': true,
            'days': const <int>[],
            'createdAtMs': dateMs,
            'raw': vaccine,
          });
        }
      } catch (_) {}
    }

    if (journeyId == 'pregnant') {
      try {
        final kick = await getKickCounterSettings(journeyId: journeyId);
        if (kick['reminderEnabled'] == true) {
          final hour = (kick['reminderHour'] as num?)?.toInt() ?? 21;
          final minute = (kick['reminderMinute'] as num?)?.toInt() ?? 0;
          items.add({
            'id': 'kick_counter_daily',
            'source': 'kicks',
            'sourceLabel': 'Kick counter',
            'title': 'Time to count kicks',
            'subtitle': 'Kick counter reminder',
            'hour': hour,
            'minute': minute,
            'enabled': true,
            'days': const [1, 2, 3, 4, 5, 6, 7],
            'createdAtMs': 1,
            'raw': kick,
          });
        }
      } catch (_) {}
    }

    final waterRaw = results[7];
    if (waterRaw is Map) {
      final water = Map<String, dynamic>.from(waterRaw);
      final startHour = (water['startHour'] as num?)?.toInt() ?? 8;
      final startMinute = (water['startMinute'] as num?)?.toInt() ?? 0;
      final endHour = (water['endHour'] as num?)?.toInt() ?? 22;
      final endMinute = (water['endMinute'] as num?)?.toInt() ?? 0;
      final frequency = water['frequency']?.toString() ?? '1 Hour';
      final startLabel = _formatReminderClock(startHour, startMinute);
      final endLabel = _formatReminderClock(endHour, endMinute);
      items.add({
        'id': 'water_hydration',
        'source': 'water',
        'sourceLabel': 'Water',
        'title': 'Hydration reminders',
        'subtitle': 'Every $frequency · $startLabel–$endLabel',
        'hour': startHour,
        'minute': startMinute,
        'enabled': water['remindersEnabled'] != false,
        'days': _parseReminderDays(water['days']),
        'createdAtMs': (water['updatedAtMs'] as num?)?.toInt() ?? 1,
        'raw': water,
        'frequency': frequency,
        'endHour': endHour,
        'endMinute': endMinute,
      });
    }

    final custom = (results[8] as List).cast<Map<String, dynamic>>();
    for (final r in custom) {
      final id = r['id']?.toString() ?? '';
      if (id.isEmpty) continue;
      var createdAtMs = (r['createdAtMs'] as num?)?.toInt() ?? 0;
      if (createdAtMs <= 0 && id.startsWith('custom_')) {
        createdAtMs = int.tryParse(id.substring(7)) ?? 0;
      }
      items.add({
        'id': id,
        'source': 'custom',
        'sourceLabel': 'Reminder',
        'title': r['title']?.toString() ?? 'Reminder',
        'subtitle': (r['subtitle']?.toString() ?? '').trim(),
        'hour': (r['hour'] as num?)?.toInt() ?? 9,
        'minute': (r['minute'] as num?)?.toInt() ?? 0,
        'enabled': r['enabled'] != false,
        'days': _parseReminderDays(r['days']),
        'createdAtMs': createdAtMs,
        'raw': r,
      });
    }

    if (journeyId == 'pregnant') {
      try {
        final bag = await getHospitalBagChecklist(journeyId: journeyId);
        final reminder = bag['reminder'];
        if (reminder is Map && reminder['enabled'] == true) {
          final hour = (reminder['hour'] as num?)?.toInt() ?? 10;
          final minute = (reminder['minute'] as num?)?.toInt() ?? 0;
          final dateMs = (reminder['dateMs'] as num?)?.toInt() ?? 0;
          final type = reminder['type']?.toString() ?? 'weekly';
          final day = dateMs > 0
              ? DateTime.fromMillisecondsSinceEpoch(dateMs)
              : DateTime.now();
          items.add({
            'id': 'hospital_bag_reminder',
            'source': 'hospital_bag',
            'sourceLabel': 'Hospital bag',
            'title': 'Hospital bag reminder',
            'subtitle': 'Hospital bag · ${_formatReminderClock(hour, minute)}',
            'hour': hour,
            'minute': minute,
            'enabled': true,
            'days': type == 'weekly' || type == 'custom'
                ? [day.weekday]
                : const [1, 2, 3, 4, 5, 6, 7],
            'createdAtMs': dateMs,
            'dateMs': dateMs,
            'oneShot': type == 'once',
            'raw': reminder,
          });
        }
      } catch (_) {}
    }

    items.sort((a, b) {
      final ac = (a['createdAtMs'] as num?)?.toInt() ?? 0;
      final bc = (b['createdAtMs'] as num?)?.toInt() ?? 0;
      if (ac != bc) return bc.compareTo(ac); // newest first
      final ah = (a['hour'] as num?)?.toInt() ?? 0;
      final bh = (b['hour'] as num?)?.toInt() ?? 0;
      if (ah != bh) return ah.compareTo(bh);
      final am = (a['minute'] as num?)?.toInt() ?? 0;
      final bm = (b['minute'] as num?)?.toInt() ?? 0;
      return am.compareTo(bm);
    });
    return items;
  }

  Future<void> setUserReminderEnabled({
    required String journeyId,
    required String source,
    required String reminderId,
    required bool enabled,
  }) async {
    switch (source) {
      case 'vitamins':
        final list = await getVitaminReminders(journeyId: journeyId);
        final next = [
          for (final r in list)
            if (r['id']?.toString() == reminderId)
              {...r, 'enabled': enabled}
            else
              r,
        ];
        await saveVitaminReminders(journeyId: journeyId, reminders: next);
      case 'medicine':
        final list = await getMedicineReminders(journeyId: journeyId);
        final next = [
          for (final r in list)
            if (r['id']?.toString() == reminderId)
              {...r, 'enabled': enabled}
            else
              r,
        ];
        await saveMedicineReminders(journeyId: journeyId, reminders: next);
      case 'nutrition':
        final list = await getNutritionReminders(journeyId: journeyId);
        final next = [
          for (final r in list)
            if (r['id']?.toString() == reminderId)
              {...r, 'enabled': enabled}
            else
              r,
        ];
        await saveNutritionReminders(journeyId: journeyId, reminders: next);
      case 'workout':
        final list = await getWorkoutReminders(journeyId: journeyId);
        final next = [
          for (final r in list)
            if (r['id']?.toString() == reminderId)
              {...r, 'enabled': enabled}
            else
              r,
        ];
        await saveWorkoutReminders(journeyId: journeyId, reminders: next);
      case 'plan':
        final list = await getPlanReminders(journeyId: journeyId);
        final next = [
          for (final r in list)
            if (r['id']?.toString() == reminderId)
              {...r, 'enabled': enabled}
            else
              r,
        ];
        await savePlanReminders(journeyId: journeyId, reminders: next);
      case 'checkups':
        final list = await getProfileToolItems(
          journeyId: journeyId,
          toolType: 'checkups',
        );
        final next = [
          for (final r in list)
            if (r['id']?.toString() == reminderId)
              {...r, 'reminderEnabled': enabled}
            else
              r,
        ];
        await saveProfileToolItems(
          journeyId: journeyId,
          toolType: 'checkups',
          items: next,
        );
      case 'baby_checkups':
        final list = await getProfileToolItems(
          journeyId: journeyId,
          toolType: 'baby_checkups',
        );
        final next = [
          for (final r in list)
            if (r['id']?.toString() == reminderId)
              {...r, 'reminderEnabled': enabled}
            else
              r,
        ];
        await saveProfileToolItems(
          journeyId: journeyId,
          toolType: 'baby_checkups',
          items: next,
        );
      case 'water':
        final settings = await getWaterSettings(journeyId: journeyId);
        await saveWaterSettings(
          journeyId: journeyId,
          settings: {
            ...settings,
            'remindersEnabled': enabled,
            'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
          },
        );
      case 'affirmation':
        await saveAffirmationSettings(
          journeyId: journeyId,
          patch: {'reminderOn': enabled},
        );
      case 'custom':
        final list = await getProfileToolItems(
          journeyId: journeyId,
          toolType: 'reminders',
        );
        final next = [
          for (final r in list)
            if (r['id']?.toString() == reminderId)
              {...r, 'enabled': enabled}
            else
              r,
        ];
        await saveProfileToolItems(
          journeyId: journeyId,
          toolType: 'reminders',
          items: next,
        );
      default:
        throw StateError('Unknown reminder source');
    }
    try {
      await syncJourneyNotificationsInbox(journeyId: journeyId);
    } catch (_) {}
  }

  Future<void> updateUserReminderSchedule({
    required String journeyId,
    required String source,
    required String reminderId,
    required int hour,
    required int minute,
    required List<int> days,
    String? title,
  }) async {
    final cleanedDays = _parseReminderDays(days);
    final h = hour.clamp(0, 23);
    final m = minute.clamp(0, 59);

    switch (source) {
      case 'vitamins':
        final list = await getVitaminReminders(journeyId: journeyId);
        await saveVitaminReminders(
          journeyId: journeyId,
          reminders: [
            for (final r in list)
              if (r['id']?.toString() == reminderId)
                {
                  ...r,
                  'hour': h,
                  'minute': m,
                  'days': cleanedDays,
                  'enabled': true,
                  if (title != null && title.trim().isNotEmpty)
                    'title': title.trim(),
                }
              else
                r,
          ],
        );
      case 'medicine':
        final list = await getMedicineReminders(journeyId: journeyId);
        await saveMedicineReminders(
          journeyId: journeyId,
          reminders: [
            for (final r in list)
              if (r['id']?.toString() == reminderId)
                {
                  ...r,
                  'hour': h,
                  'minute': m,
                  'days': cleanedDays,
                  'enabled': true,
                  if (title != null && title.trim().isNotEmpty)
                    'name': title.trim(),
                }
              else
                r,
          ],
        );
      case 'nutrition':
        final list = await getNutritionReminders(journeyId: journeyId);
        await saveNutritionReminders(
          journeyId: journeyId,
          reminders: [
            for (final r in list)
              if (r['id']?.toString() == reminderId)
                {
                  ...r,
                  'hour': h,
                  'minute': m,
                  'days': cleanedDays,
                  'enabled': true,
                  if (title != null && title.trim().isNotEmpty)
                    'title': title.trim(),
                }
              else
                r,
          ],
        );
      case 'workout':
        final list = await getWorkoutReminders(journeyId: journeyId);
        await saveWorkoutReminders(
          journeyId: journeyId,
          reminders: [
            for (final r in list)
              if (r['id']?.toString() == reminderId)
                {
                  ...r,
                  'hour': h,
                  'minute': m,
                  'days': cleanedDays,
                  'enabled': true,
                  if (title != null && title.trim().isNotEmpty)
                    'title': title.trim(),
                }
              else
                r,
          ],
        );
      case 'plan':
        final list = await getPlanReminders(journeyId: journeyId);
        await savePlanReminders(
          journeyId: journeyId,
          reminders: [
            for (final r in list)
              if (r['id']?.toString() == reminderId)
                {
                  ...r,
                  'hour': h,
                  'minute': m,
                  'days': cleanedDays,
                  'enabled': true,
                  if (title != null && title.trim().isNotEmpty)
                    'title': title.trim(),
                }
              else
                r,
          ],
        );
      case 'checkups':
        final list = await getProfileToolItems(
          journeyId: journeyId,
          toolType: 'checkups',
        );
        await saveProfileToolItems(
          journeyId: journeyId,
          toolType: 'checkups',
          items: [
            for (final r in list)
              if (r['id']?.toString() == reminderId)
                {
                  ...r,
                  'reminderHour': h,
                  'reminderMinute': m,
                  'hour': h,
                  'minute': m,
                  'days': cleanedDays,
                  'reminderEnabled': true,
                }
              else
                r,
          ],
        );
      case 'baby_checkups':
        final list = await getProfileToolItems(
          journeyId: journeyId,
          toolType: 'baby_checkups',
        );
        await saveProfileToolItems(
          journeyId: journeyId,
          toolType: 'baby_checkups',
          items: [
            for (final r in list)
              if (r['id']?.toString() == reminderId)
                {
                  ...r,
                  'reminderHour': h,
                  'reminderMinute': m,
                  'hour': h,
                  'minute': m,
                  'days': cleanedDays,
                  'reminderEnabled': true,
                }
              else
                r,
          ],
        );
      case 'water':
        final settings = await getWaterSettings(journeyId: journeyId);
        await saveWaterSettings(
          journeyId: journeyId,
          settings: {
            ...settings,
            'startHour': h,
            'startMinute': m,
            'days': cleanedDays,
            'remindersEnabled': true,
            'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
          },
        );
      case 'affirmation':
        await saveAffirmationSettings(
          journeyId: journeyId,
          patch: {
            'reminderHour': h,
            'reminderMinute': m,
            'reminderDays': cleanedDays,
            'reminderOn': true,
          },
        );
      case 'custom':
        final list = await getProfileToolItems(
          journeyId: journeyId,
          toolType: 'reminders',
        );
        await saveProfileToolItems(
          journeyId: journeyId,
          toolType: 'reminders',
          items: [
            for (final r in list)
              if (r['id']?.toString() == reminderId)
                {
                  ...r,
                  'hour': h,
                  'minute': m,
                  'days': cleanedDays,
                  'enabled': true,
                  if (title != null && title.trim().isNotEmpty)
                    'title': title.trim(),
                }
              else
                r,
          ],
        );
      default:
        throw StateError('Unknown reminder source');
    }
    try {
      await syncJourneyNotificationsInbox(journeyId: journeyId);
    } catch (_) {}
  }

  Future<Map<String, dynamic>> addCustomReminder({
    required String journeyId,
    required String title,
    String subtitle = '',
    required int hour,
    required int minute,
    List<int> days = const [1, 2, 3, 4, 5, 6, 7],
  }) async {
    final list = await getProfileToolItems(
      journeyId: journeyId,
      toolType: 'reminders',
    );
    final cleanTitle = title.trim().isEmpty ? 'Reminder' : title.trim();
    final cleanSubtitle = subtitle.trim();
    final item = <String, dynamic>{
      'id': 'custom_${DateTime.now().millisecondsSinceEpoch}',
      'title': cleanTitle,
      'subtitle': cleanSubtitle,
      'hour': hour.clamp(0, 23),
      'minute': minute.clamp(0, 59),
      'days': _parseReminderDays(days),
      'enabled': true,
      'createdAtMs': DateTime.now().millisecondsSinceEpoch,
    };
    await saveProfileToolItems(
      journeyId: journeyId,
      toolType: 'reminders',
      items: [...list, item],
    );
    try {
      await syncJourneyNotificationsInbox(journeyId: journeyId);
    } catch (_) {}
    return item;
  }

  Future<void> deleteUserReminder({
    required String journeyId,
    required String source,
    required String reminderId,
  }) async {
    switch (source) {
      case 'vitamins':
        final list = await getVitaminReminders(journeyId: journeyId);
        await saveVitaminReminders(
          journeyId: journeyId,
          reminders: [
            for (final r in list)
              if (r['id']?.toString() != reminderId) r,
          ],
        );
      case 'medicine':
        final list = await getMedicineReminders(journeyId: journeyId);
        await saveMedicineReminders(
          journeyId: journeyId,
          reminders: [
            for (final r in list)
              if (r['id']?.toString() != reminderId) r,
          ],
        );
      case 'nutrition':
        final list = await getNutritionReminders(journeyId: journeyId);
        await saveNutritionReminders(
          journeyId: journeyId,
          reminders: [
            for (final r in list)
              if (r['id']?.toString() != reminderId) r,
          ],
        );
      case 'workout':
        final list = await getWorkoutReminders(journeyId: journeyId);
        await saveWorkoutReminders(
          journeyId: journeyId,
          reminders: [
            for (final r in list)
              if (r['id']?.toString() != reminderId) r,
          ],
        );
      case 'plan':
        final list = await getPlanReminders(journeyId: journeyId);
        await savePlanReminders(
          journeyId: journeyId,
          reminders: [
            for (final r in list)
              if (r['id']?.toString() != reminderId) r,
          ],
        );
      case 'checkups':
        final list = await getProfileToolItems(
          journeyId: journeyId,
          toolType: 'checkups',
        );
        await saveProfileToolItems(
          journeyId: journeyId,
          toolType: 'checkups',
          items: [
            for (final r in list)
              if (r['id']?.toString() == reminderId)
                {...r, 'reminderEnabled': false}
              else
                r,
          ],
        );
      case 'baby_checkups':
        final list = await getProfileToolItems(
          journeyId: journeyId,
          toolType: 'baby_checkups',
        );
        await saveProfileToolItems(
          journeyId: journeyId,
          toolType: 'baby_checkups',
          items: [
            for (final r in list)
              if (r['id']?.toString() == reminderId)
                {...r, 'reminderEnabled': false}
              else
                r,
          ],
        );
      case 'custom':
        final list = await getProfileToolItems(
          journeyId: journeyId,
          toolType: 'reminders',
        );
        await saveProfileToolItems(
          journeyId: journeyId,
          toolType: 'reminders',
          items: [
            for (final r in list)
              if (r['id']?.toString() != reminderId) r,
          ],
        );
      case 'water':
        // Water reminder is settings-based; disable instead of delete.
        await setUserReminderEnabled(
          journeyId: journeyId,
          source: 'water',
          reminderId: reminderId,
          enabled: false,
        );
        return;
      default:
        throw StateError('Unknown reminder source');
    }
    try {
      await syncJourneyNotificationsInbox(journeyId: journeyId);
    } catch (_) {}
  }

  DocumentReference<Map<String, dynamic>> _cycleSettingsRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('cycle').doc('settings');

  String _localCycleSettingsKey(String journeyId) =>
      'cycle_settings_${_cacheUid}_$journeyId';

  Future<Map<String, dynamic>> _readLocalCycleSettings(String journeyId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localCycleSettingsKey(journeyId));
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic>
          ? decoded
          : Map<String, dynamic>.from(decoded as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeLocalCycleSettings(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localCycleSettingsKey(journeyId), jsonEncode(data));
  }

  /// Cycle tracker settings (period start + lengths).
  Future<Map<String, dynamic>> getCycleSettings({
    required String journeyId,
  }) async {
    final local = await _readLocalCycleSettings(journeyId);
    final uid = _uid;

    // Prefer journey dates when settings are empty (from Log Important Dates).
    Map<String, dynamic> fromJourney = {};
    try {
      final journey = await getJourney(journeyId);
      final dates = journey?['dates'];
      if (dates is Map) {
        final cycleStart = _readDate(dates['cycleStartDate']);
        final lastPeriod = _readDate(dates['lastPeriodDate']);
        final start = cycleStart ?? lastPeriod;
        if (start != null) {
          final iso =
              '${start.year.toString().padLeft(4, '0')}-${start.month.toString().padLeft(2, '0')}-${start.day.toString().padLeft(2, '0')}';
          fromJourney['periodStart'] = iso;
        }
      }
    } catch (_) {}

    if (uid == null) {
      return {...fromJourney, ...local};
    }

    try {
      final snap = await _cycleSettingsRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) {
        return {...fromJourney, ...local};
      }
      final remote = Map<String, dynamic>.from(snap.data()!)
        ..remove('updatedAt');
      await _writeLocalCycleSettings(journeyId, remote);
      return {...fromJourney, ...remote};
    } catch (_) {
      return {...fromJourney, ...local};
    }
  }

  Future<void> saveCycleSettings({
    required String journeyId,
    required DateTime periodStart,
    int cycleLength = 28,
    int periodLength = 5,
  }) async {
    final clean = DateTime(
      periodStart.year,
      periodStart.month,
      periodStart.day,
    );
    final iso =
        '${clean.year.toString().padLeft(4, '0')}-${clean.month.toString().padLeft(2, '0')}-${clean.day.toString().padLeft(2, '0')}';
    final cycle = cycleLength.clamp(21, 45);
    final period = periodLength.clamp(2, 10);

    final data = <String, dynamic>{
      'periodStart': iso,
      'cycleLength': cycle,
      'periodLength': period,
    };
    await _writeLocalCycleSettings(journeyId, data);

    // Keep prefs + journey dates in sync for the rest of the app.
    UserPreferences.instance.setCycleStartDate(clean);
    try {
      await saveJourneyDates(
        journeyId: journeyId,
        cycleStartDate: clean,
        lastPeriodDate: clean,
      );
    } catch (_) {}

    final uid = _uid;
    if (uid == null) return;

    await _cycleSettingsRef(uid, journeyId).set({
      'journeyId': journeyId,
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  DocumentReference<Map<String, dynamic>> _vitaminsPlanRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('vitamins').doc('plan');

  DocumentReference<Map<String, dynamic>> _vitaminsDailyRef(
    String uid,
    String journeyId,
    String dateKey,
  ) => _journeyRef(uid, journeyId).collection('vitamins').doc('daily_$dateKey');

  String _localVitaminsPlanKey(String journeyId) =>
      'vitamins_plan_${_cacheUid}_$journeyId';

  String _localVitaminsDailyKey(String journeyId, String dateKey) =>
      'vitamins_daily_${_cacheUid}_${journeyId}_$dateKey';

  Future<Map<String, bool>> _readLocalBoolMap(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return {};
    try {
      return _parseTaskMap(jsonDecode(raw));
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeLocalBoolMap(String key, Map<String, bool> map) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(map));
  }

  /// Selected vitamins / supplements in the bridal plan.
  Future<Map<String, bool>> getVitaminPlan({required String journeyId}) async {
    final local = await _readLocalBoolMap(_localVitaminsPlanKey(journeyId));
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _vitaminsPlanRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _parseTaskMap(snap.data()!['selected']);
      if (remote.isEmpty && local.isNotEmpty) return local;
      await _writeLocalBoolMap(_localVitaminsPlanKey(journeyId), remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> setVitaminInPlan({
    required String journeyId,
    required String supplementId,
    required bool selected,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    final plan = await getVitaminPlan(journeyId: journeyId);
    plan[supplementId] = selected;
    await _writeLocalBoolMap(_localVitaminsPlanKey(journeyId), plan);

    await _vitaminsPlanRef(uid, journeyId).set({
      'journeyId': journeyId,
      'selected': plan,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Taken flags for a given day (defaults to today).
  Future<Map<String, bool>> getVitaminsTaken({
    required String journeyId,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final local = await _readLocalBoolMap(
      _localVitaminsDailyKey(journeyId, key),
    );
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _vitaminsDailyRef(uid, journeyId, key).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _parseTaskMap(snap.data()!['taken']);
      if (remote.isEmpty && local.isNotEmpty) return local;
      await _writeLocalBoolMap(_localVitaminsDailyKey(journeyId, key), remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> setVitaminTaken({
    required String journeyId,
    required String supplementId,
    required bool taken,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final map = await getVitaminsTaken(journeyId: journeyId, dateKey: key);
    map[supplementId] = taken;
    await _writeLocalBoolMap(_localVitaminsDailyKey(journeyId, key), map);

    final uid = _uid;
    if (uid == null) return;

    await _vitaminsDailyRef(uid, journeyId, key).set({
      'journeyId': journeyId,
      'date': key,
      'taken': map,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  String _localVitaminRemindersKey(String journeyId) =>
      'vitamins_reminders_${_cacheUid}_$journeyId';

  Future<List<Map<String, dynamic>>> getVitaminReminders({
    required String journeyId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final localRaw = prefs.getString(_localVitaminRemindersKey(journeyId));
    var local = <Map<String, dynamic>>[];
    if (localRaw != null && localRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(localRaw);
        if (decoded is List) {
          local = [
            for (final item in decoded)
              if (item is Map) Map<String, dynamic>.from(item),
          ];
        }
      } catch (_) {}
    }

    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _vitaminsPlanRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final raw = snap.data()!['reminders'];
      if (raw is! List) return local;
      final remote = [
        for (final item in raw)
          if (item is Map) Map<String, dynamic>.from(item),
      ];
      await prefs.setString(
        _localVitaminRemindersKey(journeyId),
        jsonEncode(remote),
      );
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveVitaminReminders({
    required String journeyId,
    required List<Map<String, dynamic>> reminders,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    final cleaned = [
      for (final r in reminders)
        <String, dynamic>{
          'id':
              r['id']?.toString() ??
              DateTime.now().millisecondsSinceEpoch.toString(),
          'supplementId': r['supplementId']?.toString() ?? '',
          'title': r['title']?.toString() ?? 'Vitamin reminder',
          'hour': (r['hour'] as num?)?.toInt() ?? 9,
          'minute': (r['minute'] as num?)?.toInt() ?? 0,
          'days': _parseReminderDays(r['days']),
          'enabled': r['enabled'] != false,
        },
    ];

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localVitaminRemindersKey(journeyId),
      jsonEncode(cleaned),
    );

    await _vitaminsPlanRef(uid, journeyId).set({
      'journeyId': journeyId,
      'reminders': cleaned,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  DocumentReference<Map<String, dynamic>> _medicineRemindersRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('medicine').doc('reminders');

  DocumentReference<Map<String, dynamic>> _medicineTakenRef(
    String uid,
    String journeyId,
    String dateKey,
  ) => _journeyRef(uid, journeyId).collection('medicine').doc('taken_$dateKey');

  String _localMedicineRemindersKey(String journeyId) =>
      'medicine_reminders_${_cacheUid}_$journeyId';

  String _localMedicineTakenKey(String journeyId, String dateKey) =>
      'medicine_taken_${_cacheUid}_${journeyId}_$dateKey';

  String _localMedicineSkippedKey(String journeyId, String dateKey) =>
      'medicine_skipped_${_cacheUid}_${journeyId}_$dateKey';

  DocumentReference<Map<String, dynamic>> _medicineSkippedRef(
    String uid,
    String journeyId,
    String dateKey,
  ) => _journeyRef(
    uid,
    journeyId,
  ).collection('medicine').doc('skipped_$dateKey');

  Map<String, dynamic> _normalizeMedicineReminder(Map<String, dynamic> raw) {
    return <String, dynamic>{
      'id':
          raw['id']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      'name': raw['name']?.toString() ?? 'Medicine',
      'dose': raw['dose']?.toString() ?? '1 tablet',
      'hour': (raw['hour'] as num?)?.toInt() ?? 9,
      'minute': (raw['minute'] as num?)?.toInt() ?? 0,
      'days': _parseReminderDays(raw['days']),
      'notes': raw['notes']?.toString() ?? '',
      'withFood': raw['withFood'] == true,
      'enabled': raw['enabled'] != false,
      'category': raw['category']?.toString() ?? 'other',
      'icon': _normalizeMedicineIcon(raw['icon']),
      'frequency': (raw['frequency']?.toString().trim().isNotEmpty == true)
          ? raw['frequency'].toString()
          : 'Daily',
      if (raw['startDateMs'] != null)
        'startDateMs': (raw['startDateMs'] as num?)?.toInt(),
      if (raw['endDateMs'] != null)
        'endDateMs': (raw['endDateMs'] as num?)?.toInt(),
    };
  }

  static const _medicineIcons = <String>{
    'capsule',
    'tablet',
    'bottle',
    'syrup',
    'drops',
    'injection',
    'cream',
    'supplements',
    'other',
  };

  String _normalizeMedicineIcon(dynamic raw) {
    final id = raw?.toString().trim().toLowerCase() ?? '';
    return _medicineIcons.contains(id) ? id : 'capsule';
  }

  Future<List<Map<String, dynamic>>> getMedicineReminders({
    required String journeyId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final localRaw = prefs.getString(_localMedicineRemindersKey(journeyId));
    var local = <Map<String, dynamic>>[];
    if (localRaw != null && localRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(localRaw);
        if (decoded is List) {
          local = [
            for (final item in decoded)
              if (item is Map)
                _normalizeMedicineReminder(Map<String, dynamic>.from(item)),
          ];
        }
      } catch (_) {}
    }

    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _medicineRemindersRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final raw = snap.data()!['items'];
      if (raw is! List) return local;
      final remote = [
        for (final item in raw)
          if (item is Map)
            _normalizeMedicineReminder(Map<String, dynamic>.from(item)),
      ];
      await prefs.setString(
        _localMedicineRemindersKey(journeyId),
        jsonEncode(remote),
      );
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveMedicineReminders({
    required String journeyId,
    required List<Map<String, dynamic>> reminders,
  }) async {
    final cleaned = [for (final r in reminders) _normalizeMedicineReminder(r)];

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localMedicineRemindersKey(journeyId),
      jsonEncode(cleaned),
    );

    final uid = _uid;
    if (uid == null) return;

    await _medicineRemindersRef(uid, journeyId).set({
      'journeyId': journeyId,
      'items': cleaned,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<Map<String, bool>> getMedicineTaken({
    required String journeyId,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final local = await _readLocalBoolMap(
      _localMedicineTakenKey(journeyId, key),
    );
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _medicineTakenRef(uid, journeyId, key).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _parseTaskMap(snap.data()!['taken']);
      if (remote.isEmpty && local.isNotEmpty) return local;
      await _writeLocalBoolMap(_localMedicineTakenKey(journeyId, key), remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> setMedicineTaken({
    required String journeyId,
    required String medicineId,
    required bool taken,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final map = await getMedicineTaken(journeyId: journeyId, dateKey: key);
    map[medicineId] = taken;
    await _writeLocalBoolMap(_localMedicineTakenKey(journeyId, key), map);

    final uid = _uid;
    if (uid == null) return;

    await _medicineTakenRef(uid, journeyId, key).set({
      'journeyId': journeyId,
      'date': key,
      'taken': map,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<Map<String, bool>> getMedicineSkipped({
    required String journeyId,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final local = await _readLocalBoolMap(
      _localMedicineSkippedKey(journeyId, key),
    );
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _medicineSkippedRef(uid, journeyId, key).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _parseTaskMap(snap.data()!['skipped']);
      if (remote.isEmpty && local.isNotEmpty) return local;
      await _writeLocalBoolMap(
        _localMedicineSkippedKey(journeyId, key),
        remote,
      );
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> setMedicineSkipped({
    required String journeyId,
    required String medicineId,
    required bool skipped,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final map = await getMedicineSkipped(journeyId: journeyId, dateKey: key);
    map[medicineId] = skipped;
    await _writeLocalBoolMap(_localMedicineSkippedKey(journeyId, key), map);

    final uid = _uid;
    if (uid == null) return;

    await _medicineSkippedRef(uid, journeyId, key).set({
      'journeyId': journeyId,
      'date': key,
      'skipped': map,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  DocumentReference<Map<String, dynamic>> _symptomLogRef(
    String uid,
    String journeyId,
    String dateKey,
  ) => _journeyRef(uid, journeyId).collection('symptomLogs').doc(dateKey);

  String _localSymptomLogKey(String journeyId, String dateKey) =>
      'symptom_log_${_cacheUid}_${journeyId}_$dateKey';

  String _localSymptomCompletedKey(String journeyId, String dateKey) =>
      'symptom_log_done_${_cacheUid}_${journeyId}_$dateKey';

  /// Selected symptom / mood / activity tags for a day.
  Future<Map<String, bool>> getSymptomLog({
    required String journeyId,
    String? dateKey,
  }) async {
    final entry = await getSymptomLogEntry(
      journeyId: journeyId,
      dateKey: dateKey,
    );
    return Map<String, bool>.from(
      (entry['selected'] as Map?)?.map(
            (k, v) => MapEntry(k.toString(), v == true),
          ) ??
          const {},
    );
  }

  /// Full daily symptom entry: selected chips + whether check-in was finished.
  Future<Map<String, dynamic>> getSymptomLogEntry({
    required String journeyId,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final prefs = await SharedPreferences.getInstance();
    var selected = await _readLocalBoolMap(_localSymptomLogKey(journeyId, key));
    var completed =
        prefs.getBool(_localSymptomCompletedKey(journeyId, key)) == true;

    final uid = _uid;
    if (uid == null) {
      return {'selected': selected, 'completed': completed, 'dateKey': key};
    }

    try {
      final snap = await _symptomLogRef(uid, journeyId, key).get();
      if (snap.exists && snap.data() != null) {
        final data = snap.data()!;
        final remote = _parseTaskMap(data['selected']);
        if (remote.isNotEmpty || selected.isEmpty) {
          selected = remote;
          await _writeLocalBoolMap(_localSymptomLogKey(journeyId, key), remote);
        }
        completed = data['completed'] == true || completed;
        await prefs.setBool(
          _localSymptomCompletedKey(journeyId, key),
          completed,
        );
      }
    } catch (_) {}

    return {'selected': selected, 'completed': completed, 'dateKey': key};
  }

  Future<void> saveSymptomLog({
    required String journeyId,
    required Map<String, bool> selected,
    String? dateKey,
    bool? completed,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final cleaned = <String, bool>{
      for (final e in selected.entries)
        if (e.value) e.key: true,
    };
    await _writeLocalBoolMap(_localSymptomLogKey(journeyId, key), cleaned);

    final prefs = await SharedPreferences.getInstance();
    if (completed != null) {
      await prefs.setBool(_localSymptomCompletedKey(journeyId, key), completed);
    }
    final isCompleted =
        completed ??
        (prefs.getBool(_localSymptomCompletedKey(journeyId, key)) == true);

    final uid = _uid;
    if (uid == null) return;

    await _symptomLogRef(uid, journeyId, key).set({
      'journeyId': journeyId,
      'dateKey': key,
      'selected': cleaned,
      'count': cleaned.length,
      'completed': isCompleted,
      'updatedAt': FieldValue.serverTimestamp(),
      if (completed == true) 'completedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Recent finished symptom check-ins (newest first).
  Future<List<Map<String, dynamic>>> getRecentSymptomLogs({
    required String journeyId,
    int days = 7,
  }) async {
    final out = <Map<String, dynamic>>[];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    for (var i = 0; i < days; i++) {
      final day = today.subtract(Duration(days: i));
      final key = dailyTaskDateKey(day);
      final entry = await getSymptomLogEntry(
        journeyId: journeyId,
        dateKey: key,
      );
      final selected = Map<String, bool>.from(
        (entry['selected'] as Map?)?.map(
              (k, v) => MapEntry(k.toString(), v == true),
            ) ??
            const {},
      );
      final active = <String, bool>{
        for (final e in selected.entries)
          if (e.value) e.key: true,
      };
      if (active.isEmpty || entry['completed'] != true) continue;
      out.add({
        'dateKey': key,
        'dateMs': day.millisecondsSinceEpoch,
        'selected': active,
        'count': active.length,
        'completed': true,
      });
    }
    return out;
  }

  DocumentReference<Map<String, dynamic>> _sleepLogRef(
    String uid,
    String journeyId,
    String dateKey,
  ) => _journeyRef(uid, journeyId).collection('sleep').doc(dateKey);

  String _localSleepLogKey(String journeyId, String dateKey) =>
      'sleep_log_${_cacheUid}_${journeyId}_$dateKey';

  String _localSleepIndexKey(String journeyId) =>
      'sleep_index_${_cacheUid}_$journeyId';

  Future<Map<String, dynamic>?> _readLocalSleepLog(
    String journeyId,
    String dateKey,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localSleepLogKey(journeyId, dateKey));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return null;
  }

  Future<void> _writeLocalSleepLog(
    String journeyId,
    String dateKey,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localSleepLogKey(journeyId, dateKey),
      jsonEncode(data),
    );
    final indexRaw = prefs.getString(_localSleepIndexKey(journeyId));
    final index = <String>{};
    if (indexRaw != null && indexRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(indexRaw);
        if (decoded is List) {
          index.addAll(decoded.map((e) => e.toString()));
        }
      } catch (_) {}
    }
    index.add(dateKey);
    await prefs.setString(
      _localSleepIndexKey(journeyId),
      jsonEncode(index.toList()..sort()),
    );
  }

  Future<void> _removeLocalSleepLog(String journeyId, String dateKey) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_localSleepLogKey(journeyId, dateKey));
    final indexRaw = prefs.getString(_localSleepIndexKey(journeyId));
    if (indexRaw == null || indexRaw.isEmpty) return;
    try {
      final decoded = jsonDecode(indexRaw);
      if (decoded is! List) return;
      final index = [
        for (final e in decoded)
          if (e.toString() != dateKey) e.toString(),
      ]..sort();
      await prefs.setString(_localSleepIndexKey(journeyId), jsonEncode(index));
    } catch (_) {}
  }

  Map<String, dynamic> _normalizeSleepLog(
    Map<String, dynamic> raw, {
    required String dateKey,
  }) {
    final beforeBedRaw = raw['beforeBed'];
    final beforeBed = <String>[];
    if (beforeBedRaw is List) {
      beforeBed.addAll(beforeBedRaw.map((e) => e.toString()));
    }
    return <String, dynamic>{
      'date': raw['date']?.toString() ?? dateKey,
      'bedHour': (raw['bedHour'] as num?)?.toInt() ?? 22,
      'bedMinute': (raw['bedMinute'] as num?)?.toInt() ?? 30,
      'wakeHour': (raw['wakeHour'] as num?)?.toInt() ?? 6,
      'wakeMinute': (raw['wakeMinute'] as num?)?.toInt() ?? 0,
      'durationMinutes': (raw['durationMinutes'] as num?)?.toInt() ?? 0,
      'napped': raw['napped'] == true,
      'qualityIndex': (raw['qualityIndex'] as num?)?.toInt() ?? 3,
      'feelIndex': (raw['feelIndex'] as num?)?.toInt() ?? 3,
      'awakenings': (raw['awakenings'] as num?)?.toInt() ?? 0,
      'beforeBed': beforeBed,
      'caffeine': raw['caffeine'] == true,
      'notes': raw['notes']?.toString() ?? '',
      'score': (raw['score'] as num?)?.toInt() ?? 0,
      'statusLabel': raw['statusLabel']?.toString() ?? 'Sleep logged',
    };
  }

  Future<Map<String, dynamic>?> getSleepLog({
    required String journeyId,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final local = await _readLocalSleepLog(journeyId, key);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _sleepLogRef(uid, journeyId, key).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeSleepLog(snap.data()!, dateKey: key);
      await _writeLocalSleepLog(journeyId, key, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  /// Sleep logs for [days] calendar days ending on [endDate] (inclusive).
  Future<List<Map<String, dynamic>>> getSleepLogs({
    required String journeyId,
    int days = 14,
    DateTime? endDate,
  }) async {
    final end = endDate ?? DateTime.now();
    final endDay = DateTime(end.year, end.month, end.day);
    final keys = <String>[
      for (var i = days - 1; i >= 0; i--)
        dailyTaskDateKey(endDay.subtract(Duration(days: i))),
    ];

    final localByKey = <String, Map<String, dynamic>>{};
    for (final key in keys) {
      final local = await _readLocalSleepLog(journeyId, key);
      if (local != null) localByKey[key] = local;
    }

    final uid = _uid;
    if (uid == null) {
      return [
        for (final key in keys)
          if (localByKey[key] != null) localByKey[key]!,
      ];
    }

    try {
      final startKey = keys.first;
      final endKey = keys.last;
      final snap = await _journeyRef(uid, journeyId)
          .collection('sleep')
          .where(FieldPath.documentId, isGreaterThanOrEqualTo: startKey)
          .where(FieldPath.documentId, isLessThanOrEqualTo: endKey)
          .get();

      final remoteByKey = <String, Map<String, dynamic>>{};
      for (final doc in snap.docs) {
        remoteByKey[doc.id] = _normalizeSleepLog(doc.data(), dateKey: doc.id);
        await _writeLocalSleepLog(journeyId, doc.id, remoteByKey[doc.id]!);
      }

      return [
        for (final key in keys)
          if (remoteByKey[key] != null)
            remoteByKey[key]!
          else if (localByKey[key] != null)
            localByKey[key]!,
      ];
    } catch (_) {
      return [
        for (final key in keys)
          if (localByKey[key] != null) localByKey[key]!,
      ];
    }
  }

  Future<void> saveSleepLog({
    required String journeyId,
    required Map<String, dynamic> log,
    String? dateKey,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    final key = dateKey ?? log['date']?.toString() ?? dailyTaskDateKey();
    final cleaned = _normalizeSleepLog(log, dateKey: key);
    cleaned['date'] = key;
    cleaned['journeyId'] = journeyId;

    await _writeLocalSleepLog(journeyId, key, cleaned);

    await _sleepLogRef(uid, journeyId, key).set({
      ...cleaned,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteSleepLog({
    required String journeyId,
    required String dateKey,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    await _removeLocalSleepLog(journeyId, dateKey);
    await _sleepLogRef(uid, journeyId, dateKey).delete();
  }

  DocumentReference<Map<String, dynamic>> _waterSettingsRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('water').doc('settings');

  DocumentReference<Map<String, dynamic>> _waterDailyRef(
    String uid,
    String journeyId,
    String dateKey,
  ) => _journeyRef(uid, journeyId).collection('water').doc('daily_$dateKey');

  String _localWaterSettingsKey(String journeyId) =>
      'water_settings_${_cacheUid}_$journeyId';

  String _localWaterDailyKey(String journeyId, String dateKey) =>
      'water_daily_${_cacheUid}_${journeyId}_$dateKey';

  Map<String, dynamic> _normalizeWaterSettings(Map<String, dynamic> raw) {
    return <String, dynamic>{
      'goalGlasses': ((raw['goalGlasses'] as num?)?.toInt() ?? 8).clamp(1, 20),
      'startHour': (raw['startHour'] as num?)?.toInt() ?? 8,
      'startMinute': (raw['startMinute'] as num?)?.toInt() ?? 0,
      'endHour': (raw['endHour'] as num?)?.toInt() ?? 22,
      'endMinute': (raw['endMinute'] as num?)?.toInt() ?? 0,
      'frequency': raw['frequency']?.toString() ?? '1 Hour',
      'glassSize': raw['glassSize']?.toString() ?? '250 ml (1 cup)',
      'remindersEnabled': raw['remindersEnabled'] != false,
      'days': _parseReminderDays(raw['days']),
      if (raw['updatedAtMs'] != null)
        'updatedAtMs': (raw['updatedAtMs'] as num?)?.toInt(),
    };
  }

  Future<Map<String, dynamic>> getWaterSettings({
    required String journeyId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final localRaw = prefs.getString(_localWaterSettingsKey(journeyId));
    var local = _normalizeWaterSettings(const {});
    if (localRaw != null && localRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(localRaw);
        if (decoded is Map) {
          local = _normalizeWaterSettings(Map<String, dynamic>.from(decoded));
        }
      } catch (_) {}
    }

    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _waterSettingsRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeWaterSettings(snap.data()!);
      await prefs.setString(
        _localWaterSettingsKey(journeyId),
        jsonEncode(remote),
      );
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveWaterSettings({
    required String journeyId,
    required Map<String, dynamic> settings,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    final cleaned = _normalizeWaterSettings({
      ...settings,
      'updatedAtMs':
          (settings['updatedAtMs'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localWaterSettingsKey(journeyId),
      jsonEncode(cleaned),
    );

    await _waterSettingsRef(uid, journeyId).set({
      'journeyId': journeyId,
      ...cleaned,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<Map<String, dynamic>> getWaterIntake({
    required String journeyId,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final prefs = await SharedPreferences.getInstance();
    final localRaw = prefs.getString(_localWaterDailyKey(journeyId, key));
    var local = <String, dynamic>{'date': key, 'glasses': 0};
    if (localRaw != null && localRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(localRaw);
        if (decoded is Map) {
          local = {
            'date': key,
            'glasses': ((decoded['glasses'] as num?)?.toInt() ?? 0).clamp(
              0,
              30,
            ),
          };
        }
      } catch (_) {}
    }

    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _waterDailyRef(uid, journeyId, key).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = <String, dynamic>{
        'date': key,
        'glasses': ((snap.data()!['glasses'] as num?)?.toInt() ?? 0).clamp(
          0,
          30,
        ),
      };
      await prefs.setString(
        _localWaterDailyKey(journeyId, key),
        jsonEncode(remote),
      );
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveWaterIntake({
    required String journeyId,
    required int glasses,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final cleaned = <String, dynamic>{
      'date': key,
      'glasses': glasses.clamp(0, 30),
    };

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localWaterDailyKey(journeyId, key),
      jsonEncode(cleaned),
    );

    final uid = _uid;
    if (uid == null) return;

    await _waterDailyRef(uid, journeyId, key).set({
      'journeyId': journeyId,
      ...cleaned,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Daily water intake for [days] calendar days ending on [endDate] (inclusive).
  /// Always returns one entry per day (glasses may be 0).
  Future<List<Map<String, dynamic>>> getWaterIntakeHistory({
    required String journeyId,
    int days = 31,
    DateTime? endDate,
  }) async {
    final end = endDate ?? DateTime.now();
    final endDay = DateTime(end.year, end.month, end.day);
    final keys = <String>[
      for (var i = days - 1; i >= 0; i--)
        dailyTaskDateKey(endDay.subtract(Duration(days: i))),
    ];

    final localByKey = <String, int>{};
    final prefs = await SharedPreferences.getInstance();
    for (final key in keys) {
      final raw = prefs.getString(_localWaterDailyKey(journeyId, key));
      if (raw == null || raw.isEmpty) continue;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          localByKey[key] = ((decoded['glasses'] as num?)?.toInt() ?? 0).clamp(
            0,
            30,
          );
        }
      } catch (_) {}
    }

    final glassesByKey = Map<String, int>.from(localByKey);
    final uid = _uid;
    if (uid != null) {
      try {
        final startDoc = 'daily_${keys.first}';
        final endDoc = 'daily_${keys.last}';
        final snap = await _journeyRef(uid, journeyId)
            .collection('water')
            .where(FieldPath.documentId, isGreaterThanOrEqualTo: startDoc)
            .where(FieldPath.documentId, isLessThanOrEqualTo: endDoc)
            .get();

        for (final doc in snap.docs) {
          if (!doc.id.startsWith('daily_')) continue;
          final dateKey = doc.id.substring('daily_'.length);
          if (!keys.contains(dateKey)) continue;
          final glasses = ((doc.data()['glasses'] as num?)?.toInt() ?? 0).clamp(
            0,
            30,
          );
          glassesByKey[dateKey] = glasses;
          await prefs.setString(
            _localWaterDailyKey(journeyId, dateKey),
            jsonEncode({'date': dateKey, 'glasses': glasses}),
          );
        }
      } catch (_) {
        // Keep local fallbacks.
      }
    }

    return [
      for (final key in keys)
        <String, dynamic>{'date': key, 'glasses': glassesByKey[key] ?? 0},
    ];
  }

  DocumentReference<Map<String, dynamic>> _kickCounterDayRef(
    String uid,
    String journeyId,
    String dateKey,
  ) => _journeyRef(
    uid,
    journeyId,
  ).collection('kickCounter').doc('daily_$dateKey');

  String _localKickCounterKey(String journeyId, String dateKey) =>
      'kick_counter_${_cacheUid}_${journeyId}_$dateKey';

  Map<String, dynamic> _normalizeKickSession(Map<String, dynamic> raw) {
    final startedAtMs =
        (raw['startedAtMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final endedAtMs = (raw['endedAtMs'] as num?)?.toInt() ?? startedAtMs;
    final kicks = ((raw['kicks'] as num?)?.toInt() ?? 0).clamp(0, 500);
    final durationSeconds =
        ((raw['durationSeconds'] as num?)?.toInt() ??
                ((endedAtMs - startedAtMs) / 1000).round())
            .clamp(0, 24 * 3600);
    final id = raw['id']?.toString().trim().isNotEmpty == true
        ? raw['id'].toString()
        : 'kick_$startedAtMs';
    return <String, dynamic>{
      'id': id,
      'startedAtMs': startedAtMs,
      'endedAtMs': endedAtMs,
      'kicks': kicks,
      'durationSeconds': durationSeconds,
      'reachedTen': kicks >= 10,
      'note': (raw['note'] ?? '').toString().trim(),
    };
  }

  Map<String, dynamic> _normalizeKickDay(
    Map<String, dynamic> raw, {
    required String dateKey,
  }) {
    final sessionsRaw = raw['sessions'];
    final sessions = <Map<String, dynamic>>[];
    if (sessionsRaw is List) {
      for (final item in sessionsRaw) {
        if (item is Map) {
          sessions.add(_normalizeKickSession(Map<String, dynamic>.from(item)));
        }
      }
    }
    sessions.sort(
      (a, b) => ((b['startedAtMs'] as num?)?.toInt() ?? 0).compareTo(
        (a['startedAtMs'] as num?)?.toInt() ?? 0,
      ),
    );

    Map<String, dynamic>? active;
    final activeRaw = raw['activeSession'];
    if (activeRaw is Map) {
      final map = Map<String, dynamic>.from(activeRaw);
      final kicks = ((map['kicks'] as num?)?.toInt() ?? 0).clamp(0, 500);
      final startedAtMs = (map['startedAtMs'] as num?)?.toInt();
      final elapsedSeconds = ((map['elapsedSeconds'] as num?)?.toInt() ?? 0)
          .clamp(0, 24 * 3600);
      if (startedAtMs != null) {
        active = <String, dynamic>{
          'startedAtMs': startedAtMs,
          'kicks': kicks,
          'elapsedSeconds': elapsedSeconds,
        };
      }
    }

    return <String, dynamic>{
      'date': dateKey,
      'sessions': sessions,
      'activeSession': ?active,
    };
  }

  Future<Map<String, dynamic>> _readLocalKickDay(
    String journeyId,
    String dateKey,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localKickCounterKey(journeyId, dateKey));
    if (raw == null || raw.isEmpty) {
      return _normalizeKickDay(const {}, dateKey: dateKey);
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return _normalizeKickDay(
          Map<String, dynamic>.from(decoded),
          dateKey: dateKey,
        );
      }
    } catch (_) {}
    return _normalizeKickDay(const {}, dateKey: dateKey);
  }

  Future<void> _writeLocalKickDay(
    String journeyId,
    String dateKey,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localKickCounterKey(journeyId, dateKey),
      jsonEncode(data),
    );
  }

  /// Today's kick sessions (+ optional in-progress active session).
  Future<Map<String, dynamic>> getKickCounterDay({
    required String journeyId,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final local = await _readLocalKickDay(journeyId, key);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _kickCounterDayRef(uid, journeyId, key).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeKickDay(snap.data()!, dateKey: key);
      await _writeLocalKickDay(journeyId, key, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveKickCounterDay({
    required String journeyId,
    required List<Map<String, dynamic>> sessions,
    Map<String, dynamic>? activeSession,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final cleanedSessions = [
      for (final s in sessions) _normalizeKickSession(s),
    ];
    cleanedSessions.sort(
      (a, b) => ((b['startedAtMs'] as num?)?.toInt() ?? 0).compareTo(
        (a['startedAtMs'] as num?)?.toInt() ?? 0,
      ),
    );

    final data = <String, dynamic>{'date': key, 'sessions': cleanedSessions};
    if (activeSession != null) {
      data['activeSession'] = {
        'startedAtMs':
            (activeSession['startedAtMs'] as num?)?.toInt() ??
            DateTime.now().millisecondsSinceEpoch,
        'kicks': ((activeSession['kicks'] as num?)?.toInt() ?? 0).clamp(0, 500),
        'elapsedSeconds':
            ((activeSession['elapsedSeconds'] as num?)?.toInt() ?? 0).clamp(
              0,
              24 * 3600,
            ),
      };
    }

    await _writeLocalKickDay(journeyId, key, data);

    final uid = _uid;
    if (uid == null) return;

    final remote = <String, dynamic>{
      'journeyId': journeyId,
      'date': key,
      'sessions': cleanedSessions,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (activeSession == null) {
      remote['activeSession'] = FieldValue.delete();
    } else {
      remote['activeSession'] = data['activeSession'];
    }

    await _kickCounterDayRef(
      uid,
      journeyId,
      key,
    ).set(remote, SetOptions(merge: true));
  }

  Future<void> addKickCounterSession({
    required String journeyId,
    required Map<String, dynamic> session,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final day = await getKickCounterDay(journeyId: journeyId, dateKey: key);
    final sessions = <Map<String, dynamic>>[
      _normalizeKickSession(session),
      ...((day['sessions'] as List?) ?? const []).whereType<Map>().map(
        (e) => Map<String, dynamic>.from(e),
      ),
    ];
    await saveKickCounterDay(
      journeyId: journeyId,
      sessions: sessions,
      activeSession: null,
      dateKey: key,
    );
  }

  /// Recent kick-counter days (newest first). Empty days omitted.
  Future<List<Map<String, dynamic>>> getKickCounterHistory({
    required String journeyId,
    int days = 14,
    DateTime? endDate,
  }) async {
    final end = endDate ?? DateTime.now();
    final endDay = DateTime(end.year, end.month, end.day);
    final out = <Map<String, dynamic>>[];
    for (var i = 0; i < days; i++) {
      final key = dailyTaskDateKey(endDay.subtract(Duration(days: i)));
      final day = await getKickCounterDay(journeyId: journeyId, dateKey: key);
      final sessions = (day['sessions'] as List?) ?? const [];
      if (sessions.isEmpty) continue;
      out.add(day);
    }
    return out;
  }

  String _localKickSettingsKey(String journeyId) =>
      'kick_counter_settings_${_cacheUid}_$journeyId';

  Map<String, dynamic> _normalizeKickSettings(Map<String, dynamic> raw) {
    return <String, dynamic>{
      'targetKicks': ((raw['targetKicks'] as num?)?.toInt() ?? 10).clamp(1, 50),
      'reminderEnabled': raw['reminderEnabled'] == true,
      'reminderHour': ((raw['reminderHour'] as num?)?.toInt() ?? 21).clamp(
        0,
        23,
      ),
      'reminderMinute': ((raw['reminderMinute'] as num?)?.toInt() ?? 0).clamp(
        0,
        59,
      ),
    };
  }

  Future<Map<String, dynamic>> getKickCounterSettings({
    required String journeyId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final localRaw = prefs.getString(_localKickSettingsKey(journeyId));
    var local = _normalizeKickSettings(const {});
    if (localRaw != null && localRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(localRaw);
        if (decoded is Map) {
          local = _normalizeKickSettings(Map<String, dynamic>.from(decoded));
        }
      } catch (_) {}
    }

    final uid = _uid;
    if (uid == null) return local;
    try {
      final snap = await _journeyRef(
        uid,
        journeyId,
      ).collection('kickCounter').doc('settings').get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeKickSettings(snap.data()!);
      await prefs.setString(
        _localKickSettingsKey(journeyId),
        jsonEncode(remote),
      );
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveKickCounterSettings({
    required String journeyId,
    required Map<String, dynamic> settings,
  }) async {
    final cleaned = _normalizeKickSettings(settings);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localKickSettingsKey(journeyId),
      jsonEncode(cleaned),
    );

    final uid = _uid;
    if (uid == null) return;
    await _journeyRef(
      uid,
      journeyId,
    ).collection('kickCounter').doc('settings').set({
      'journeyId': journeyId,
      ...cleaned,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ── Contraction timer ─────────────────────────────────────────────────────

  DocumentReference<Map<String, dynamic>> _contractionTrackerRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('contractions').doc('tracker');

  String _localContractionTrackerKey(String journeyId) =>
      'contraction_tracker_${_cacheUid}_$journeyId';

  Map<String, dynamic> _normalizeContraction(Map<String, dynamic> raw) {
    final startedAtMs =
        (raw['startedAtMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final durationSeconds = ((raw['durationSeconds'] as num?)?.toInt() ?? 0)
        .clamp(0, 3600);
    final intervalSeconds = (raw['intervalSeconds'] as num?)?.toInt();
    final id = raw['id']?.toString().trim().isNotEmpty == true
        ? raw['id'].toString()
        : 'c_$startedAtMs';
    return <String, dynamic>{
      'id': id,
      'startedAtMs': startedAtMs,
      'durationSeconds': durationSeconds,
      'intervalSeconds': ?intervalSeconds,
      'intensity':
          raw['intensity']?.toString() ?? _intensityFor(durationSeconds),
    };
  }

  String _intensityFor(int durationSeconds) {
    if (durationSeconds < 45) return 'Mild';
    if (durationSeconds < 75) return 'Moderate';
    return 'Strong';
  }

  Map<String, dynamic> _normalizeContractionSession(Map<String, dynamic> raw) {
    final startedAtMs =
        (raw['startedAtMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final id = raw['id']?.toString().trim().isNotEmpty == true
        ? raw['id'].toString()
        : 'session_$startedAtMs';
    final list = <Map<String, dynamic>>[];
    final rawList = raw['contractions'];
    if (rawList is List) {
      for (final item in rawList) {
        if (item is Map) {
          list.add(_normalizeContraction(Map<String, dynamic>.from(item)));
        }
      }
    }
    list.sort(
      (a, b) => ((b['startedAtMs'] as num?)?.toInt() ?? 0).compareTo(
        (a['startedAtMs'] as num?)?.toInt() ?? 0,
      ),
    );
    final endedAtMs = (raw['endedAtMs'] as num?)?.toInt();
    return <String, dynamic>{
      'id': id,
      'startedAtMs': startedAtMs,
      'endedAtMs': ?endedAtMs,
      'contractions': list.take(80).toList(),
      'count': list.length,
    };
  }

  Map<String, dynamic> _normalizeContractionTracker(Map<String, dynamic> raw) {
    Map<String, dynamic>? active;
    final activeRaw = raw['activeSession'];
    if (activeRaw is Map) {
      active = _normalizeContractionSession(
        Map<String, dynamic>.from(activeRaw),
      );
    }
    final sessions = <Map<String, dynamic>>[];
    final list = raw['sessions'];
    if (list is List) {
      for (final item in list) {
        if (item is Map) {
          sessions.add(
            _normalizeContractionSession(Map<String, dynamic>.from(item)),
          );
        }
      }
    }
    sessions.sort(
      (a, b) => ((b['startedAtMs'] as num?)?.toInt() ?? 0).compareTo(
        (a['startedAtMs'] as num?)?.toInt() ?? 0,
      ),
    );
    return <String, dynamic>{
      'activeSession': ?active,
      'sessions': sessions.take(60).toList(),
    };
  }

  Future<Map<String, dynamic>> _readLocalContractionTracker(
    String journeyId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localContractionTrackerKey(journeyId));
    if (raw == null || raw.isEmpty) {
      return _normalizeContractionTracker(const {});
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return _normalizeContractionTracker(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return _normalizeContractionTracker(const {});
  }

  Future<void> _writeLocalContractionTracker(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localContractionTrackerKey(journeyId),
      jsonEncode(data),
    );
  }

  Future<Map<String, dynamic>> getContractionTracker({
    required String journeyId,
  }) async {
    final local = await _readLocalContractionTracker(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _contractionTrackerRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeContractionTracker(snap.data()!);
      await _writeLocalContractionTracker(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveContractionTracker({
    required String journeyId,
    required Map<String, dynamic> tracker,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    final cleaned = _normalizeContractionTracker(tracker);
    await _writeLocalContractionTracker(journeyId, cleaned);

    // merge:true keeps omitted fields — so we must explicitly delete
    // activeSession when the caller cleared it (otherwise refresh restores it).
    final payload = <String, dynamic>{
      ...cleaned,
      'journeyId': journeyId,
      'updatedAt': FieldValue.serverTimestamp(),
      if (!cleaned.containsKey('activeSession'))
        'activeSession': FieldValue.delete(),
    };
    await _contractionTrackerRef(
      uid,
      journeyId,
    ).set(payload, SetOptions(merge: true));
  }

  Future<void> saveContractionActiveSession({
    required String journeyId,
    required Map<String, dynamic> session,
  }) async {
    final current = await getContractionTracker(journeyId: journeyId);
    await saveContractionTracker(
      journeyId: journeyId,
      tracker: {
        'sessions': current['sessions'] ?? const [],
        'activeSession': _normalizeContractionSession(session),
      },
    );
  }

  /// Clears the in-progress session without archiving it into history.
  Future<void> clearContractionActiveSession({
    required String journeyId,
  }) async {
    final current = await getContractionTracker(journeyId: journeyId);
    await saveContractionTracker(
      journeyId: journeyId,
      tracker: {'sessions': current['sessions'] ?? const []},
    );
  }

  Future<void> archiveContractionActiveSession({
    required String journeyId,
  }) async {
    final current = await getContractionTracker(journeyId: journeyId);
    final active = current['activeSession'];
    if (active is! Map) {
      await saveContractionTracker(
        journeyId: journeyId,
        tracker: {'sessions': current['sessions'] ?? const []},
      );
      return;
    }
    final session = _normalizeContractionSession(
      Map<String, dynamic>.from(active),
    );
    session['endedAtMs'] = DateTime.now().millisecondsSinceEpoch;
    final sessions = <Map<String, dynamic>>[
      session,
      ...((current['sessions'] as List?) ?? const []).whereType<Map>().map(
        (e) => Map<String, dynamic>.from(e),
      ),
    ];
    await saveContractionTracker(
      journeyId: journeyId,
      tracker: {'sessions': sessions.take(60).toList()},
    );
  }

  // ── Hospital bag checklist ────────────────────────────────────────────────

  DocumentReference<Map<String, dynamic>> _hospitalBagRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('hospitalBag').doc('checklist');

  String _localHospitalBagKey(String journeyId) =>
      'hospital_bag_${_cacheUid}_$journeyId';

  Map<String, dynamic> _normalizeHospitalBag(Map<String, dynamic> raw) {
    final packed = <String, bool>{};
    final packedRaw = raw['packed'];
    if (packedRaw is Map) {
      packedRaw.forEach((key, value) {
        packed[key.toString()] = value == true;
      });
    }

    final custom = <Map<String, dynamic>>[];
    final customRaw = raw['customItems'];
    if (customRaw is List) {
      for (final item in customRaw) {
        if (item is! Map) continue;
        final map = Map<String, dynamic>.from(item);
        final id = map['id']?.toString().trim().isNotEmpty == true
            ? map['id'].toString()
            : 'custom_${DateTime.now().millisecondsSinceEpoch}';
        final label = map['label']?.toString().trim() ?? '';
        if (label.isEmpty) continue;
        final side = map['side']?.toString() ?? 'mom';
        custom.add({
          'id': id,
          'label': label,
          'side': side == 'baby' || side == 'partner' || side == 'documents'
              ? side
              : 'mom',
          'categoryId': map['categoryId']?.toString() ?? 'extras',
          'packed': map['packed'] == true,
        });
      }
    }

    final reminderRaw = raw['reminder'];
    Map<String, dynamic>? reminder;
    if (reminderRaw is Map) {
      final map = Map<String, dynamic>.from(reminderRaw);
      final topics = <String>[];
      final topicsRaw = map['topics'];
      if (topicsRaw is List) {
        for (final topic in topicsRaw) {
          final value = topic?.toString().trim() ?? '';
          if (value.isNotEmpty) topics.add(value);
        }
      }
      final type = map['type']?.toString() ?? 'weekly';
      reminder = {
        'type': type == 'once' || type == 'custom' ? type : 'weekly',
        'dateMs': (map['dateMs'] as num?)?.toInt() ?? 0,
        'hour': ((map['hour'] as num?)?.toInt() ?? 10).clamp(0, 23),
        'minute': ((map['minute'] as num?)?.toInt() ?? 0).clamp(0, 59),
        'enabled': map['enabled'] != false,
        'topics': topics,
      };
    }

    return {
      'packed': packed,
      'customItems': custom.take(80).toList(),
      'notes': raw['notes']?.toString() ?? '',
      'reminder': ?reminder,
    };
  }

  Future<Map<String, dynamic>> _readLocalHospitalBag(String journeyId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localHospitalBagKey(journeyId));
    if (raw == null || raw.isEmpty) {
      return _normalizeHospitalBag(const {});
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return _normalizeHospitalBag(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return _normalizeHospitalBag(const {});
  }

  Future<void> _writeLocalHospitalBag(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localHospitalBagKey(journeyId), jsonEncode(data));
  }

  Future<Map<String, dynamic>> getHospitalBagChecklist({
    required String journeyId,
  }) async {
    final local = await _readLocalHospitalBag(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _hospitalBagRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeHospitalBag(snap.data()!);
      await _writeLocalHospitalBag(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveHospitalBagChecklist({
    required String journeyId,
    required Map<String, bool> packed,
    required List<Map<String, dynamic>> customItems,
    String? notes,
    Map<String, dynamic>? reminder,
  }) async {
    final current = await getHospitalBagChecklist(journeyId: journeyId);
    final cleaned = _normalizeHospitalBag({
      'packed': packed,
      'customItems': customItems,
      'notes': notes ?? current['notes'],
      'reminder': reminder ?? current['reminder'],
    });
    await _writeLocalHospitalBag(journeyId, cleaned);

    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    await _hospitalBagRef(uid, journeyId).set({
      ...cleaned,
      'journeyId': journeyId,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ── Birth plan ────────────────────────────────────────────────────────────

  DocumentReference<Map<String, dynamic>> _birthPlanRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('birthPlan').doc('plan');

  String _localBirthPlanKey(String journeyId) =>
      'birth_plan_${_cacheUid}_$journeyId';

  Map<String, dynamic> _normalizeBirthPlan(Map<String, dynamic> raw) {
    final prefs = <String, String>{};
    final prefsRaw = raw['prefs'];
    if (prefsRaw is Map) {
      prefsRaw.forEach((key, value) {
        final v = value?.toString().trim() ?? '';
        if (v.isEmpty) return;
        prefs[key.toString()] = v;
      });
    }

    String clean(String key, {String fallback = ''}) {
      final v = raw[key]?.toString().trim() ?? '';
      return v.isEmpty ? fallback : v;
    }

    return {
      'delivery': clean('delivery', fallback: 'Vaginal Delivery'),
      'painRelief': clean('painRelief', fallback: 'Epidural'),
      'supportPerson': clean('supportPerson'),
      'hospitalName': clean('hospitalName'),
      'notes': clean('notes'),
      'prefs': prefs,
    };
  }

  Future<Map<String, dynamic>> _readLocalBirthPlan(String journeyId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localBirthPlanKey(journeyId));
    if (raw == null || raw.isEmpty) {
      return _normalizeBirthPlan(const {});
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return _normalizeBirthPlan(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return _normalizeBirthPlan(const {});
  }

  Future<void> _writeLocalBirthPlan(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localBirthPlanKey(journeyId), jsonEncode(data));
  }

  Future<Map<String, dynamic>> getBirthPlan({required String journeyId}) async {
    final local = await _readLocalBirthPlan(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _birthPlanRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeBirthPlan(snap.data()!);
      await _writeLocalBirthPlan(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveBirthPlan({
    required String journeyId,
    required String delivery,
    required String painRelief,
    required Map<String, String> prefs,
    String supportPerson = '',
    String hospitalName = '',
    String notes = '',
  }) async {
    final cleaned = _normalizeBirthPlan({
      'delivery': delivery,
      'painRelief': painRelief,
      'supportPerson': supportPerson,
      'hospitalName': hospitalName,
      'notes': notes,
      'prefs': prefs,
    });
    await _writeLocalBirthPlan(journeyId, cleaned);

    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    await _birthPlanRef(uid, journeyId).set({
      ...cleaned,
      'journeyId': journeyId,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ── Baby position assessments ─────────────────────────────────────────────

  DocumentReference<Map<String, dynamic>> _babyPositionRef(
    String uid,
    String journeyId,
  ) =>
      _journeyRef(uid, journeyId).collection('babyPosition').doc('assessments');

  String _localBabyPositionKey(String journeyId) =>
      'baby_position_${_cacheUid}_$journeyId';

  Map<String, dynamic> _normalizeBabyPositionAssessment(
    Map<String, dynamic> raw,
  ) {
    final createdAtMs =
        (raw['createdAtMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final answersRaw = raw['answers'];
    final answers = <int?>[];
    if (answersRaw is List) {
      for (final a in answersRaw) {
        if (a == null) {
          answers.add(null);
        } else if (a is num) {
          answers.add(a.toInt());
        }
      }
    }
    final id = raw['id']?.toString().trim().isNotEmpty == true
        ? raw['id'].toString()
        : 'pos_$createdAtMs';
    return <String, dynamic>{
      'id': id,
      'createdAtMs': createdAtMs,
      'weeksPregnant': ((raw['weeksPregnant'] as num?)?.toInt() ?? 0).clamp(
        0,
        42,
      ),
      'answers': answers,
      'positionKey': raw['positionKey']?.toString() ?? 'unclear',
      'positionLabel':
          raw['positionLabel']?.toString() ??
          "Baby’s position is not clear yet",
      'confidence': ((raw['confidence'] as num?)?.toInt() ?? 0).clamp(0, 100),
      'headDownSignals': ((raw['headDownSignals'] as num?)?.toInt() ?? 0).clamp(
        0,
        10,
      ),
      'breechSignals': ((raw['breechSignals'] as num?)?.toInt() ?? 0).clamp(
        0,
        10,
      ),
      'transverseSignals': ((raw['transverseSignals'] as num?)?.toInt() ?? 0)
          .clamp(0, 10),
      'note': (raw['note'] ?? '').toString().trim(),
      if (raw['updatedAtMs'] is num)
        'updatedAtMs': (raw['updatedAtMs'] as num).toInt(),
    };
  }

  Map<String, dynamic> _normalizeBabyPositionDoc(Map<String, dynamic> raw) {
    final assessments = <Map<String, dynamic>>[];
    final list = raw['assessments'];
    if (list is List) {
      for (final item in list) {
        if (item is Map) {
          assessments.add(
            _normalizeBabyPositionAssessment(Map<String, dynamic>.from(item)),
          );
        }
      }
    }
    assessments.sort(
      (a, b) => ((b['createdAtMs'] as num?)?.toInt() ?? 0).compareTo(
        (a['createdAtMs'] as num?)?.toInt() ?? 0,
      ),
    );
    // Keep latest 20
    final trimmed = assessments.take(20).toList();

    Map<String, dynamic>? draft;
    final draftRaw = raw['draft'];
    if (draftRaw is Map) {
      draft = Map<String, dynamic>.from(draftRaw);
    }

    List<String> ids(dynamic rawIds) {
      if (rawIds is! List) return <String>[];
      return [
        for (final id in rawIds)
          if (id != null && id.toString().trim().isNotEmpty) id.toString(),
      ];
    }

    return <String, dynamic>{
      'assessments': trimmed,
      'draft': ?draft,
      'savedGuides': ids(raw['savedGuides']),
      'savedExercises': ids(raw['savedExercises']),
      'tipsSaved': raw['tipsSaved'] == true,
    };
  }

  Map<String, dynamic> _babyPositionSavedFields(Map<String, dynamic> current) {
    return <String, dynamic>{
      'savedGuides': current['savedGuides'] ?? const <String>[],
      'savedExercises': current['savedExercises'] ?? const <String>[],
      'tipsSaved': current['tipsSaved'] == true,
    };
  }

  Future<Map<String, dynamic>> _readLocalBabyPosition(String journeyId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localBabyPositionKey(journeyId));
    if (raw == null || raw.isEmpty) {
      return _normalizeBabyPositionDoc(const {});
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return _normalizeBabyPositionDoc(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return _normalizeBabyPositionDoc(const {});
  }

  Future<void> _writeLocalBabyPosition(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localBabyPositionKey(journeyId), jsonEncode(data));
  }

  Future<Map<String, dynamic>> getBabyPositionAssessments({
    required String journeyId,
  }) async {
    final local = await _readLocalBabyPosition(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _babyPositionRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeBabyPositionDoc(snap.data()!);
      await _writeLocalBabyPosition(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveBabyPositionDraft({
    required String journeyId,
    required List<int?> answers,
    required int questionIndex,
    String note = '',
  }) async {
    final current = await getBabyPositionAssessments(journeyId: journeyId);
    final data = <String, dynamic>{
      'assessments': current['assessments'] ?? const [],
      ..._babyPositionSavedFields(current),
      'draft': {
        'answers': answers,
        'questionIndex': questionIndex.clamp(0, 50),
        'note': note.trim(),
        'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
      },
    };
    await _writeLocalBabyPosition(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _babyPositionRef(uid, journeyId).set({
      'journeyId': journeyId,
      'draft': data['draft'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> clearBabyPositionDraft({required String journeyId}) async {
    final current = await getBabyPositionAssessments(journeyId: journeyId);
    final data = <String, dynamic>{
      'assessments': current['assessments'] ?? const [],
      ..._babyPositionSavedFields(current),
    };
    await _writeLocalBabyPosition(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _babyPositionRef(uid, journeyId).set({
      'draft': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> addBabyPositionAssessment({
    required String journeyId,
    required Map<String, dynamic> assessment,
  }) async {
    final current = await getBabyPositionAssessments(journeyId: journeyId);
    final next = <Map<String, dynamic>>[
      _normalizeBabyPositionAssessment(assessment),
      ...((current['assessments'] as List?) ?? const []).whereType<Map>().map(
        (e) => Map<String, dynamic>.from(e),
      ),
    ];
    final data = _normalizeBabyPositionDoc({
      'assessments': next,
      ..._babyPositionSavedFields(current),
    });
    await _writeLocalBabyPosition(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _babyPositionRef(uid, journeyId).set({
      'journeyId': journeyId,
      'assessments': data['assessments'],
      'draft': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updateBabyPositionAssessment({
    required String journeyId,
    required Map<String, dynamic> assessment,
  }) async {
    final normalized = _normalizeBabyPositionAssessment(assessment);
    final id = normalized['id']?.toString() ?? '';
    if (id.isEmpty) return;

    final current = await getBabyPositionAssessments(journeyId: journeyId);
    final existing = ((current['assessments'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    var found = false;
    final next = <Map<String, dynamic>>[
      for (final item in existing)
        if ((item['id']?.toString() ?? '') == id)
          () {
            found = true;
            return normalized;
          }()
        else
          item,
    ];
    if (!found) next.insert(0, normalized);

    final data = _normalizeBabyPositionDoc({
      'assessments': next,
      ..._babyPositionSavedFields(current),
    });
    await _writeLocalBabyPosition(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _babyPositionRef(uid, journeyId).set({
      'journeyId': journeyId,
      'assessments': data['assessments'],
      'draft': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteBabyPositionAssessment({
    required String journeyId,
    required String assessmentId,
  }) async {
    final id = assessmentId.trim();
    if (id.isEmpty) return;

    final current = await getBabyPositionAssessments(journeyId: journeyId);
    final existing = ((current['assessments'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final next = [
      for (final item in existing)
        if ((item['id']?.toString() ?? '') != id) item,
    ];
    if (next.length == existing.length) return;

    final data = _normalizeBabyPositionDoc({
      'assessments': next,
      if (current['draft'] != null) 'draft': current['draft'],
      ..._babyPositionSavedFields(current),
    });
    await _writeLocalBabyPosition(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _babyPositionRef(uid, journeyId).set({
      'journeyId': journeyId,
      'assessments': data['assessments'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> saveBabyPositionLibrary({
    required String journeyId,
    List<String>? savedGuides,
    List<String>? savedExercises,
    bool? tipsSaved,
  }) async {
    final current = await getBabyPositionAssessments(journeyId: journeyId);
    final data = _normalizeBabyPositionDoc({
      ...current,
      if (savedGuides != null) 'savedGuides': savedGuides,
      if (savedExercises != null) 'savedExercises': savedExercises,
      if (tipsSaved != null) 'tipsSaved': tipsSaved,
    });
    await _writeLocalBabyPosition(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _babyPositionRef(uid, journeyId).set({
      'journeyId': journeyId,
      'savedGuides': data['savedGuides'],
      'savedExercises': data['savedExercises'],
      'tipsSaved': data['tipsSaved'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ── Pain assessments ──────────────────────────────────────────────────────

  DocumentReference<Map<String, dynamic>> _painAssessmentsRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('painAssessments').doc('logs');

  String _localPainAssessmentsKey(String journeyId) =>
      'pain_assessments_${_cacheUid}_$journeyId';

  Map<String, dynamic> _normalizePainEntry(Map<String, dynamic> raw) {
    final createdAtMs =
        (raw['createdAtMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final symptoms = <String>[];
    final symptomsRaw = raw['symptoms'];
    if (symptomsRaw is List) {
      for (final s in symptomsRaw) {
        final t = s?.toString().trim() ?? '';
        if (t.isNotEmpty) symptoms.add(t);
      }
    }
    final id = raw['id']?.toString().trim().isNotEmpty == true
        ? raw['id'].toString()
        : 'pain_$createdAtMs';
    return <String, dynamic>{
      'id': id,
      'createdAtMs': createdAtMs,
      'weeksPregnant': ((raw['weeksPregnant'] as num?)?.toInt() ?? 0).clamp(
        0,
        42,
      ),
      if (raw['daysPostpartum'] != null)
        'daysPostpartum': ((raw['daysPostpartum'] as num?)?.toInt() ?? 0).clamp(
          0,
          9999,
        ),
      'locationIndex': ((raw['locationIndex'] as num?)?.toInt() ?? 0).clamp(
        0,
        20,
      ),
      'locationLabel': raw['locationLabel']?.toString() ?? 'Pain',
      'levelIndex': ((raw['levelIndex'] as num?)?.toInt() ?? 0).clamp(0, 10),
      'levelLabel': raw['levelLabel']?.toString() ?? 'Moderate',
      'durationKey': raw['durationKey']?.toString() ?? 'unknown',
      'patternKey': raw['patternKey']?.toString() ?? 'unknown',
      'symptoms': symptoms,
      'note': raw['note']?.toString() ?? '',
      'urgency': raw['urgency']?.toString() ?? 'monitor',
      'impactKey': raw['impactKey']?.toString() ?? '',
      'relievers': () {
        final out = <String>[];
        final rawList = raw['relievers'];
        if (rawList is List) {
          for (final s in rawList) {
            final t = s?.toString().trim() ?? '';
            if (t.isNotEmpty) out.add(t);
          }
        }
        return out;
      }(),
    };
  }

  Map<String, dynamic> _normalizePainDoc(Map<String, dynamic> raw) {
    final entries = <Map<String, dynamic>>[];
    final list = raw['entries'];
    if (list is List) {
      for (final item in list) {
        if (item is Map) {
          entries.add(_normalizePainEntry(Map<String, dynamic>.from(item)));
        }
      }
    }
    entries.sort(
      (a, b) => ((b['createdAtMs'] as num?)?.toInt() ?? 0).compareTo(
        (a['createdAtMs'] as num?)?.toInt() ?? 0,
      ),
    );
    return <String, dynamic>{'entries': entries.take(40).toList()};
  }

  Future<Map<String, dynamic>> _readLocalPainAssessments(
    String journeyId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localPainAssessmentsKey(journeyId));
    if (raw == null || raw.isEmpty) {
      return _normalizePainDoc(const {});
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return _normalizePainDoc(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return _normalizePainDoc(const {});
  }

  Future<void> _writeLocalPainAssessments(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localPainAssessmentsKey(journeyId),
      jsonEncode(data),
    );
  }

  Future<Map<String, dynamic>> getPainAssessments({
    required String journeyId,
  }) async {
    final local = await _readLocalPainAssessments(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _painAssessmentsRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizePainDoc(snap.data()!);
      await _writeLocalPainAssessments(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> addPainAssessment({
    required String journeyId,
    required Map<String, dynamic> entry,
  }) async {
    final current = await getPainAssessments(journeyId: journeyId);
    final next = <Map<String, dynamic>>[
      _normalizePainEntry(entry),
      ...((current['entries'] as List?) ?? const []).whereType<Map>().map(
        (e) => Map<String, dynamic>.from(e),
      ),
    ];
    final data = _normalizePainDoc({'entries': next});
    await _writeLocalPainAssessments(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _painAssessmentsRef(uid, journeyId).set({
      'journeyId': journeyId,
      'entries': data['entries'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deletePainAssessment({
    required String journeyId,
    required String entryId,
  }) async {
    final id = entryId.trim();
    if (id.isEmpty) return;

    final current = await getPainAssessments(journeyId: journeyId);
    final existing = ((current['entries'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final next = [
      for (final item in existing)
        if ((item['id']?.toString() ?? '') != id) item,
    ];
    if (next.length == existing.length) return;

    final data = _normalizePainDoc({'entries': next});
    await _writeLocalPainAssessments(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _painAssessmentsRef(uid, journeyId).set({
      'journeyId': journeyId,
      'entries': data['entries'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ── Bleeding / lochia logs ────────────────────────────────────────────────

  DocumentReference<Map<String, dynamic>> _bleedingLogsRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('bleedingLogs').doc('logs');

  String _localBleedingLogsKey(String journeyId) =>
      'bleeding_logs_${_cacheUid}_$journeyId';

  Map<String, dynamic> _normalizeBleedingEntry(Map<String, dynamic> raw) {
    final createdAtMs =
        (raw['createdAtMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final symptoms = <String>[];
    final symptomsRaw = raw['symptoms'];
    if (symptomsRaw is List) {
      for (final s in symptomsRaw) {
        final t = s?.toString().trim() ?? '';
        if (t.isNotEmpty) symptoms.add(t);
      }
    }
    final id = raw['id']?.toString().trim().isNotEmpty == true
        ? raw['id'].toString()
        : 'bleed_$createdAtMs';
    return <String, dynamic>{
      'id': id,
      'createdAtMs': createdAtMs,
      if (raw['daysPostpartum'] != null)
        'daysPostpartum': ((raw['daysPostpartum'] as num?)?.toInt() ?? 0).clamp(
          0,
          9999,
        ),
      'flowIndex': ((raw['flowIndex'] as num?)?.toInt() ?? 2).clamp(0, 10),
      'flowLabel': raw['flowLabel']?.toString() ?? 'Light',
      'colorIndex': ((raw['colorIndex'] as num?)?.toInt() ?? 0).clamp(0, 10),
      'colorLabel': raw['colorLabel']?.toString() ?? 'Bright red',
      'clotKey': raw['clotKey']?.toString() ?? 'none',
      'padsPerHour': ((raw['padsPerHour'] as num?)?.toInt() ?? 0).clamp(0, 12),
      'odorKey': raw['odorKey']?.toString() ?? 'normal',
      'symptoms': symptoms,
      'note': raw['note']?.toString() ?? '',
      'urgency': raw['urgency']?.toString() ?? 'monitor',
    };
  }

  Map<String, dynamic> _normalizeBleedingDoc(Map<String, dynamic> raw) {
    final entries = <Map<String, dynamic>>[];
    final list = raw['entries'];
    if (list is List) {
      for (final item in list) {
        if (item is Map) {
          entries.add(_normalizeBleedingEntry(Map<String, dynamic>.from(item)));
        }
      }
    }
    entries.sort(
      (a, b) => ((b['createdAtMs'] as num?)?.toInt() ?? 0).compareTo(
        (a['createdAtMs'] as num?)?.toInt() ?? 0,
      ),
    );
    return <String, dynamic>{'entries': entries.take(40).toList()};
  }

  Future<Map<String, dynamic>> _readLocalBleedingLogs(String journeyId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localBleedingLogsKey(journeyId));
    if (raw == null || raw.isEmpty) {
      return _normalizeBleedingDoc(const {});
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return _normalizeBleedingDoc(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return _normalizeBleedingDoc(const {});
  }

  Future<void> _writeLocalBleedingLogs(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localBleedingLogsKey(journeyId), jsonEncode(data));
  }

  Future<Map<String, dynamic>> getBleedingLogs({
    required String journeyId,
  }) async {
    final local = await _readLocalBleedingLogs(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _bleedingLogsRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeBleedingDoc(snap.data()!);
      await _writeLocalBleedingLogs(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> addBleedingLog({
    required String journeyId,
    required Map<String, dynamic> entry,
  }) async {
    final current = await getBleedingLogs(journeyId: journeyId);
    final next = <Map<String, dynamic>>[
      _normalizeBleedingEntry(entry),
      ...((current['entries'] as List?) ?? const []).whereType<Map>().map(
        (e) => Map<String, dynamic>.from(e),
      ),
    ];
    final data = _normalizeBleedingDoc({'entries': next});
    await _writeLocalBleedingLogs(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _bleedingLogsRef(uid, journeyId).set({
      'journeyId': journeyId,
      'entries': data['entries'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteBleedingLog({
    required String journeyId,
    required String entryId,
  }) async {
    final id = entryId.trim();
    if (id.isEmpty) return;

    final current = await getBleedingLogs(journeyId: journeyId);
    final existing = ((current['entries'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final next = [
      for (final item in existing)
        if ((item['id']?.toString() ?? '') != id) item,
    ];
    if (next.length == existing.length) return;

    final data = _normalizeBleedingDoc({'entries': next});
    await _writeLocalBleedingLogs(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _bleedingLogsRef(uid, journeyId).set({
      'journeyId': journeyId,
      'entries': data['entries'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ── Baby feeding logs ─────────────────────────────────────────────────────

  DocumentReference<Map<String, dynamic>> _feedingLogsRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('feedingLogs').doc('logs');

  String _localFeedingLogsKey(String journeyId) =>
      'feeding_logs_${_cacheUid}_$journeyId';

  Map<String, dynamic> _normalizeFeedingEntry(Map<String, dynamic> raw) {
    final createdAtMs =
        (raw['createdAtMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final typeRaw = (raw['type'] ?? 'breast').toString().trim().toLowerCase();
    final type = switch (typeRaw) {
      'formula' => 'formula',
      'solid' || 'solids' => 'solid',
      'other' => 'other',
      'expressed' || 'expressed_milk' || 'bottle_breast' => 'expressed',
      'breastmilk' || 'breast' => 'breast',
      _ => 'breast',
    };
    final sideRaw = (raw['side'] ?? 'none').toString().trim().toLowerCase();
    final side = switch (sideRaw) {
      'left' || 'l' => 'left',
      'right' || 'r' => 'right',
      'both' => 'both',
      _ => 'none',
    };
    final id = raw['id']?.toString().trim().isNotEmpty == true
        ? raw['id'].toString()
        : 'feed_$createdAtMs';
    final at = DateTime.fromMillisecondsSinceEpoch(createdAtMs);
    final dateKey = raw['dateKey']?.toString().trim().isNotEmpty == true
        ? raw['dateKey'].toString()
        : dailyTaskDateKey(at);
    final leftMin = ((raw['leftMin'] as num?)?.toInt() ?? 0).clamp(0, 180);
    final rightMin = ((raw['rightMin'] as num?)?.toInt() ?? 0).clamp(0, 180);
    final durationFromSides = leftMin + rightMin;
    final durationSecRaw = (raw['durationSec'] as num?)?.toInt();
    final durationMin = durationFromSides > 0
        ? durationFromSides
        : ((raw['durationMin'] as num?)?.toInt() ??
                  ((durationSecRaw ?? 0) / 60).round())
              .clamp(0, 180);
    final durationSec = (durationSecRaw ?? (durationMin * 60)).clamp(0, 10800);
    return <String, dynamic>{
      'id': id,
      'createdAtMs': createdAtMs,
      'dateKey': dateKey,
      'type': type,
      'side': side,
      'durationMin': durationMin,
      'durationSec': durationSec,
      'leftMin': leftMin,
      'rightMin': rightMin,
      'amountMl': ((raw['amountMl'] as num?)?.toInt() ?? 0).clamp(0, 500),
      'foodLabel': (raw['foodLabel'] ?? '').toString().trim(),
      'note': (raw['note'] ?? '').toString().trim(),
    };
  }

  Map<String, dynamic> _normalizeFeedingDoc(Map<String, dynamic> raw) {
    final entries = <Map<String, dynamic>>[];
    final list = raw['entries'];
    if (list is List) {
      for (final item in list) {
        if (item is Map) {
          entries.add(_normalizeFeedingEntry(Map<String, dynamic>.from(item)));
        }
      }
    }
    entries.sort(
      (a, b) => ((b['createdAtMs'] as num?)?.toInt() ?? 0).compareTo(
        (a['createdAtMs'] as num?)?.toInt() ?? 0,
      ),
    );
    return <String, dynamic>{'entries': entries.take(120).toList()};
  }

  Future<Map<String, dynamic>> _readLocalFeedingLogs(String journeyId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localFeedingLogsKey(journeyId));
    if (raw == null || raw.isEmpty) {
      return _normalizeFeedingDoc(const {});
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return _normalizeFeedingDoc(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return _normalizeFeedingDoc(const {});
  }

  Future<void> _writeLocalFeedingLogs(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localFeedingLogsKey(journeyId), jsonEncode(data));
  }

  Future<Map<String, dynamic>> getFeedingLogs({
    required String journeyId,
  }) async {
    final local = await _readLocalFeedingLogs(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _feedingLogsRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeFeedingDoc(snap.data()!);
      await _writeLocalFeedingLogs(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> addFeedingLog({
    required String journeyId,
    required Map<String, dynamic> entry,
  }) async {
    final current = await getFeedingLogs(journeyId: journeyId);
    final next = <Map<String, dynamic>>[
      _normalizeFeedingEntry(entry),
      ...((current['entries'] as List?) ?? const []).whereType<Map>().map(
        (e) => Map<String, dynamic>.from(e),
      ),
    ];
    final data = _normalizeFeedingDoc({'entries': next});
    await _writeLocalFeedingLogs(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _feedingLogsRef(uid, journeyId).set({
      'journeyId': journeyId,
      'entries': data['entries'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updateFeedingLog({
    required String journeyId,
    required Map<String, dynamic> entry,
  }) async {
    final id = entry['id']?.toString() ?? '';
    final current = await getFeedingLogs(journeyId: journeyId);
    final next = <Map<String, dynamic>>[
      for (final e in ((current['entries'] as List?) ?? const []))
        if (e is Map)
          e['id']?.toString() == id
              ? _normalizeFeedingEntry(entry)
              : Map<String, dynamic>.from(e),
    ];
    if (id.isNotEmpty && !next.any((e) => e['id']?.toString() == id)) {
      next.insert(0, _normalizeFeedingEntry(entry));
    }
    final data = _normalizeFeedingDoc({'entries': next});
    await _writeLocalFeedingLogs(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _feedingLogsRef(uid, journeyId).set({
      'journeyId': journeyId,
      'entries': data['entries'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteFeedingLog({
    required String journeyId,
    required String entryId,
  }) async {
    final current = await getFeedingLogs(journeyId: journeyId);
    final next = <Map<String, dynamic>>[
      for (final e in ((current['entries'] as List?) ?? const []))
        if (e is Map && e['id']?.toString() != entryId)
          Map<String, dynamic>.from(e),
    ];
    final data = _normalizeFeedingDoc({'entries': next});
    await _writeLocalFeedingLogs(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _feedingLogsRef(uid, journeyId).set({
      'journeyId': journeyId,
      'entries': data['entries'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ── Baby diaper logs ──────────────────────────────────────────────────────

  DocumentReference<Map<String, dynamic>> _diaperLogsRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('diaperLogs').doc('logs');

  String _localDiaperLogsKey(String journeyId) =>
      'diaper_logs_${_cacheUid}_$journeyId';

  Map<String, dynamic> _normalizeDiaperEntry(Map<String, dynamic> raw) {
    final createdAtMs =
        (raw['createdAtMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final typeRaw = (raw['type'] ?? 'wet').toString().trim().toLowerCase();
    final type = switch (typeRaw) {
      'dirty' || 'stool' || 'poop' => 'dirty',
      'mixed' || 'both' => 'mixed',
      _ => 'wet',
    };
    final id = raw['id']?.toString().trim().isNotEmpty == true
        ? raw['id'].toString()
        : 'diaper_$createdAtMs';
    final at = DateTime.fromMillisecondsSinceEpoch(createdAtMs);
    final dateKey = raw['dateKey']?.toString().trim().isNotEmpty == true
        ? raw['dateKey'].toString()
        : dailyTaskDateKey(at);
    return <String, dynamic>{
      'id': id,
      'createdAtMs': createdAtMs,
      'dateKey': dateKey,
      'type': type,
      'rash': raw['rash'] == true,
      'note': (raw['note'] ?? '').toString().trim(),
    };
  }

  Map<String, dynamic> _normalizeDiaperDoc(Map<String, dynamic> raw) {
    final entries = <Map<String, dynamic>>[];
    final list = raw['entries'];
    if (list is List) {
      for (final item in list) {
        if (item is Map) {
          entries.add(_normalizeDiaperEntry(Map<String, dynamic>.from(item)));
        }
      }
    }
    entries.sort(
      (a, b) => ((b['createdAtMs'] as num?)?.toInt() ?? 0).compareTo(
        (a['createdAtMs'] as num?)?.toInt() ?? 0,
      ),
    );
    return <String, dynamic>{'entries': entries.take(120).toList()};
  }

  Future<Map<String, dynamic>> _readLocalDiaperLogs(String journeyId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localDiaperLogsKey(journeyId));
    if (raw == null || raw.isEmpty) {
      return _normalizeDiaperDoc(const {});
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return _normalizeDiaperDoc(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return _normalizeDiaperDoc(const {});
  }

  Future<void> _writeLocalDiaperLogs(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localDiaperLogsKey(journeyId), jsonEncode(data));
  }

  Future<Map<String, dynamic>> getDiaperLogs({
    required String journeyId,
  }) async {
    final local = await _readLocalDiaperLogs(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _diaperLogsRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeDiaperDoc(snap.data()!);
      await _writeLocalDiaperLogs(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> addDiaperLog({
    required String journeyId,
    required Map<String, dynamic> entry,
  }) async {
    final current = await getDiaperLogs(journeyId: journeyId);
    final next = <Map<String, dynamic>>[
      _normalizeDiaperEntry(entry),
      ...((current['entries'] as List?) ?? const []).whereType<Map>().map(
        (e) => Map<String, dynamic>.from(e),
      ),
    ];
    final data = _normalizeDiaperDoc({'entries': next});
    await _writeLocalDiaperLogs(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _diaperLogsRef(uid, journeyId).set({
      'journeyId': journeyId,
      'entries': data['entries'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteDiaperLog({
    required String journeyId,
    required String entryId,
  }) async {
    final current = await getDiaperLogs(journeyId: journeyId);
    final next = <Map<String, dynamic>>[
      for (final e in ((current['entries'] as List?) ?? const []))
        if (e is Map && e['id']?.toString() != entryId)
          Map<String, dynamic>.from(e),
    ];
    final data = _normalizeDiaperDoc({'entries': next});
    await _writeLocalDiaperLogs(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _diaperLogsRef(uid, journeyId).set({
      'journeyId': journeyId,
      'entries': data['entries'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ── Baby sleep session logs ───────────────────────────────────────────────

  DocumentReference<Map<String, dynamic>> _babySleepLogsRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('babySleepLogs').doc('logs');

  String _localBabySleepLogsKey(String journeyId) =>
      'baby_sleep_logs_${_cacheUid}_$journeyId';

  Map<String, dynamic> _normalizeBabySleepEntry(Map<String, dynamic> raw) {
    final endMs =
        (raw['endMs'] as num?)?.toInt() ??
        (raw['createdAtMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final durationMin = ((raw['durationMin'] as num?)?.toInt() ?? 30).clamp(
      1,
      720,
    );
    final startMs =
        (raw['startMs'] as num?)?.toInt() ?? (endMs - durationMin * 60 * 1000);
    final typeRaw = (raw['type'] ?? 'day').toString().trim().toLowerCase();
    final type = typeRaw == 'night' ? 'night' : 'day';
    final id = raw['id']?.toString().trim().isNotEmpty == true
        ? raw['id'].toString()
        : 'baby_sleep_$endMs';
    final at = DateTime.fromMillisecondsSinceEpoch(endMs);
    final dateKey = raw['dateKey']?.toString().trim().isNotEmpty == true
        ? raw['dateKey'].toString()
        : dailyTaskDateKey(at);
    return <String, dynamic>{
      'id': id,
      'createdAtMs': (raw['createdAtMs'] as num?)?.toInt() ?? endMs,
      'dateKey': dateKey,
      'type': type,
      'durationMin': durationMin,
      'startMs': startMs,
      'endMs': endMs,
      'note': (raw['note'] ?? '').toString().trim(),
    };
  }

  Map<String, dynamic> _normalizeBabySleepDoc(Map<String, dynamic> raw) {
    final entries = <Map<String, dynamic>>[];
    final list = raw['entries'];
    if (list is List) {
      for (final item in list) {
        if (item is Map) {
          entries.add(
            _normalizeBabySleepEntry(Map<String, dynamic>.from(item)),
          );
        }
      }
    }
    entries.sort(
      (a, b) => ((b['endMs'] as num?)?.toInt() ?? 0).compareTo(
        (a['endMs'] as num?)?.toInt() ?? 0,
      ),
    );
    final active = _normalizeBabySleepActive(raw['active']);
    return <String, dynamic>{
      'entries': entries.take(120).toList(),
      'active': ?active,
    };
  }

  Map<String, dynamic>? _normalizeBabySleepActive(dynamic raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);
    final startMs = (map['startMs'] as num?)?.toInt() ?? 0;
    if (startMs <= 0) return null;
    final type = map['type']?.toString() == 'night' ? 'night' : 'day';
    return <String, dynamic>{
      'startMs': startMs,
      'type': type,
      'note': (map['note'] ?? '').toString().trim(),
    };
  }

  Future<void> _writeBabySleepDoc(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    await _writeLocalBabySleepLogs(journeyId, data);
    final uid = _uid;
    if (uid == null) return;
    await _babySleepLogsRef(uid, journeyId).set({
      'journeyId': journeyId,
      'entries': data['entries'],
      'active': data['active'] ?? FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<Map<String, dynamic>> _readLocalBabySleepLogs(String journeyId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localBabySleepLogsKey(journeyId));
    if (raw == null || raw.isEmpty) {
      return _normalizeBabySleepDoc(const {});
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return _normalizeBabySleepDoc(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return _normalizeBabySleepDoc(const {});
  }

  Future<void> _writeLocalBabySleepLogs(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localBabySleepLogsKey(journeyId), jsonEncode(data));
  }

  Future<Map<String, dynamic>> getBabySleepLogs({
    required String journeyId,
  }) async {
    final local = await _readLocalBabySleepLogs(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _babySleepLogsRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeBabySleepDoc(snap.data()!);
      await _writeLocalBabySleepLogs(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> addBabySleepLog({
    required String journeyId,
    required Map<String, dynamic> entry,
  }) async {
    final current = await getBabySleepLogs(journeyId: journeyId);
    final next = <Map<String, dynamic>>[
      _normalizeBabySleepEntry(entry),
      ...((current['entries'] as List?) ?? const []).whereType<Map>().map(
        (e) => Map<String, dynamic>.from(e),
      ),
    ];
    final data = _normalizeBabySleepDoc({
      'entries': next,
      'active': ?current['active'],
    });
    await _writeBabySleepDoc(journeyId, data);
  }

  Future<void> updateBabySleepLog({
    required String journeyId,
    required Map<String, dynamic> entry,
  }) async {
    final id = entry['id']?.toString() ?? '';
    final current = await getBabySleepLogs(journeyId: journeyId);
    final next = <Map<String, dynamic>>[
      for (final e in ((current['entries'] as List?) ?? const []))
        if (e is Map)
          e['id']?.toString() == id
              ? _normalizeBabySleepEntry(entry)
              : Map<String, dynamic>.from(e),
    ];
    if (id.isNotEmpty && !next.any((e) => e['id']?.toString() == id)) {
      next.insert(0, _normalizeBabySleepEntry(entry));
    }
    final data = _normalizeBabySleepDoc({
      'entries': next,
      'active': ?current['active'],
    });
    await _writeBabySleepDoc(journeyId, data);
  }

  Future<void> setBabySleepActive({
    required String journeyId,
    required Map<String, dynamic> active,
  }) async {
    final current = await getBabySleepLogs(journeyId: journeyId);
    final data = _normalizeBabySleepDoc({
      'entries': current['entries'],
      'active': active,
    });
    await _writeBabySleepDoc(journeyId, data);
  }

  Future<void> clearBabySleepActive({required String journeyId}) async {
    final current = await getBabySleepLogs(journeyId: journeyId);
    final data = _normalizeBabySleepDoc({'entries': current['entries']});
    await _writeBabySleepDoc(journeyId, data);
  }

  Future<void> deleteBabySleepLog({
    required String journeyId,
    required String entryId,
  }) async {
    final current = await getBabySleepLogs(journeyId: journeyId);
    final next = <Map<String, dynamic>>[
      for (final e in ((current['entries'] as List?) ?? const []))
        if (e is Map && e['id']?.toString() != entryId)
          Map<String, dynamic>.from(e),
    ];
    final data = _normalizeBabySleepDoc({
      'entries': next,
      'active': ?current['active'],
    });
    await _writeBabySleepDoc(journeyId, data);
  }

  // ── Baby growth measurement logs ──────────────────────────────────────────

  DocumentReference<Map<String, dynamic>> _babyGrowthLogsRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('babyGrowthLogs').doc('logs');

  String _localBabyGrowthLogsKey(String journeyId) =>
      'baby_growth_logs_${_cacheUid}_$journeyId';

  Map<String, dynamic> _normalizeBabyGrowthEntry(Map<String, dynamic> raw) {
    final createdAtMs =
        (raw['createdAtMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final metricRaw = (raw['metric'] ?? 'weight')
        .toString()
        .trim()
        .toLowerCase();
    final metric = switch (metricRaw) {
      'height' || 'length' => 'height',
      'head' || 'head_circumference' || 'hc' => 'head',
      _ => 'weight',
    };
    final value = (raw['value'] as num?)?.toDouble() ?? 0.0;
    final id = raw['id']?.toString().trim().isNotEmpty == true
        ? raw['id'].toString()
        : 'growth_${metric}_$createdAtMs';
    final at = DateTime.fromMillisecondsSinceEpoch(createdAtMs);
    final dateKey = raw['dateKey']?.toString().trim().isNotEmpty == true
        ? raw['dateKey'].toString()
        : dailyTaskDateKey(at);
    return <String, dynamic>{
      'id': id,
      'createdAtMs': createdAtMs,
      'dateKey': dateKey,
      'metric': metric,
      'value': value,
      'note': (raw['note'] ?? '').toString().trim(),
    };
  }

  Map<String, dynamic> _normalizeBabyGrowthDoc(Map<String, dynamic> raw) {
    final entries = <Map<String, dynamic>>[];
    final list = raw['entries'];
    if (list is List) {
      for (final item in list) {
        if (item is Map) {
          entries.add(
            _normalizeBabyGrowthEntry(Map<String, dynamic>.from(item)),
          );
        }
      }
    }
    entries.sort(
      (a, b) => ((b['createdAtMs'] as num?)?.toInt() ?? 0).compareTo(
        (a['createdAtMs'] as num?)?.toInt() ?? 0,
      ),
    );
    return <String, dynamic>{'entries': entries.take(120).toList()};
  }

  Future<Map<String, dynamic>> _readLocalBabyGrowthLogs(
    String journeyId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localBabyGrowthLogsKey(journeyId));
    if (raw == null || raw.isEmpty) {
      return _normalizeBabyGrowthDoc(const {});
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return _normalizeBabyGrowthDoc(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return _normalizeBabyGrowthDoc(const {});
  }

  Future<void> _writeLocalBabyGrowthLogs(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localBabyGrowthLogsKey(journeyId), jsonEncode(data));
  }

  Future<Map<String, dynamic>> getBabyGrowthLogs({
    required String journeyId,
  }) async {
    final local = await _readLocalBabyGrowthLogs(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _babyGrowthLogsRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeBabyGrowthDoc(snap.data()!);
      await _writeLocalBabyGrowthLogs(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> addBabyGrowthLog({
    required String journeyId,
    required Map<String, dynamic> entry,
  }) async {
    final current = await getBabyGrowthLogs(journeyId: journeyId);
    final next = <Map<String, dynamic>>[
      _normalizeBabyGrowthEntry(entry),
      ...((current['entries'] as List?) ?? const []).whereType<Map>().map(
        (e) => Map<String, dynamic>.from(e),
      ),
    ];
    final data = _normalizeBabyGrowthDoc({'entries': next});
    await _writeLocalBabyGrowthLogs(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _babyGrowthLogsRef(uid, journeyId).set({
      'journeyId': journeyId,
      'entries': data['entries'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteBabyGrowthLog({
    required String journeyId,
    required String entryId,
  }) async {
    final current = await getBabyGrowthLogs(journeyId: journeyId);
    final next = <Map<String, dynamic>>[
      for (final e in ((current['entries'] as List?) ?? const []))
        if (e is Map && e['id']?.toString() != entryId)
          Map<String, dynamic>.from(e),
    ];
    final data = _normalizeBabyGrowthDoc({'entries': next});
    await _writeLocalBabyGrowthLogs(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _babyGrowthLogsRef(uid, journeyId).set({
      'journeyId': journeyId,
      'entries': data['entries'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ── Baby vaccine schedule ─────────────────────────────────────────────────

  /// Default EPI-style newborn schedule (dueDay = days after birth).
  static const List<Map<String, dynamic>> defaultBabyVaccineSchedule = [
    {
      'id': 'bcg',
      'name': 'BCG',
      'timing': 'Birth',
      'dueDay': 0,
      'iconKey': 'syringe',
    },
    {
      'id': 'opv0',
      'name': 'OPV (Dose 0)',
      'timing': 'At Birth',
      'dueDay': 0,
      'iconKey': 'drops',
    },
    {
      'id': 'hepb1',
      'name': 'Hepatitis B (Dose 1)',
      'timing': 'At Birth',
      'dueDay': 0,
      'iconKey': 'shield',
    },
    {
      'id': 'rota1',
      'name': 'Rotavirus (Dose 1)',
      'timing': '6 Weeks',
      'dueDay': 42,
      'iconKey': 'syringe',
    },
    {
      'id': 'penta1',
      'name': 'Pentavalent (Dose 1)',
      'timing': '6 Weeks',
      'dueDay': 42,
      'iconKey': 'medical',
    },
    {
      'id': 'opv1',
      'name': 'OPV (Dose 1)',
      'timing': '6 Weeks',
      'dueDay': 42,
      'iconKey': 'drops',
    },
    {
      'id': 'pcv1',
      'name': 'PCV (Dose 1)',
      'timing': '6 Weeks',
      'dueDay': 42,
      'iconKey': 'hospital',
    },
    {
      'id': 'rota2',
      'name': 'Rotavirus (Dose 2)',
      'timing': '10 Weeks',
      'dueDay': 70,
      'iconKey': 'syringe',
    },
    {
      'id': 'penta2',
      'name': 'Pentavalent (Dose 2)',
      'timing': '10 Weeks',
      'dueDay': 70,
      'iconKey': 'medical',
    },
    {
      'id': 'opv2',
      'name': 'OPV (Dose 2)',
      'timing': '10 Weeks',
      'dueDay': 70,
      'iconKey': 'drops',
    },
    {
      'id': 'pcv2',
      'name': 'PCV (Dose 2)',
      'timing': '10 Weeks',
      'dueDay': 70,
      'iconKey': 'hospital',
    },
    {
      'id': 'rota3',
      'name': 'Rotavirus (Dose 3)',
      'timing': '14 Weeks',
      'dueDay': 98,
      'iconKey': 'syringe',
    },
    {
      'id': 'penta3',
      'name': 'Pentavalent (Dose 3)',
      'timing': '14 Weeks',
      'dueDay': 98,
      'iconKey': 'medical',
    },
    {
      'id': 'opv3',
      'name': 'OPV (Dose 3)',
      'timing': '14 Weeks',
      'dueDay': 98,
      'iconKey': 'drops',
    },
    {
      'id': 'pcv3',
      'name': 'PCV (Dose 3)',
      'timing': '14 Weeks',
      'dueDay': 98,
      'iconKey': 'hospital',
    },
    {
      'id': 'measles1',
      'name': 'Measles (Dose 1)',
      'timing': '9 Months',
      'dueDay': 274,
      'iconKey': 'virus',
    },
  ];

  DocumentReference<Map<String, dynamic>> _babyVaccineLogsRef(
    String uid,
    String journeyId,
  ) =>
      _journeyRef(uid, journeyId).collection('babyVaccineLogs').doc('schedule');

  String _localBabyVaccineLogsKey(String journeyId) =>
      'baby_vaccine_logs_${_cacheUid}_$journeyId';

  Map<String, dynamic> _normalizeVaccineItem(Map<String, dynamic> raw) {
    final id = raw['id']?.toString().trim().isNotEmpty == true
        ? raw['id'].toString()
        : 'vax_${DateTime.now().millisecondsSinceEpoch}';
    final statusRaw = (raw['status'] ?? 'upcoming')
        .toString()
        .trim()
        .toLowerCase();
    final status = switch (statusRaw) {
      'completed' || 'done' => 'completed',
      'missed' => 'missed',
      _ => 'upcoming',
    };
    final dateMs = (raw['dateMs'] as num?)?.toInt();
    final hour = (raw['hour'] as num?)?.toInt();
    final minute = (raw['minute'] as num?)?.toInt();
    return <String, dynamic>{
      'id': id,
      'name': (raw['name'] ?? 'Vaccine').toString().trim(),
      'timing': (raw['timing'] ?? '').toString().trim(),
      'dueDay': ((raw['dueDay'] as num?)?.toInt() ?? 0).clamp(0, 2000),
      'iconKey': (raw['iconKey'] ?? 'syringe').toString(),
      'status': status,
      'completedAtMs': (raw['completedAtMs'] as num?)?.toInt(),
      'note': (raw['note'] ?? '').toString().trim(),
      'clinic': (raw['clinic'] ?? '').toString().trim(),
      'dose': (raw['dose'] ?? '').toString().trim(),
      'custom': raw['custom'] == true,
      'reminderEnabled': raw['reminderEnabled'] == true,
      'remindBeforeDays': ((raw['remindBeforeDays'] as num?)?.toInt() ?? 1)
          .clamp(0, 14),
      'dateMs': ?dateMs,
      'hour': ?hour,
      'minute': ?minute,
    };
  }

  List<Map<String, dynamic>> _mergeVaccineSchedule(
    List<Map<String, dynamic>> saved,
  ) {
    final byId = <String, Map<String, dynamic>>{
      for (final e in saved)
        if ((e['id']?.toString() ?? '').isNotEmpty) e['id'].toString(): e,
    };
    return [
      for (final template in defaultBabyVaccineSchedule)
        _normalizeVaccineItem({
          ...template,
          if (byId[template['id']] != null) ...byId[template['id']]!,
          // Keep template name/timing/dueDay as source of truth for labels.
          'name': template['name'],
          'timing': template['timing'],
          'dueDay': template['dueDay'],
          'iconKey': template['iconKey'],
        }),
    ];
  }

  Map<String, dynamic> _normalizeVaccineDoc(Map<String, dynamic> raw) {
    final items = <Map<String, dynamic>>[];
    final list = raw['items'];
    if (list is List) {
      for (final item in list) {
        if (item is Map) {
          items.add(_normalizeVaccineItem(Map<String, dynamic>.from(item)));
        }
      }
    }
    items.sort((a, b) {
      final aMs = (a['dateMs'] as num?)?.toInt() ?? 0;
      final bMs = (b['dateMs'] as num?)?.toInt() ?? 0;
      if (aMs != bMs) return aMs.compareTo(bMs);
      return ((a['dueDay'] as num?)?.toInt() ?? 0).compareTo(
        (b['dueDay'] as num?)?.toInt() ?? 0,
      );
    });
    return <String, dynamic>{'items': items};
  }

  Future<void> saveBabyVaccineItems({
    required String journeyId,
    required List<Map<String, dynamic>> items,
  }) async {
    final data = _normalizeVaccineDoc({'items': items});
    await _writeLocalBabyVaccineLogs(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _babyVaccineLogsRef(uid, journeyId).set({
      'journeyId': journeyId,
      'items': data['items'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteBabyVaccineItem({
    required String journeyId,
    required String vaccineId,
  }) async {
    final current = await getBabyVaccineSchedule(journeyId: journeyId);
    final next = <Map<String, dynamic>>[
      for (final e in ((current['items'] as List?) ?? const []))
        if (e is Map && e['id']?.toString() != vaccineId)
          Map<String, dynamic>.from(e),
    ];
    await saveBabyVaccineItems(journeyId: journeyId, items: next);
  }

  Future<Map<String, dynamic>> _readLocalBabyVaccineLogs(
    String journeyId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localBabyVaccineLogsKey(journeyId));
    if (raw == null || raw.isEmpty) {
      return <String, dynamic>{'items': _mergeVaccineSchedule(const [])};
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return _normalizeVaccineDoc(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return _normalizeVaccineDoc(const {});
  }

  Future<void> _writeLocalBabyVaccineLogs(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localBabyVaccineLogsKey(journeyId),
      jsonEncode(data),
    );
  }

  Future<Map<String, dynamic>> getBabyVaccineSchedule({
    required String journeyId,
  }) async {
    final local = await _readLocalBabyVaccineLogs(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _babyVaccineLogsRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeVaccineDoc(snap.data()!);
      await _writeLocalBabyVaccineLogs(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> updateBabyVaccineStatus({
    required String journeyId,
    required String vaccineId,
    required String status,
    String? note,
  }) async {
    final current = await getBabyVaccineSchedule(journeyId: journeyId);
    final statusNorm = switch (status.trim().toLowerCase()) {
      'completed' || 'done' => 'completed',
      'missed' => 'missed',
      _ => 'upcoming',
    };
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final next = <Map<String, dynamic>>[
      for (final e in ((current['items'] as List?) ?? const []))
        if (e is Map)
          e['id']?.toString() == vaccineId
              ? _normalizeVaccineItem({
                  ...Map<String, dynamic>.from(e),
                  'status': statusNorm,
                  'completedAtMs': statusNorm == 'completed'
                      ? nowMs
                      : e['completedAtMs'],
                  'note': ?note,
                })
              : _normalizeVaccineItem(Map<String, dynamic>.from(e)),
    ];
    await saveBabyVaccineItems(journeyId: journeyId, items: next);
  }

  // ── Baby tummy time sessions ──────────────────────────────────────────────

  DocumentReference<Map<String, dynamic>> _babyTummyLogsRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('babyTummyLogs').doc('logs');

  String _localBabyTummyLogsKey(String journeyId) =>
      'baby_tummy_logs_${_cacheUid}_$journeyId';

  Map<String, dynamic> _normalizeTummyEntry(Map<String, dynamic> raw) {
    final createdAtMs =
        (raw['createdAtMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final durationSec = ((raw['durationSec'] as num?)?.toInt() ?? 0).clamp(
      0,
      60 * 60,
    );
    final id = raw['id']?.toString().trim().isNotEmpty == true
        ? raw['id'].toString()
        : 'tummy_$createdAtMs';
    final at = DateTime.fromMillisecondsSinceEpoch(createdAtMs);
    final dateKey = raw['dateKey']?.toString().trim().isNotEmpty == true
        ? raw['dateKey'].toString()
        : dailyTaskDateKey(at);
    return <String, dynamic>{
      'id': id,
      'createdAtMs': createdAtMs,
      'dateKey': dateKey,
      'durationSec': durationSec,
      'note': (raw['note'] ?? '').toString().trim(),
    };
  }

  Map<String, dynamic> _normalizeTummyDoc(Map<String, dynamic> raw) {
    final entries = <Map<String, dynamic>>[];
    final list = raw['entries'];
    if (list is List) {
      for (final item in list) {
        if (item is Map) {
          entries.add(_normalizeTummyEntry(Map<String, dynamic>.from(item)));
        }
      }
    }
    entries.sort(
      (a, b) => ((b['createdAtMs'] as num?)?.toInt() ?? 0).compareTo(
        (a['createdAtMs'] as num?)?.toInt() ?? 0,
      ),
    );
    return <String, dynamic>{'entries': entries.take(120).toList()};
  }

  Future<Map<String, dynamic>> _readLocalBabyTummyLogs(String journeyId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localBabyTummyLogsKey(journeyId));
    if (raw == null || raw.isEmpty) {
      return _normalizeTummyDoc(const {});
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return _normalizeTummyDoc(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return _normalizeTummyDoc(const {});
  }

  Future<void> _writeLocalBabyTummyLogs(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localBabyTummyLogsKey(journeyId), jsonEncode(data));
  }

  Future<Map<String, dynamic>> getBabyTummyLogs({
    required String journeyId,
  }) async {
    final local = await _readLocalBabyTummyLogs(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _babyTummyLogsRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeTummyDoc(snap.data()!);
      await _writeLocalBabyTummyLogs(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> addBabyTummyLog({
    required String journeyId,
    required Map<String, dynamic> entry,
  }) async {
    final current = await getBabyTummyLogs(journeyId: journeyId);
    final next = <Map<String, dynamic>>[
      _normalizeTummyEntry(entry),
      ...((current['entries'] as List?) ?? const []).whereType<Map>().map(
        (e) => Map<String, dynamic>.from(e),
      ),
    ];
    final data = _normalizeTummyDoc({'entries': next});
    await _writeLocalBabyTummyLogs(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _babyTummyLogsRef(uid, journeyId).set({
      'journeyId': journeyId,
      'entries': data['entries'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteBabyTummyLog({
    required String journeyId,
    required String entryId,
  }) async {
    final current = await getBabyTummyLogs(journeyId: journeyId);
    final next = <Map<String, dynamic>>[
      for (final e in ((current['entries'] as List?) ?? const []))
        if (e is Map && e['id']?.toString() != entryId)
          Map<String, dynamic>.from(e),
    ];
    final data = _normalizeTummyDoc({'entries': next});
    await _writeLocalBabyTummyLogs(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _babyTummyLogsRef(uid, journeyId).set({
      'journeyId': journeyId,
      'entries': data['entries'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ── Daily mood check-in ───────────────────────────────────────────────────

  DocumentReference<Map<String, dynamic>> _moodCheckinRef(
    String uid,
    String journeyId,
    String dateKey,
  ) => _journeyRef(uid, journeyId).collection('moodCheckins').doc(dateKey);

  String _localMoodCheckinKey(String journeyId, String dateKey) =>
      'mood_checkin_${_cacheUid}_${journeyId}_$dateKey';

  Map<String, dynamic> _normalizeMoodCheckin(
    Map<String, dynamic> raw, {
    required String dateKey,
  }) {
    return <String, dynamic>{
      'dateKey': dateKey,
      'moodIndex': ((raw['moodIndex'] as num?)?.toInt() ?? 2).clamp(0, 4),
      'moodLabel': (raw['moodLabel'] ?? '').toString().trim(),
      'pain': ((raw['pain'] as num?)?.toInt() ?? 0).clamp(0, 10),
      'energy': ((raw['energy'] as num?)?.toInt() ?? 3).clamp(1, 5),
      'sleepIndex': ((raw['sleepIndex'] as num?)?.toInt() ?? 2).clamp(0, 3),
      'sleepLabel': (raw['sleepLabel'] ?? '').toString().trim(),
      'note': (raw['note'] ?? '').toString().trim(),
      'createdAtMs':
          (raw['createdAtMs'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
      'updatedAtMs':
          (raw['updatedAtMs'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
    };
  }

  Future<Map<String, dynamic>?> _readLocalMoodCheckin(
    String journeyId,
    String dateKey,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localMoodCheckinKey(journeyId, dateKey));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return _normalizeMoodCheckin(
          Map<String, dynamic>.from(decoded),
          dateKey: dateKey,
        );
      }
    } catch (_) {}
    return null;
  }

  Future<void> _writeLocalMoodCheckin(
    String journeyId,
    String dateKey,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localMoodCheckinKey(journeyId, dateKey),
      jsonEncode(data),
    );
  }

  Future<Map<String, dynamic>?> getDailyMoodCheckin({
    required String journeyId,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final local = await _readLocalMoodCheckin(journeyId, key);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _moodCheckinRef(uid, journeyId, key).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeMoodCheckin(snap.data()!, dateKey: key);
      await _writeLocalMoodCheckin(journeyId, key, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveDailyMoodCheckin({
    required String journeyId,
    required Map<String, dynamic> entry,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final now = DateTime.now().millisecondsSinceEpoch;
    final data = _normalizeMoodCheckin({
      ...entry,
      'dateKey': key,
      'createdAtMs': entry['createdAtMs'] ?? now,
      'updatedAtMs': now,
    }, dateKey: key);
    await _writeLocalMoodCheckin(journeyId, key, data);

    final uid = _uid;
    if (uid == null) return;
    await _moodCheckinRef(uid, journeyId, key).set({
      'journeyId': journeyId,
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ── Baby temperature logs ─────────────────────────────────────────────────

  DocumentReference<Map<String, dynamic>> _babyTempLogsRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('babyTempLogs').doc('logs');

  String _localBabyTempLogsKey(String journeyId) =>
      'baby_temp_logs_${_cacheUid}_$journeyId';

  Map<String, dynamic> _normalizeTempEntry(Map<String, dynamic> raw) {
    final createdAtMs =
        (raw['createdAtMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final tempC = ((raw['tempC'] as num?)?.toDouble() ?? 36.6).clamp(
      34.0,
      42.0,
    );
    final id = raw['id']?.toString().trim().isNotEmpty == true
        ? raw['id'].toString()
        : 'temp_$createdAtMs';
    final at = DateTime.fromMillisecondsSinceEpoch(createdAtMs);
    final dateKey = raw['dateKey']?.toString().trim().isNotEmpty == true
        ? raw['dateKey'].toString()
        : dailyTaskDateKey(at);
    final method = (raw['method'] ?? '').toString().trim();
    return <String, dynamic>{
      'id': id,
      'createdAtMs': createdAtMs,
      'dateKey': dateKey,
      'tempC': double.parse(tempC.toStringAsFixed(1)),
      'note': (raw['note'] ?? '').toString().trim(),
      if (method.isNotEmpty) 'method': method,
    };
  }

  Map<String, dynamic> _normalizeTempDoc(Map<String, dynamic> raw) {
    final entries = <Map<String, dynamic>>[];
    final list = raw['entries'];
    if (list is List) {
      for (final item in list) {
        if (item is Map) {
          entries.add(_normalizeTempEntry(Map<String, dynamic>.from(item)));
        }
      }
    }
    entries.sort(
      (a, b) => ((b['createdAtMs'] as num?)?.toInt() ?? 0).compareTo(
        (a['createdAtMs'] as num?)?.toInt() ?? 0,
      ),
    );
    return <String, dynamic>{'entries': entries.take(120).toList()};
  }

  Future<Map<String, dynamic>> _readLocalBabyTempLogs(String journeyId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localBabyTempLogsKey(journeyId));
    if (raw == null || raw.isEmpty) {
      return _normalizeTempDoc(const {});
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return _normalizeTempDoc(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return _normalizeTempDoc(const {});
  }

  Future<void> _writeLocalBabyTempLogs(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localBabyTempLogsKey(journeyId), jsonEncode(data));
  }

  Future<Map<String, dynamic>> getBabyTempLogs({
    required String journeyId,
  }) async {
    final local = await _readLocalBabyTempLogs(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _babyTempLogsRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeTempDoc(snap.data()!);
      await _writeLocalBabyTempLogs(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> addBabyTempLog({
    required String journeyId,
    required Map<String, dynamic> entry,
  }) async {
    final current = await getBabyTempLogs(journeyId: journeyId);
    final next = <Map<String, dynamic>>[
      _normalizeTempEntry(entry),
      ...((current['entries'] as List?) ?? const []).whereType<Map>().map(
        (e) => Map<String, dynamic>.from(e),
      ),
    ];
    final data = _normalizeTempDoc({'entries': next});
    await _writeLocalBabyTempLogs(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _babyTempLogsRef(uid, journeyId).set({
      'journeyId': journeyId,
      'entries': data['entries'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updateBabyTempLog({
    required String journeyId,
    required Map<String, dynamic> entry,
  }) async {
    final current = await getBabyTempLogs(journeyId: journeyId);
    final normalized = _normalizeTempEntry(entry);
    final id = normalized['id']?.toString();
    final next = <Map<String, dynamic>>[
      normalized,
      for (final e in ((current['entries'] as List?) ?? const []))
        if (e is Map && e['id']?.toString() != id) Map<String, dynamic>.from(e),
    ];
    final data = _normalizeTempDoc({'entries': next});
    await _writeLocalBabyTempLogs(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _babyTempLogsRef(uid, journeyId).set({
      'journeyId': journeyId,
      'entries': data['entries'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteBabyTempLog({
    required String journeyId,
    required String entryId,
  }) async {
    final current = await getBabyTempLogs(journeyId: journeyId);
    final next = <Map<String, dynamic>>[
      for (final e in ((current['entries'] as List?) ?? const []))
        if (e is Map && e['id']?.toString() != entryId)
          Map<String, dynamic>.from(e),
    ];
    final data = _normalizeTempDoc({'entries': next});
    await _writeLocalBabyTempLogs(journeyId, data);

    final uid = _uid;
    if (uid == null) return;
    await _babyTempLogsRef(uid, journeyId).set({
      'journeyId': journeyId,
      'entries': data['entries'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  DocumentReference<Map<String, dynamic>> _weightSettingsRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('weight').doc('settings');

  DocumentReference<Map<String, dynamic>> _weightLogRef(
    String uid,
    String journeyId,
    String dateKey,
  ) => _journeyRef(uid, journeyId).collection('weight').doc(dateKey);

  String _localWeightSettingsKey(String journeyId) =>
      'weight_settings_${_cacheUid}_$journeyId';

  String _localWeightLogKey(String journeyId, String dateKey) =>
      'weight_log_${_cacheUid}_${journeyId}_$dateKey';

  String _localWeightIndexKey(String journeyId) =>
      'weight_index_${_cacheUid}_$journeyId';

  Map<String, dynamic> _normalizeWeightSettings(Map<String, dynamic> raw) {
    return <String, dynamic>{
      'startingWeightKg': (raw['startingWeightKg'] as num?)?.toDouble() ?? 0,
      'goalMinGainKg': (raw['goalMinGainKg'] as num?)?.toDouble() ?? 5.0,
      'goalMaxGainKg': (raw['goalMaxGainKg'] as num?)?.toDouble() ?? 11.5,
      'unit': raw['unit']?.toString() ?? 'kg',
    };
  }

  Map<String, dynamic> _normalizeWeightLog(
    Map<String, dynamic> raw, {
    required String dateKey,
  }) {
    final hour = (raw['hour'] as num?)?.toInt();
    final minute = (raw['minute'] as num?)?.toInt();
    return <String, dynamic>{
      'date': raw['date']?.toString() ?? dateKey,
      'weightKg': (raw['weightKg'] as num?)?.toDouble() ?? 0,
      'note': raw['note']?.toString() ?? '',
      if (hour != null) 'hour': hour.clamp(0, 23),
      if (minute != null) 'minute': minute.clamp(0, 59),
    };
  }

  Future<void> _writeLocalWeightLog(
    String journeyId,
    String dateKey,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localWeightLogKey(journeyId, dateKey),
      jsonEncode(data),
    );
    final indexRaw = prefs.getString(_localWeightIndexKey(journeyId));
    final index = <String>{};
    if (indexRaw != null && indexRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(indexRaw);
        if (decoded is List) {
          index.addAll(decoded.map((e) => e.toString()));
        }
      } catch (_) {}
    }
    index.add(dateKey);
    await prefs.setString(
      _localWeightIndexKey(journeyId),
      jsonEncode(index.toList()..sort()),
    );
  }

  Future<void> _removeLocalWeightLog(String journeyId, String dateKey) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_localWeightLogKey(journeyId, dateKey));
    final indexRaw = prefs.getString(_localWeightIndexKey(journeyId));
    if (indexRaw == null || indexRaw.isEmpty) return;
    try {
      final decoded = jsonDecode(indexRaw);
      if (decoded is! List) return;
      final index = [
        for (final e in decoded)
          if (e.toString() != dateKey) e.toString(),
      ]..sort();
      await prefs.setString(_localWeightIndexKey(journeyId), jsonEncode(index));
    } catch (_) {}
  }

  Future<Map<String, dynamic>> getWeightSettings({
    required String journeyId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final localRaw = prefs.getString(_localWeightSettingsKey(journeyId));
    var local = _normalizeWeightSettings(const {});
    if (localRaw != null && localRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(localRaw);
        if (decoded is Map) {
          local = _normalizeWeightSettings(Map<String, dynamic>.from(decoded));
        }
      } catch (_) {}
    }

    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _weightSettingsRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeWeightSettings(snap.data()!);
      await prefs.setString(
        _localWeightSettingsKey(journeyId),
        jsonEncode(remote),
      );
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveWeightSettings({
    required String journeyId,
    required Map<String, dynamic> settings,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    final cleaned = _normalizeWeightSettings(settings);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localWeightSettingsKey(journeyId),
      jsonEncode(cleaned),
    );

    await _weightSettingsRef(uid, journeyId).set({
      'journeyId': journeyId,
      ...cleaned,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<List<Map<String, dynamic>>> getWeightLogs({
    required String journeyId,
    int limit = 90,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final indexRaw = prefs.getString(_localWeightIndexKey(journeyId));
    final localKeys = <String>[];
    if (indexRaw != null && indexRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(indexRaw);
        if (decoded is List) {
          localKeys.addAll(decoded.map((e) => e.toString()));
        }
      } catch (_) {}
    }
    localKeys.sort();

    final localLogs = <Map<String, dynamic>>[];
    for (final key in localKeys) {
      final raw = prefs.getString(_localWeightLogKey(journeyId, key));
      if (raw == null || raw.isEmpty) continue;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          localLogs.add(
            _normalizeWeightLog(
              Map<String, dynamic>.from(decoded),
              dateKey: key,
            ),
          );
        }
      } catch (_) {}
    }

    final uid = _uid;
    if (uid == null) {
      return localLogs.length > limit
          ? localLogs.sublist(localLogs.length - limit)
          : localLogs;
    }

    try {
      final snap = await _journeyRef(uid, journeyId)
          .collection('weight')
          .orderBy(FieldPath.documentId, descending: true)
          .limit(limit + 5)
          .get();

      final remoteLogs = <Map<String, dynamic>>[];
      for (final doc in snap.docs) {
        if (doc.id == 'settings') continue;
        if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(doc.id)) continue;
        final normalized = _normalizeWeightLog(doc.data(), dateKey: doc.id);
        if (normalized['weightKg'] <= 0) continue;
        remoteLogs.add(normalized);
        await _writeLocalWeightLog(journeyId, doc.id, normalized);
      }
      remoteLogs.sort(
        (a, b) => (a['date'] as String).compareTo(b['date'] as String),
      );
      return remoteLogs.length > limit
          ? remoteLogs.sublist(remoteLogs.length - limit)
          : remoteLogs;
    } catch (_) {
      return localLogs.length > limit
          ? localLogs.sublist(localLogs.length - limit)
          : localLogs;
    }
  }

  Future<void> saveWeightLog({
    required String journeyId,
    required double weightKg,
    String? dateKey,
    String note = '',
    int? hour,
    int? minute,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    final key = dateKey ?? dailyTaskDateKey();
    final cleaned = _normalizeWeightLog({
      'date': key,
      'weightKg': weightKg,
      'note': note,
      'hour': ?hour,
      'minute': ?minute,
    }, dateKey: key);

    await _writeLocalWeightLog(journeyId, key, cleaned);

    await _weightLogRef(uid, journeyId, key).set({
      'journeyId': journeyId,
      ...cleaned,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteWeightLog({
    required String journeyId,
    required String dateKey,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    await _removeLocalWeightLog(journeyId, dateKey);
    await _weightLogRef(uid, journeyId, dateKey).delete();
  }

  // ── Baby Growth ──────────────────────────────────────────────────────────

  DocumentReference<Map<String, dynamic>> _babyGrowthRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('babyGrowth').doc('progress');

  String _localBabyGrowthKey(String journeyId) =>
      'baby_growth_${_cacheUid}_$journeyId';

  Map<String, dynamic> _normalizeBabyGrowthProgress(Map<String, dynamic> raw) {
    final lastViewedWeek = ((raw['lastViewedWeek'] as num?)?.toInt() ?? 12)
        .clamp(1, 40);
    final bookmarksRaw = raw['bookmarkedWeeks'];
    final bookmarks = <int>{};
    if (bookmarksRaw is List) {
      for (final item in bookmarksRaw) {
        final w = (item as num?)?.toInt();
        if (w != null) bookmarks.add(w.clamp(1, 40));
      }
    }
    final notesRaw = raw['notesByWeek'];
    final notesByWeek = <String, String>{};
    if (notesRaw is Map) {
      notesRaw.forEach((key, value) {
        final text = value?.toString().trim() ?? '';
        if (text.isNotEmpty) notesByWeek[key.toString()] = text;
      });
    }
    final entriesRaw = raw['entries'];
    final entries = <Map<String, dynamic>>[];
    if (entriesRaw is List) {
      for (final item in entriesRaw) {
        if (item is Map) {
          entries.add(
            _normalizeBabyGrowthEntry(Map<String, dynamic>.from(item)),
          );
        }
      }
    }
    entries.sort(
      (a, b) => ((b['createdAtMs'] as num?)?.toInt() ?? 0).compareTo(
        (a['createdAtMs'] as num?)?.toInt() ?? 0,
      ),
    );
    return <String, dynamic>{
      'lastViewedWeek': lastViewedWeek,
      'bookmarkedWeeks': bookmarks.toList()..sort(),
      'notesByWeek': notesByWeek,
      'entries': entries,
    };
  }

  Future<Map<String, dynamic>> _readLocalBabyGrowth(String journeyId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localBabyGrowthKey(journeyId));
    if (raw == null || raw.isEmpty) {
      return _normalizeBabyGrowthProgress(const {});
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return _normalizeBabyGrowthProgress(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return _normalizeBabyGrowthProgress(const {});
  }

  Future<void> _writeLocalBabyGrowth(
    String journeyId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localBabyGrowthKey(journeyId), jsonEncode(data));
  }

  /// Baby Growth progress: last viewed week, bookmarks, notes, scan entries.
  Future<Map<String, dynamic>> getBabyGrowthProgress({
    required String journeyId,
  }) async {
    final local = await _readLocalBabyGrowth(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _babyGrowthRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeBabyGrowthProgress(snap.data()!);
      await _writeLocalBabyGrowth(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveBabyGrowthProgress({
    required String journeyId,
    required int lastViewedWeek,
    required List<int> bookmarkedWeeks,
    required Map<String, String> notesByWeek,
    required List<Map<String, dynamic>> entries,
  }) async {
    final data = _normalizeBabyGrowthProgress({
      'lastViewedWeek': lastViewedWeek,
      'bookmarkedWeeks': bookmarkedWeeks,
      'notesByWeek': notesByWeek,
      'entries': entries,
    });
    await _writeLocalBabyGrowth(journeyId, data);

    final uid = _uid;
    if (uid == null) return;

    await _babyGrowthRef(uid, journeyId).set({
      'journeyId': journeyId,
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> setBabyGrowthViewedWeek({
    required String journeyId,
    required int week,
  }) async {
    final current = await getBabyGrowthProgress(journeyId: journeyId);
    await saveBabyGrowthProgress(
      journeyId: journeyId,
      lastViewedWeek: week.clamp(1, 40),
      bookmarkedWeeks: List<int>.from(
        (current['bookmarkedWeeks'] as List?) ?? const [],
      ),
      notesByWeek: Map<String, String>.from(
        (current['notesByWeek'] as Map?)?.map(
              (k, v) => MapEntry(k.toString(), v.toString()),
            ) ??
            const {},
      ),
      entries: [
        for (final e in (current['entries'] as List?) ?? const [])
          if (e is Map) Map<String, dynamic>.from(e),
      ],
    );
  }

  Future<void> toggleBabyGrowthBookmark({
    required String journeyId,
    required int week,
  }) async {
    final current = await getBabyGrowthProgress(journeyId: journeyId);
    final bookmarks = <int>{
      for (final w in (current['bookmarkedWeeks'] as List?) ?? const [])
        if (w is num) w.toInt(),
    };
    final clamped = week.clamp(1, 40);
    if (bookmarks.contains(clamped)) {
      bookmarks.remove(clamped);
    } else {
      bookmarks.add(clamped);
    }
    await saveBabyGrowthProgress(
      journeyId: journeyId,
      lastViewedWeek: (current['lastViewedWeek'] as num?)?.toInt() ?? clamped,
      bookmarkedWeeks: bookmarks.toList()..sort(),
      notesByWeek: Map<String, String>.from(
        (current['notesByWeek'] as Map?)?.map(
              (k, v) => MapEntry(k.toString(), v.toString()),
            ) ??
            const {},
      ),
      entries: [
        for (final e in (current['entries'] as List?) ?? const [])
          if (e is Map) Map<String, dynamic>.from(e),
      ],
    );
  }

  Future<void> saveBabyGrowthWeekNote({
    required String journeyId,
    required int week,
    required String note,
  }) async {
    final current = await getBabyGrowthProgress(journeyId: journeyId);
    final notes = Map<String, String>.from(
      (current['notesByWeek'] as Map?)?.map(
            (k, v) => MapEntry(k.toString(), v.toString()),
          ) ??
          const {},
    );
    final key = '${week.clamp(1, 40)}';
    final cleaned = note.trim();
    if (cleaned.isEmpty) {
      notes.remove(key);
    } else {
      notes[key] = cleaned;
    }
    await saveBabyGrowthProgress(
      journeyId: journeyId,
      lastViewedWeek:
          (current['lastViewedWeek'] as num?)?.toInt() ?? week.clamp(1, 40),
      bookmarkedWeeks: List<int>.from(
        (current['bookmarkedWeeks'] as List?) ?? const [],
      ),
      notesByWeek: notes,
      entries: [
        for (final e in (current['entries'] as List?) ?? const [])
          if (e is Map) Map<String, dynamic>.from(e),
      ],
    );
  }

  Future<void> addBabyGrowthEntry({
    required String journeyId,
    required Map<String, dynamic> entry,
  }) async {
    final current = await getBabyGrowthProgress(journeyId: journeyId);
    final normalized = _normalizeBabyGrowthEntry(entry);
    final entries = <Map<String, dynamic>>[
      normalized,
      for (final e in (current['entries'] as List?) ?? const [])
        if (e is Map) Map<String, dynamic>.from(e),
    ];
    await saveBabyGrowthProgress(
      journeyId: journeyId,
      lastViewedWeek:
          (current['lastViewedWeek'] as num?)?.toInt() ??
          (normalized['week'] as int),
      bookmarkedWeeks: List<int>.from(
        (current['bookmarkedWeeks'] as List?) ?? const [],
      ),
      notesByWeek: Map<String, String>.from(
        (current['notesByWeek'] as Map?)?.map(
              (k, v) => MapEntry(k.toString(), v.toString()),
            ) ??
            const {},
      ),
      entries: entries,
    );
  }

  Future<void> deleteBabyGrowthEntry({
    required String journeyId,
    required String entryId,
  }) async {
    final current = await getBabyGrowthProgress(journeyId: journeyId);
    final entries = [
      for (final e in (current['entries'] as List?) ?? const [])
        if (e is Map && e['id']?.toString() != entryId)
          Map<String, dynamic>.from(e),
    ];
    await saveBabyGrowthProgress(
      journeyId: journeyId,
      lastViewedWeek: (current['lastViewedWeek'] as num?)?.toInt() ?? 12,
      bookmarkedWeeks: List<int>.from(
        (current['bookmarkedWeeks'] as List?) ?? const [],
      ),
      notesByWeek: Map<String, String>.from(
        (current['notesByWeek'] as Map?)?.map(
              (k, v) => MapEntry(k.toString(), v.toString()),
            ) ??
            const {},
      ),
      entries: entries,
    );
  }

  DocumentReference<Map<String, dynamic>> _bpReadingRef(
    String uid,
    String journeyId,
    String readingId,
  ) => _journeyRef(uid, journeyId).collection('bp').doc(readingId);

  String _localBpReadingKey(String journeyId, String readingId) =>
      'bp_reading_${_cacheUid}_${journeyId}_$readingId';

  String _localBpIndexKey(String journeyId) =>
      'bp_index_${_cacheUid}_$journeyId';

  Map<String, dynamic> _normalizeBpReading(
    Map<String, dynamic> raw, {
    required String readingId,
  }) {
    DateTime takenAt = DateTime.now();
    final takenRaw = raw['takenAt'];
    if (takenRaw is Timestamp) {
      takenAt = takenRaw.toDate();
    } else if (takenRaw is String && takenRaw.isNotEmpty) {
      takenAt = DateTime.tryParse(takenRaw) ?? takenAt;
    } else if (takenRaw is int) {
      takenAt = DateTime.fromMillisecondsSinceEpoch(takenRaw);
    }

    return <String, dynamic>{
      'id': raw['id']?.toString() ?? readingId,
      'systolic': (raw['systolic'] as num?)?.toInt() ?? 0,
      'diastolic': (raw['diastolic'] as num?)?.toInt() ?? 0,
      'pulse': (raw['pulse'] as num?)?.toInt() ?? 0,
      'note': raw['note']?.toString() ?? '',
      'takenAt': takenAt.toIso8601String(),
      'takenAtMs': takenAt.millisecondsSinceEpoch,
    };
  }

  Future<void> _writeLocalBpReading(
    String journeyId,
    String readingId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localBpReadingKey(journeyId, readingId),
      jsonEncode(data),
    );
    final indexRaw = prefs.getString(_localBpIndexKey(journeyId));
    final index = <String>{};
    if (indexRaw != null && indexRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(indexRaw);
        if (decoded is List) {
          index.addAll(decoded.map((e) => e.toString()));
        }
      } catch (_) {}
    }
    index.add(readingId);
    await prefs.setString(
      _localBpIndexKey(journeyId),
      jsonEncode(index.toList()..sort()),
    );
  }

  Future<void> _removeLocalBpReading(String journeyId, String readingId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_localBpReadingKey(journeyId, readingId));
    final indexRaw = prefs.getString(_localBpIndexKey(journeyId));
    if (indexRaw == null || indexRaw.isEmpty) return;
    try {
      final decoded = jsonDecode(indexRaw);
      if (decoded is! List) return;
      final index = [
        for (final e in decoded)
          if (e.toString() != readingId) e.toString(),
      ]..sort();
      await prefs.setString(_localBpIndexKey(journeyId), jsonEncode(index));
    } catch (_) {}
  }

  Future<List<Map<String, dynamic>>> getBpReadings({
    required String journeyId,
    int limit = 60,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final indexRaw = prefs.getString(_localBpIndexKey(journeyId));
    final localKeys = <String>[];
    if (indexRaw != null && indexRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(indexRaw);
        if (decoded is List) {
          localKeys.addAll(decoded.map((e) => e.toString()));
        }
      } catch (_) {}
    }

    final localReadings = <Map<String, dynamic>>[];
    for (final key in localKeys) {
      final raw = prefs.getString(_localBpReadingKey(journeyId, key));
      if (raw == null || raw.isEmpty) continue;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          final normalized = _normalizeBpReading(
            Map<String, dynamic>.from(decoded),
            readingId: key,
          );
          if ((normalized['systolic'] as int) > 0 &&
              (normalized['diastolic'] as int) > 0) {
            localReadings.add(normalized);
          }
        }
      } catch (_) {}
    }

    void sortNewestFirst(List<Map<String, dynamic>> list) {
      list.sort(
        (a, b) => ((b['takenAtMs'] as num?)?.toInt() ?? 0).compareTo(
          (a['takenAtMs'] as num?)?.toInt() ?? 0,
        ),
      );
    }

    sortNewestFirst(localReadings);

    final uid = _uid;
    if (uid == null) {
      return localReadings.length > limit
          ? localReadings.sublist(0, limit)
          : localReadings;
    }

    try {
      final snap = await _journeyRef(uid, journeyId)
          .collection('bp')
          .orderBy('takenAtMs', descending: true)
          .limit(limit)
          .get();

      final remote = <Map<String, dynamic>>[];
      for (final doc in snap.docs) {
        final normalized = _normalizeBpReading(doc.data(), readingId: doc.id);
        if ((normalized['systolic'] as int) <= 0 ||
            (normalized['diastolic'] as int) <= 0) {
          continue;
        }
        remote.add(normalized);
        await _writeLocalBpReading(journeyId, doc.id, normalized);
      }
      return remote;
    } catch (_) {
      return localReadings.length > limit
          ? localReadings.sublist(0, limit)
          : localReadings;
    }
  }

  Future<void> saveBpReading({
    required String journeyId,
    required int systolic,
    required int diastolic,
    int pulse = 0,
    String note = '',
    DateTime? takenAt,
    String? readingId,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    final when = takenAt ?? DateTime.now();
    final id =
        readingId ?? '${dailyTaskDateKey(when)}_${when.millisecondsSinceEpoch}';
    final cleaned = _normalizeBpReading({
      'id': id,
      'systolic': systolic,
      'diastolic': diastolic,
      'pulse': pulse,
      'note': note,
      'takenAt': when.toIso8601String(),
      'takenAtMs': when.millisecondsSinceEpoch,
    }, readingId: id);

    await _writeLocalBpReading(journeyId, id, cleaned);

    await _bpReadingRef(uid, journeyId, id).set({
      'journeyId': journeyId,
      ...cleaned,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteBpReading({
    required String journeyId,
    required String readingId,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    await _removeLocalBpReading(journeyId, readingId);
    await _bpReadingRef(uid, journeyId, readingId).delete();
  }

  DocumentReference<Map<String, dynamic>> _skincareSettingsRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('skincare').doc('settings');

  DocumentReference<Map<String, dynamic>> _skincareDailyRef(
    String uid,
    String journeyId,
    String dateKey,
  ) => _journeyRef(uid, journeyId).collection('skincare').doc('daily_$dateKey');

  String _localSkincareSettingsKey(String journeyId) =>
      'skincare_settings_${_cacheUid}_$journeyId';

  String _localSkincareDailyKey(String journeyId, String dateKey) =>
      'skincare_daily_${_cacheUid}_${journeyId}_$dateKey';

  Map<String, dynamic> _normalizeSkincareSettings(Map<String, dynamic> raw) {
    final goalsRaw = raw['goals'];
    final goals = <String>[];
    if (goalsRaw is List) {
      goals.addAll(goalsRaw.map((e) => e.toString()));
    }
    return <String, dynamic>{
      'skinType': raw['skinType']?.toString() ?? 'normal',
      'goals': goals,
      'notes': raw['notes']?.toString() ?? '',
    };
  }

  Future<Map<String, dynamic>> getSkincareSettings({
    required String journeyId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final localRaw = prefs.getString(_localSkincareSettingsKey(journeyId));
    var local = _normalizeSkincareSettings(const {});
    if (localRaw != null && localRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(localRaw);
        if (decoded is Map) {
          local = _normalizeSkincareSettings(
            Map<String, dynamic>.from(decoded),
          );
        }
      } catch (_) {}
    }

    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _skincareSettingsRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeSkincareSettings(snap.data()!);
      await prefs.setString(
        _localSkincareSettingsKey(journeyId),
        jsonEncode(remote),
      );
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveSkincareSettings({
    required String journeyId,
    required Map<String, dynamic> settings,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    final cleaned = _normalizeSkincareSettings(settings);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localSkincareSettingsKey(journeyId),
      jsonEncode(cleaned),
    );

    await _skincareSettingsRef(uid, journeyId).set({
      'journeyId': journeyId,
      ...cleaned,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<Map<String, bool>> getSkincareRoutineDone({
    required String journeyId,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final local = await _readLocalBoolMap(
      _localSkincareDailyKey(journeyId, key),
    );
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _skincareDailyRef(uid, journeyId, key).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _parseTaskMap(snap.data()!['done']);
      if (remote.isEmpty && local.isNotEmpty) return local;
      await _writeLocalBoolMap(_localSkincareDailyKey(journeyId, key), remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> setSkincareStepDone({
    required String journeyId,
    required String stepId,
    required bool done,
    String? dateKey,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    final key = dateKey ?? dailyTaskDateKey();
    final map = await getSkincareRoutineDone(
      journeyId: journeyId,
      dateKey: key,
    );
    map[stepId] = done;
    await _writeLocalBoolMap(_localSkincareDailyKey(journeyId, key), map);

    await _skincareDailyRef(uid, journeyId, key).set({
      'journeyId': journeyId,
      'date': key,
      'done': map,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  DocumentReference<Map<String, dynamic>> _haircareSettingsRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('haircare').doc('settings');

  DocumentReference<Map<String, dynamic>> _haircareDailyRef(
    String uid,
    String journeyId,
    String dateKey,
  ) => _journeyRef(uid, journeyId).collection('haircare').doc('daily_$dateKey');

  String _localHaircareSettingsKey(String journeyId) =>
      'haircare_settings_${_cacheUid}_$journeyId';

  String _localHaircareDailyKey(String journeyId, String dateKey) =>
      'haircare_daily_${_cacheUid}_${journeyId}_$dateKey';

  Map<String, dynamic> _normalizeHaircareSettings(Map<String, dynamic> raw) {
    final goalsRaw = raw['goals'];
    final goals = <String>[];
    if (goalsRaw is List) {
      goals.addAll(goalsRaw.map((e) => e.toString()));
    }
    return <String, dynamic>{
      'hairType': raw['hairType']?.toString() ?? 'normal',
      'goals': goals,
      'notes': raw['notes']?.toString() ?? '',
    };
  }

  Future<Map<String, dynamic>> getHaircareSettings({
    required String journeyId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final localRaw = prefs.getString(_localHaircareSettingsKey(journeyId));
    var local = _normalizeHaircareSettings(const {});
    if (localRaw != null && localRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(localRaw);
        if (decoded is Map) {
          local = _normalizeHaircareSettings(
            Map<String, dynamic>.from(decoded),
          );
        }
      } catch (_) {}
    }

    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _haircareSettingsRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeHaircareSettings(snap.data()!);
      await prefs.setString(
        _localHaircareSettingsKey(journeyId),
        jsonEncode(remote),
      );
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveHaircareSettings({
    required String journeyId,
    required Map<String, dynamic> settings,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    final cleaned = _normalizeHaircareSettings(settings);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localHaircareSettingsKey(journeyId),
      jsonEncode(cleaned),
    );

    await _haircareSettingsRef(uid, journeyId).set({
      'journeyId': journeyId,
      ...cleaned,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<Map<String, bool>> getHaircareRoutineDone({
    required String journeyId,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final local = await _readLocalBoolMap(
      _localHaircareDailyKey(journeyId, key),
    );
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _haircareDailyRef(uid, journeyId, key).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _parseTaskMap(snap.data()!['done']);
      if (remote.isEmpty && local.isNotEmpty) return local;
      await _writeLocalBoolMap(_localHaircareDailyKey(journeyId, key), remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> setHaircareStepDone({
    required String journeyId,
    required String stepId,
    required bool done,
    String? dateKey,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    final key = dateKey ?? dailyTaskDateKey();
    final map = await getHaircareRoutineDone(
      journeyId: journeyId,
      dateKey: key,
    );
    map[stepId] = done;
    await _writeLocalBoolMap(_localHaircareDailyKey(journeyId, key), map);

    await _haircareDailyRef(uid, journeyId, key).set({
      'journeyId': journeyId,
      'date': key,
      'done': map,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  DocumentReference<Map<String, dynamic>> _glowLogRef(
    String uid,
    String journeyId,
    String dateKey,
  ) => _journeyRef(uid, journeyId).collection('glow').doc(dateKey);

  String _localGlowLogKey(String journeyId, String dateKey) =>
      'glow_log_${_cacheUid}_${journeyId}_$dateKey';

  Map<String, dynamic> _normalizeGlowLog(
    Map<String, dynamic> raw, {
    required String dateKey,
  }) {
    return <String, dynamic>{
      'date': dateKey,
      'skinIndex': (raw['skinIndex'] as num?)?.toInt() ?? 2,
      'glasses': (raw['glasses'] as num?)?.toInt() ?? 0,
      'sleepHours': (raw['sleepHours'] as num?)?.toDouble() ?? 0,
      'sunIndex': (raw['sunIndex'] as num?)?.toInt() ?? 0,
      'dietIndex': (raw['dietIndex'] as num?)?.toInt() ?? 0,
      'exerciseIndex': (raw['exerciseIndex'] as num?)?.toInt() ?? 0,
      'hitWaterGoal': raw['hitWaterGoal'] == true,
      'tookSupplements': raw['tookSupplements'] == true,
      'stressIndex': (raw['stressIndex'] as num?)?.toInt() ?? 0,
      'moodIndex': (raw['moodIndex'] as num?)?.toInt() ?? 2,
      'notes': raw['notes']?.toString() ?? '',
      'scorePercent': (raw['scorePercent'] as num?)?.toInt() ?? 0,
      'skinLabel': raw['skinLabel']?.toString() ?? 'Good',
      'stressLabel': raw['stressLabel']?.toString() ?? 'Low',
    };
  }

  Future<Map<String, dynamic>?> _readLocalGlowLog(
    String journeyId,
    String dateKey,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localGlowLogKey(journeyId, dateKey));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return _normalizeGlowLog(
        Map<String, dynamic>.from(decoded),
        dateKey: dateKey,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeLocalGlowLog(
    String journeyId,
    String dateKey,
    Map<String, dynamic> log,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localGlowLogKey(journeyId, dateKey),
      jsonEncode(log),
    );
  }

  Future<Map<String, dynamic>?> getGlowLog({
    required String journeyId,
    String? dateKey,
  }) async {
    final key = dateKey ?? dailyTaskDateKey();
    final local = await _readLocalGlowLog(journeyId, key);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _glowLogRef(uid, journeyId, key).get();
      if (!snap.exists || snap.data() == null) return local;
      final remote = _normalizeGlowLog(snap.data()!, dateKey: key);
      await _writeLocalGlowLog(journeyId, key, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  /// Glow logs for [days] calendar days ending on [endDate] (inclusive).
  Future<List<Map<String, dynamic>>> getGlowLogs({
    required String journeyId,
    int days = 7,
    DateTime? endDate,
  }) async {
    final end = endDate ?? DateTime.now();
    final endDay = DateTime(end.year, end.month, end.day);
    final keys = <String>[
      for (var i = days - 1; i >= 0; i--)
        dailyTaskDateKey(endDay.subtract(Duration(days: i))),
    ];

    final localByKey = <String, Map<String, dynamic>>{};
    for (final key in keys) {
      final local = await _readLocalGlowLog(journeyId, key);
      if (local != null) localByKey[key] = local;
    }

    final uid = _uid;
    if (uid == null) {
      return [
        for (final key in keys)
          if (localByKey[key] != null) localByKey[key]!,
      ];
    }

    try {
      final startKey = keys.first;
      final endKey = keys.last;
      final snap = await _journeyRef(uid, journeyId)
          .collection('glow')
          .where(FieldPath.documentId, isGreaterThanOrEqualTo: startKey)
          .where(FieldPath.documentId, isLessThanOrEqualTo: endKey)
          .get();

      final remoteByKey = <String, Map<String, dynamic>>{};
      for (final doc in snap.docs) {
        remoteByKey[doc.id] = _normalizeGlowLog(doc.data(), dateKey: doc.id);
        await _writeLocalGlowLog(journeyId, doc.id, remoteByKey[doc.id]!);
      }

      return [
        for (final key in keys)
          if (remoteByKey[key] != null)
            remoteByKey[key]!
          else if (localByKey[key] != null)
            localByKey[key]!,
      ];
    } catch (_) {
      return [
        for (final key in keys)
          if (localByKey[key] != null) localByKey[key]!,
      ];
    }
  }

  Future<void> saveGlowLog({
    required String journeyId,
    required Map<String, dynamic> log,
    String? dateKey,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    final key = dateKey ?? log['date']?.toString() ?? dailyTaskDateKey();
    final cleaned = _normalizeGlowLog(log, dateKey: key);
    cleaned['date'] = key;
    cleaned['journeyId'] = journeyId;

    await _writeLocalGlowLog(journeyId, key, cleaned);

    await _glowLogRef(uid, journeyId, key).set({
      ...cleaned,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  CollectionReference<Map<String, dynamic>> get _communityGroupsCol =>
      _db.collection('communityGroups');

  DocumentReference<Map<String, dynamic>> _communityJoinedRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('community').doc('joined');

  String _localCommunityJoinedKey(String journeyId) =>
      'community_joined_${_cacheUid}_$journeyId';

  String _localCommunityGroupsKey(String journeyType) =>
      'community_groups_public_$journeyType';

  static const _bridePublicGroupsSeed = <Map<String, dynamic>>[
    {
      'id': 'bride_support',
      'title': 'Bride-to-Be Support',
      'description':
          'Share feelings, tips, and wedding-week calm with other brides.',
      'imageAsset': 'assets/images/bride_group_support.png',
      'accentHex': '#3D8B9C',
      'memberCount': 0,
      'sortOrder': 1,
      'journeyType': 'bride',
      'isPublic': true,
    },
    {
      'id': 'bride_skincare',
      'title': 'Glow & Skincare',
      'description': 'Gentle routines, product swaps, and bridal glow habits.',
      'imageAsset': 'assets/images/bride_group_skincare.png',
      'accentHex': '#5BA88A',
      'memberCount': 0,
      'sortOrder': 2,
      'journeyType': 'bride',
      'isPublic': true,
    },
    {
      'id': 'bride_healthy',
      'title': 'Healthy Bride Challenge',
      'description':
          'Nutrition, movement, sleep, and weekly wellness check-ins.',
      'imageAsset': 'assets/images/bride_group_healthy.png',
      'accentHex': '#D49A3A',
      'memberCount': 0,
      'sortOrder': 3,
      'journeyType': 'bride',
      'isPublic': true,
    },
    {
      'id': 'bride_planning',
      'title': 'Stress-Free Planning',
      'description': 'Mindful planning tips when wedding to-dos feel heavy.',
      'imageAsset': 'assets/images/bride_group_planning.png',
      'accentHex': '#5B6BA8',
      'memberCount': 0,
      'sortOrder': 4,
      'journeyType': 'bride',
      'isPublic': true,
    },
  ];

  static const _pregnantPublicGroupsSeed = <Map<String, dynamic>>[
    {
      'id': 'pregnant_support',
      'title': 'Pregnancy Support',
      'description':
          'A kind space for symptoms, worries, wins, and week-by-week support.',
      'imageAsset': 'assets/images/pregnant_group_support.png',
      'accentHex': '#2F8F8A',
      'memberCount': 0,
      'sortOrder': 1,
      'journeyType': 'pregnant',
      'isPublic': true,
    },
    {
      'id': 'pregnant_first_time',
      'title': 'First-Time Moms',
      'description':
          'Ask anything about first pregnancy — no question is too small.',
      'imageAsset': 'assets/images/pregnant_group_first_time.png',
      'accentHex': '#4A7AB5',
      'memberCount': 0,
      'sortOrder': 2,
      'journeyType': 'pregnant',
      'isPublic': true,
    },
    {
      'id': 'pregnant_third_tri',
      'title': 'Third Trimester Club',
      'description':
          'Nesting, kicks, sleep, and getting ready for birth together.',
      'imageAsset': 'assets/images/pregnant_group_third_tri.png',
      'accentHex': '#D49A3A',
      'memberCount': 0,
      'sortOrder': 3,
      'journeyType': 'pregnant',
      'isPublic': true,
    },
    {
      'id': 'pregnant_birth_prep',
      'title': 'Birth Prep & Labor Tips',
      'description':
          'Birth plans, hospital bags, contractions, and calm prep chats.',
      'imageAsset': 'assets/images/pregnant_group_birth_prep.png',
      'accentHex': '#3D5A80',
      'memberCount': 0,
      'sortOrder': 4,
      'journeyType': 'pregnant',
      'isPublic': true,
    },
  ];

  static const _newMotherPublicGroupsSeed = <Map<String, dynamic>>[
    {
      'id': 'new_mother_support',
      'title': 'New Moms Support',
      'description':
          'A kind space for early days, recovery, and mom-to-mom support.',
      'imageAsset': 'assets/images/new_mother_home_hero_mama.png',
      'accentHex': '#C24D7F',
      'memberCount': 0,
      'sortOrder': 1,
      'journeyType': 'new_mother',
      'isPublic': true,
    },
    {
      'id': 'new_mother_feeding',
      'title': 'Breastfeeding & Feeding',
      'description':
          'Latch tips, pumping, bottles, and feeding questions welcome.',
      'imageAsset': 'assets/images/new_mother_tool_feeding.png',
      'accentHex': '#4A7AB5',
      'memberCount': 0,
      'sortOrder': 2,
      'journeyType': 'new_mother',
      'isPublic': true,
    },
    {
      'id': 'new_mother_recovery',
      'title': 'Postpartum Recovery',
      'description':
          'Healing, bleeding, energy, and gentle movement after birth.',
      'imageAsset': 'assets/images/new_mother_recovery_physical.png',
      'accentHex': '#2F8F8A',
      'memberCount': 0,
      'sortOrder': 3,
      'journeyType': 'new_mother',
      'isPublic': true,
    },
    {
      'id': 'new_mother_sleep',
      'title': 'Sleep & Settling',
      'description': 'Night feeds, naps, and settling tips that actually help.',
      'imageAsset': 'assets/images/new_mother_baby_sleep.png',
      'accentHex': '#5B6BA8',
      'memberCount': 0,
      'sortOrder': 4,
      'journeyType': 'new_mother',
      'isPublic': true,
    },
  ];

  static const _miscarriagePublicGroupsSeed = <Map<String, dynamic>>[
    {
      'id': 'ms_healing_hearts',
      'title': 'Healing Hearts Support',
      'description':
          'A gentle space to share grief, hope, and days that feel heavy.',
      'imageAsset': 'assets/images/miscarriage_recovery_heart.png',
      'accentHex': '#C24D7F',
      'memberCount': 0,
      'sortOrder': 1,
      'journeyType': 'miscarriage_support',
      'isPublic': true,
    },
    {
      'id': 'ms_recovery_body',
      'title': 'Recovery & Body Healing',
      'description':
          'Bleeding, rest, energy, and what recovery can look like after loss.',
      'imageAsset': 'assets/images/miscarriage_physical_recovery_hero.png',
      'accentHex': '#2F8F8A',
      'memberCount': 0,
      'sortOrder': 2,
      'journeyType': 'miscarriage_support',
      'isPublic': true,
    },
    {
      'id': 'ms_trying_again',
      'title': 'Trying Again Circle',
      'description':
          'When you feel ready — questions, fears, and hope about trying again.',
      'imageAsset': 'assets/images/miscarriage_affirmation_heart.png',
      'accentHex': '#5B6BA8',
      'memberCount': 0,
      'sortOrder': 3,
      'journeyType': 'miscarriage_support',
      'isPublic': true,
    },
    {
      'id': 'ms_stories_hope',
      'title': 'Stories & Hope',
      'description':
          'Share your story, read others, and feel less alone on this path.',
      'imageAsset': 'assets/images/miscarriage_home_hero.png',
      'accentHex': '#4A7AB5',
      'memberCount': 0,
      'sortOrder': 4,
      'journeyType': 'miscarriage_support',
      'isPublic': true,
    },
  ];

  List<Map<String, dynamic>> _publicGroupsSeedFor(String journeyType) {
    switch (journeyType) {
      case 'bride':
        return _bridePublicGroupsSeed;
      case 'pregnant':
        return _pregnantPublicGroupsSeed;
      case 'new_mother':
        return _newMotherPublicGroupsSeed;
      case 'miscarriage_support':
        return _miscarriagePublicGroupsSeed;
      default:
        return const [];
    }
  }

  Map<String, dynamic> _normalizeCommunityGroup(
    Map<String, dynamic> raw, {
    String? id,
  }) {
    final groupId = (raw['id'] ?? id)?.toString() ?? '';
    final lastMessageAtMs =
        (raw['lastMessageAtMs'] as num?)?.toInt() ??
        ((raw['lastMessageAt'] is Timestamp)
            ? (raw['lastMessageAt'] as Timestamp).millisecondsSinceEpoch
            : 0);
    return <String, dynamic>{
      'id': groupId,
      'title': raw['title']?.toString() ?? 'Group',
      'description': raw['description']?.toString() ?? '',
      'imageAsset': raw['imageAsset']?.toString() ?? '',
      'accentHex': raw['accentHex']?.toString() ?? '#C24D7F',
      'memberCount': (raw['memberCount'] as num?)?.toInt() ?? 0,
      'sortOrder': (raw['sortOrder'] as num?)?.toInt() ?? 99,
      'journeyType': raw['journeyType']?.toString() ?? 'bride',
      'isPublic': raw['isPublic'] != false,
      'lastMessageAtMs': lastMessageAtMs,
      'lastMessageAuthorId': raw['lastMessageAuthorId']?.toString() ?? '',
    };
  }

  String _localCommunityLastOpenedKey(String groupId) =>
      'community_last_opened_${_cacheUid}_$groupId';

  Future<int> getCommunityGroupLastOpenedMs(String groupId) async {
    if (groupId.isEmpty) return 0;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_localCommunityLastOpenedKey(groupId)) ?? 0;
  }

  Future<Map<String, int>> getCommunityGroupsLastOpenedMs(
    Iterable<String> groupIds,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final out = <String, int>{};
    for (final id in groupIds) {
      if (id.isEmpty) continue;
      out[id] = prefs.getInt(_localCommunityLastOpenedKey(id)) ?? 0;
    }
    return out;
  }

  /// Marks a community group as read up to [openedAtMs] (defaults to now).
  Future<void> markCommunityGroupOpened({
    required String groupId,
    int? openedAtMs,
  }) async {
    if (groupId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final key = _localCommunityLastOpenedKey(groupId);
    final next = openedAtMs ?? DateTime.now().millisecondsSinceEpoch;
    final prev = prefs.getInt(key) ?? 0;
    if (next <= prev) return;
    await prefs.setInt(key, next);
  }

  /// True when a joined group has a newer message from someone else.
  bool communityGroupHasUnread({
    required int lastMessageAtMs,
    required String lastMessageAuthorId,
    required int lastOpenedMs,
    String? currentUid,
  }) {
    if (lastMessageAtMs <= 0) return false;
    if (lastMessageAtMs <= lastOpenedMs) return false;
    final uid = currentUid ?? _uid;
    if (uid != null &&
        lastMessageAuthorId.isNotEmpty &&
        lastMessageAuthorId == uid) {
      return false;
    }
    return true;
  }

  Stream<List<Map<String, dynamic>>> watchPublicCommunityGroups({
    String journeyType = 'bride',
  }) {
    return _communityGroupsCol
        .where('journeyType', isEqualTo: journeyType)
        .snapshots()
        .map((snap) {
          final remote = <Map<String, dynamic>>[];
          for (final doc in snap.docs) {
            if (doc.data()['isPublic'] == false) continue;
            remote.add(
              _applyCommunityGroupSeedOverrides(
                _normalizeCommunityGroup(doc.data(), id: doc.id),
                journeyType: journeyType,
              ),
            );
          }
          remote.sort(
            (a, b) => ((a['sortOrder'] as num?)?.toInt() ?? 99).compareTo(
              (b['sortOrder'] as num?)?.toInt() ?? 99,
            ),
          );
          return remote;
        });
  }

  Future<List<Map<String, dynamic>>> _readLocalCommunityGroups(
    String journeyType,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localCommunityGroupsKey(journeyType));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map)
            _applyCommunityGroupSeedOverrides(
              _normalizeCommunityGroup(Map<String, dynamic>.from(item)),
              journeyType: journeyType,
            ),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> _writeLocalCommunityGroups(
    String journeyType,
    List<Map<String, dynamic>> groups,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localCommunityGroupsKey(journeyType),
      jsonEncode(groups),
    );
  }

  Future<List<String>> _readLocalJoinedCommunityGroups(String journeyId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localCommunityJoinedKey(journeyId));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final id in decoded)
          if (id != null && id.toString().isNotEmpty) id.toString(),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> _writeLocalJoinedCommunityGroups(
    String journeyId,
    List<String> groupIds,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localCommunityJoinedKey(journeyId),
      jsonEncode(groupIds),
    );
  }

  Future<void> _ensurePublicGroupsSeeded(String journeyType) async {
    final uid = _uid;
    if (uid == null) return;

    final seeds = _publicGroupsSeedFor(journeyType);
    if (seeds.isEmpty) return;

    final existing = await _communityGroupsCol
        .where('journeyType', isEqualTo: journeyType)
        .limit(1)
        .get();

    final batch = _db.batch();
    for (final seed in seeds) {
      final id = seed['id']!.toString();
      if (existing.docs.isEmpty) {
        batch.set(_communityGroupsCol.doc(id), {
          ...seed,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } else {
        // Keep membership data; refresh illustration + copy from app seed.
        batch.set(_communityGroupsCol.doc(id), {
          'title': seed['title'],
          'description': seed['description'],
          'imageAsset': seed['imageAsset'],
          'accentHex': seed['accentHex'],
          'sortOrder': seed['sortOrder'],
          'journeyType': seed['journeyType'],
          'isPublic': seed['isPublic'] != false,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    }
    await batch.commit();
  }

  Map<String, dynamic> _applyCommunityGroupSeedOverrides(
    Map<String, dynamic> group, {
    required String journeyType,
  }) {
    final id = group['id']?.toString() ?? '';
    if (id.isEmpty) return group;
    for (final seed in _publicGroupsSeedFor(journeyType)) {
      if (seed['id']?.toString() != id) continue;
      return {
        ...group,
        'imageAsset': seed['imageAsset'] ?? group['imageAsset'],
        'accentHex': seed['accentHex'] ?? group['accentHex'],
        'title': seed['title'] ?? group['title'],
        'description': seed['description'] ?? group['description'],
      };
    }
    return group;
  }

  Future<void> _ensureBridePublicGroupsSeeded() =>
      _ensurePublicGroupsSeeded('bride');

  Future<int> _countGroupMembers(String groupId) async {
    final snap = await _communityGroupsCol
        .doc(groupId)
        .collection('members')
        .get();
    return snap.docs.length;
  }

  Future<int> _syncExactGroupMemberCount(String groupId) async {
    final count = await _countGroupMembers(groupId);
    await _communityGroupsCol.doc(groupId).set({
      'memberCount': count,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return count;
  }

  /// Instant seed/cache-free list for first paint (no network).
  List<Map<String, dynamic>> publicCommunityGroupsSeed({
    String journeyType = 'bride',
  }) {
    return [
      for (final seed in _publicGroupsSeedFor(journeyType))
        _normalizeCommunityGroup(seed),
    ];
  }

  /// Public community groups for a journey type (e.g. bride / pregnant).
  Future<List<Map<String, dynamic>>> getPublicCommunityGroups({
    String journeyType = 'bride',
  }) async {
    final local = await _readLocalCommunityGroups(journeyType);
    final seedFallback = publicCommunityGroupsSeed(journeyType: journeyType);

    final uid = _uid;
    if (uid == null) {
      return local.isNotEmpty ? local : seedFallback;
    }

    try {
      await _ensurePublicGroupsSeeded(journeyType);
      final snap = await _communityGroupsCol
          .where('journeyType', isEqualTo: journeyType)
          .get();

      final remote = <Map<String, dynamic>>[];
      for (final doc in snap.docs) {
        if (doc.data()['isPublic'] == false) continue;
        final group = _applyCommunityGroupSeedOverrides(
          _normalizeCommunityGroup(doc.data(), id: doc.id),
          journeyType: journeyType,
        );
        try {
          final exactCount = await _countGroupMembers(doc.id);
          group['memberCount'] = exactCount;
          final stored = (doc.data()['memberCount'] as num?)?.toInt() ?? -1;
          if (stored != exactCount) {
            await _communityGroupsCol.doc(doc.id).set({
              'memberCount': exactCount,
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          }
        } catch (_) {}
        remote.add(group);
      }
      remote.sort(
        (a, b) => ((a['sortOrder'] as num?)?.toInt() ?? 99).compareTo(
          (b['sortOrder'] as num?)?.toInt() ?? 99,
        ),
      );

      if (remote.isEmpty) {
        return local.isNotEmpty ? local : seedFallback;
      }

      await _writeLocalCommunityGroups(journeyType, remote);
      return remote;
    } catch (_) {
      return local.isNotEmpty ? local : seedFallback;
    }
  }

  Future<List<String>> getJoinedCommunityGroups({
    required String journeyId,
  }) async {
    final local = await _readLocalJoinedCommunityGroups(journeyId);
    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _communityJoinedRef(uid, journeyId).get();
      if (!snap.exists || snap.data() == null) return local;
      final raw = snap.data()!['groupIds'];
      if (raw is! List) return local;
      final remote = [
        for (final id in raw)
          if (id != null && id.toString().isNotEmpty) id.toString(),
      ];
      await _writeLocalJoinedCommunityGroups(journeyId, remote);
      return remote;
    } catch (_) {
      return local;
    }
  }

  Future<void> setCommunityGroupJoined({
    required String journeyId,
    required String groupId,
    required bool joined,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');
    if (groupId.isEmpty) return;

    final current = await getJoinedCommunityGroups(journeyId: journeyId);
    final next = [...current];
    final already = next.contains(groupId);

    if (joined && already) {
      await _ensureGroupMemberDoc(groupId: groupId, journeyId: journeyId);
      return;
    }
    if (!joined && !already) return;

    if (joined) {
      next.add(groupId);
    } else {
      next.remove(groupId);
    }

    await _writeLocalJoinedCommunityGroups(journeyId, next);

    await _communityJoinedRef(uid, journeyId).set({
      'journeyId': journeyId,
      'groupIds': next,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    if (joined) {
      // Joining should not look like unread until a new message arrives.
      await markCommunityGroupOpened(groupId: groupId);
    }

    final memberRef = _communityGroupsCol
        .doc(groupId)
        .collection('members')
        .doc(uid);
    if (joined) {
      String authorName = 'Bride';
      try {
        final profile = await getProfile(uid);
        final name = profile?.displayName.trim();
        if (name != null && name.isNotEmpty) authorName = name;
      } catch (_) {}
      await memberRef.set({
        'uid': uid,
        'displayName': authorName,
        'journeyId': journeyId,
        'joinedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } else {
      try {
        await memberRef.delete();
      } catch (_) {}
    }

    try {
      await _syncExactGroupMemberCount(groupId);
    } catch (_) {
      // Membership still saved even if public counter update fails.
    }
  }

  Future<void> _ensureGroupMemberDoc({
    required String groupId,
    required String journeyId,
  }) async {
    final uid = _uid;
    if (uid == null) return;
    final memberRef = _communityGroupsCol
        .doc(groupId)
        .collection('members')
        .doc(uid);
    final snap = await memberRef.get();
    if (snap.exists) return;

    String authorName = 'Bride';
    try {
      final profile = await getProfile(uid);
      final name = profile?.displayName.trim();
      if (name != null && name.isNotEmpty) authorName = name;
    } catch (_) {}

    await memberRef.set({
      'uid': uid,
      'displayName': authorName,
      'journeyId': journeyId,
      'joinedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    try {
      await _syncExactGroupMemberCount(groupId);
    } catch (_) {}
  }

  Map<String, dynamic> _normalizeGroupMessage(
    Map<String, dynamic> raw, {
    required String id,
  }) {
    DateTime? createdAt;
    final createdRaw = raw['createdAt'];
    if (createdRaw is Timestamp) {
      createdAt = createdRaw.toDate();
    } else if (createdRaw is int) {
      createdAt = DateTime.fromMillisecondsSinceEpoch(createdRaw);
    }

    final authorId = raw['authorId']?.toString() ?? '';
    final authorName = raw['authorName']?.toString() ?? 'Member';
    final createdAtMs =
        (raw['createdAtMs'] as num?)?.toInt() ??
        createdAt?.millisecondsSinceEpoch;
    final deletedForEveryone = raw['deletedForEveryone'] == true;
    return <String, dynamic>{
      'id': id,
      'text': deletedForEveryone ? '' : (raw['text']?.toString() ?? ''),
      'authorId': authorId,
      'authorName': authorName,
      'authorInitials': raw['authorInitials']?.toString().isNotEmpty == true
          ? raw['authorInitials'].toString()
          : _initialsFromName(authorName),
      'authorColorHex': raw['authorColorHex']?.toString().isNotEmpty == true
          ? raw['authorColorHex'].toString()
          : _colorHexFromId(authorId.isEmpty ? authorName : authorId),
      'createdAtMs': createdAtMs,
      'replyToId': raw['replyToId']?.toString() ?? '',
      'replyToText': deletedForEveryone
          ? ''
          : (raw['replyToText']?.toString() ?? ''),
      'replyToAuthorName': deletedForEveryone
          ? ''
          : (raw['replyToAuthorName']?.toString() ?? ''),
      'deletedForEveryone': deletedForEveryone,
    };
  }

  static String _initialsFromName(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      final p = parts.first;
      return p.substring(0, p.isNotEmpty ? 1 : 0).toUpperCase();
    }
    return ('${parts[0][0]}${parts[1][0]}').toUpperCase();
  }

  static String _colorHexFromId(String id) {
    const palette = [
      '#C24D7F',
      '#5BA88A',
      '#5B8FB8',
      '#E07A4A',
      '#8B6BA8',
      '#D45A8C',
      '#6BC4A0',
      '#E8A84A',
    ];
    if (id.isEmpty) return palette.first;
    return palette[id.hashCode.abs() % palette.length];
  }

  /// Live stream of group chat messages (oldest → newest).
  Stream<List<Map<String, dynamic>>> watchCommunityGroupMessages({
    required String groupId,
    int limit = 120,
  }) {
    return _communityGroupsCol
        .doc(groupId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) {
          final items = [
            for (final doc in snap.docs)
              _normalizeGroupMessage(doc.data(), id: doc.id),
          ];
          return items.reversed.toList();
        });
  }

  Future<List<Map<String, dynamic>>> getCommunityGroupMembers({
    required String groupId,
    int limit = 40,
  }) async {
    final snap = await _communityGroupsCol
        .doc(groupId)
        .collection('members')
        .limit(limit)
        .get();
    return [
      for (final doc in snap.docs)
        {
          'uid': doc.id,
          'displayName': doc.data()['displayName']?.toString() ?? 'Member',
          'authorInitials': _initialsFromName(
            doc.data()['displayName']?.toString() ?? 'Member',
          ),
          'authorColorHex': _colorHexFromId(doc.id),
        },
    ];
  }

  Future<void> sendCommunityGroupMessage({
    required String journeyId,
    required String groupId,
    required String text,
    String? replyToId,
    String? replyToText,
    String? replyToAuthorName,
    Map<String, String>? card,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    final cleaned = text.trim();
    if (cleaned.isEmpty) {
      throw StateError('Message cannot be empty');
    }
    if (cleaned.length > 2000) {
      throw StateError('Message is too long');
    }

    // Prefer local joined cache so send stays snappy.
    final localJoined = await _readLocalJoinedCommunityGroups(journeyId);
    if (!localJoined.contains(groupId)) {
      final joined = await getJoinedCommunityGroups(journeyId: journeyId);
      if (!joined.contains(groupId)) {
        throw StateError('Join this group to chat');
      }
    }

    // Fire membership repair in parallel; don't block the message write.
    final memberFuture = _ensureGroupMemberDoc(
      groupId: groupId,
      journeyId: journeyId,
    );

    var authorName = 'Member';
    final authName = _auth.currentUser?.displayName?.trim();
    if (authName != null && authName.isNotEmpty) {
      authorName = authName;
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final payload = <String, dynamic>{
      'text': cleaned,
      'authorId': uid,
      'authorName': authorName,
      'authorInitials': _initialsFromName(authorName),
      'authorColorHex': _colorHexFromId(uid),
      'journeyId': journeyId,
      'createdAt': FieldValue.serverTimestamp(),
      'createdAtMs': nowMs,
      if (replyToId != null && replyToId.isNotEmpty) 'replyToId': replyToId,
      if (replyToText != null && replyToText.isNotEmpty)
        'replyToText': replyToText,
      if (replyToAuthorName != null && replyToAuthorName.isNotEmpty)
        'replyToAuthorName': replyToAuthorName,
      if (card != null)
        for (final entry in card.entries)
          if (entry.value.isNotEmpty) entry.key: entry.value,
    };

    final batch = _db.batch();
    final messageRef = _communityGroupsCol
        .doc(groupId)
        .collection('messages')
        .doc();
    batch.set(messageRef, payload);
    batch.set(_communityGroupsCol.doc(groupId), {
      'lastMessageAt': FieldValue.serverTimestamp(),
      'lastMessageAtMs': nowMs,
      'lastMessageAuthorId': uid,
      'lastMessageText': cleaned,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
    await markCommunityGroupOpened(groupId: groupId, openedAtMs: nowMs);
    try {
      final members = await getCommunityGroupMembers(groupId: groupId);
      String? replyAuthorId;
      if (replyToId != null && replyToId.isNotEmpty) {
        final replySnap = await _communityGroupsCol
            .doc(groupId)
            .collection('messages')
            .doc(replyToId)
            .get();
        replyAuthorId = replySnap.data()?['authorId']?.toString();
      }
      final groupTitle =
          (await _communityGroupsCol.doc(groupId).get())
              .data()?['title']
              ?.toString()
              .trim() ??
          'your group';
      for (final member in members.take(30)) {
        final memberId = member['uid']?.toString() ?? '';
        if (memberId.isEmpty || memberId == uid) continue;
        final replied = replyAuthorId != null && replyAuthorId == memberId;
        await _writeCommunityAlert(
          recipientId: memberId,
          journeyId: journeyId,
          notificationId: 'group_msg_${messageRef.id}',
          title: replied ? 'New reply' : 'New group message',
          body: replied
              ? '$authorName replied: ${_alertPreview(cleaned)}'
              : '$authorName in $groupTitle: ${_alertPreview(cleaned)}',
          type: 'group_message',
          sourceId: groupId,
          screen: 'groups',
          messageId: messageRef.id,
          peerName: authorName,
        );
      }
    } catch (_) {}
    try {
      await memberFuture;
    } catch (_) {}
  }

  DocumentReference<Map<String, dynamic>> _communityHiddenMessagesRef(
    String uid,
    String journeyId,
    String groupId,
  ) => _journeyRef(
    uid,
    journeyId,
  ).collection('communityHiddenMessages').doc(groupId);

  String _localHiddenMessagesKey(String journeyId, String groupId) =>
      'community_hidden_${_cacheUid}_${journeyId}_$groupId';

  Future<Set<String>> getHiddenCommunityMessageIds({
    required String journeyId,
    required String groupId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final localKey = _localHiddenMessagesKey(journeyId, groupId);
    final localRaw = prefs.getStringList(localKey) ?? const <String>[];
    final local = localRaw.toSet();

    final uid = _uid;
    if (uid == null) return local;

    try {
      final snap = await _communityHiddenMessagesRef(
        uid,
        journeyId,
        groupId,
      ).get();
      if (!snap.exists || snap.data() == null) return local;
      final raw = snap.data()!['messageIds'];
      if (raw is! List) return local;
      final remote = <String>{
        for (final id in raw)
          if (id != null && id.toString().isNotEmpty) id.toString(),
      };
      await prefs.setStringList(localKey, remote.toList());
      return remote;
    } catch (_) {
      return local;
    }
  }

  /// Hide a message only for the current user (WhatsApp "Delete for me").
  Future<void> hideCommunityMessageForMe({
    required String journeyId,
    required String groupId,
    required String messageId,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');
    if (messageId.isEmpty) return;

    final current = await getHiddenCommunityMessageIds(
      journeyId: journeyId,
      groupId: groupId,
    );
    if (current.contains(messageId)) return;
    final next = {...current, messageId};

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _localHiddenMessagesKey(journeyId, groupId),
      next.toList(),
    );

    await _communityHiddenMessagesRef(uid, journeyId, groupId).set({
      'journeyId': journeyId,
      'groupId': groupId,
      'messageIds': next.toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Soft-delete a message for all members (WhatsApp "Delete for everyone").
  /// Only the original author can do this.
  Future<void> deleteCommunityMessageForEveryone({
    required String groupId,
    required String messageId,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');
    if (messageId.isEmpty) throw StateError('Message not found');

    final ref = _communityGroupsCol
        .doc(groupId)
        .collection('messages')
        .doc(messageId);
    final snap = await ref.get();
    if (!snap.exists || snap.data() == null) {
      throw StateError('Message not found');
    }
    final data = snap.data()!;
    if (data['authorId']?.toString() != uid) {
      throw StateError('You can only delete your own messages for everyone');
    }
    if (data['deletedForEveryone'] == true) return;

    await ref.set({
      'deletedForEveryone': true,
      'text': '',
      'replyToText': '',
      'replyToAuthorName': '',
      'deletedAt': FieldValue.serverTimestamp(),
      'deletedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  CollectionReference<Map<String, dynamic>> get _communityPostsCol =>
      _db.collection('communityPosts');

  CollectionReference<Map<String, dynamic>> get _helpRequestsCol =>
      _db.collection('communityHelpRequests');

  CollectionReference<Map<String, dynamic>> get _helpOffersCol =>
      _db.collection('communityHelpOffers');

  DocumentReference<Map<String, dynamic>> _communityPostReactionsRef(
    String uid,
    String journeyId,
  ) => _journeyRef(uid, journeyId).collection('community').doc('postReactions');

  String _localCommunityPostsKey(String journeyType) =>
      'community_posts_$journeyType';

  String _localPostCountsKey(String journeyType) =>
      'community_post_counts_$journeyType';

  Future<Map<String, Map<String, dynamic>>> _readSavedPostCounts(
    String journeyType,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localPostCountsKey(journeyType));
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return {
        for (final entry in decoded.entries)
          if (entry.value is Map)
            entry.key.toString(): Map<String, dynamic>.from(entry.value as Map),
      };
    } catch (_) {
      return {};
    }
  }

  Future<void> _rememberPostCounts({
    required String journeyType,
    required String postId,
    int? likesCount,
    int? commentsCount,
    bool? likedByMe,
  }) async {
    final id = postId.trim();
    final type = journeyType.trim();
    if (id.isEmpty || type.isEmpty) return;
    final saved = await _readSavedPostCounts(type);
    final current = saved[id] ?? <String, dynamic>{};
    if (likesCount != null)
      current['likesCount'] = likesCount < 0 ? 0 : likesCount;
    if (commentsCount != null) {
      current['commentsCount'] = commentsCount < 0 ? 0 : commentsCount;
    }
    if (likedByMe != null) current['likedByMe'] = likedByMe;
    saved[id] = current;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localPostCountsKey(type), jsonEncode(saved));
  }

  Map<String, dynamic> _keepSavedCounts(
    Map<String, dynamic> post,
    Map<String, dynamic>? saved, {
    required bool fromCache,
  }) {
    if (saved == null || !fromCache) return post;
    final savedComments = (saved['commentsCount'] as num?)?.toInt();
    final comments = (post['commentsCount'] as num?)?.toInt() ?? 0;
    return {
      ...post,
      if (savedComments != null && comments == 0 && savedComments > 0)
        'commentsCount': savedComments,
      if (saved['likedByMe'] == true) 'likedByMe': true,
    };
  }

  String _localHelpRequestsKey(String journeyId) =>
      'community_help_requests_${_cacheUid}_$journeyId';

  String _localHelpOffersKey(String journeyId) =>
      'community_help_offers_${_cacheUid}_$journeyId';

  Map<String, dynamic> _normalizeCommunityPost(
    Map<String, dynamic> raw, {
    String? id,
    String? currentUid,
    Set<String> likedIds = const {},
    Set<String> bookmarkedIds = const {},
  }) {
    final postId = id ?? raw['id']?.toString() ?? '';
    final authorName = raw['authorName']?.toString().trim().isNotEmpty == true
        ? raw['authorName'].toString().trim()
        : 'Member';
    final createdAtMs = (raw['createdAtMs'] as num?)?.toInt() ?? 0;
    final likedByRaw = raw['likedBy'];
    final likedBy = <String>{};
    if (likedByRaw is Map) {
      for (final entry in likedByRaw.entries) {
        final key = entry.key.toString();
        if (key.isEmpty || entry.value == false || entry.value == null) {
          continue;
        }
        likedBy.add(key);
      }
    }
    final hasLikedBy = likedByRaw is Map;
    final storedLikes = (raw['likesCount'] as num?)?.toInt() ?? 0;
    final likesCount = hasLikedBy && likedBy.length > storedLikes
        ? likedBy.length
        : storedLikes;
    final commentsCount = (raw['commentsCount'] as num?)?.toInt() ?? 0;
    final likedByMe =
        (currentUid != null && likedBy.contains(currentUid)) ||
        raw['likedByMe'] == true ||
        (currentUid != null && likedIds.contains(postId));
    final bookmarkedByMe =
        raw['bookmarkedByMe'] == true || bookmarkedIds.contains(postId);
    return {
      'id': postId,
      'journeyType': raw['journeyType']?.toString() ?? 'pregnant',
      'authorId': raw['authorId']?.toString() ?? '',
      'authorName': authorName,
      'authorInitials': raw['authorInitials']?.toString().isNotEmpty == true
          ? raw['authorInitials'].toString()
          : _initialsFromName(authorName),
      'authorColorHex': raw['authorColorHex']?.toString().isNotEmpty == true
          ? raw['authorColorHex'].toString()
          : _colorHexFromId(raw['authorId']?.toString() ?? authorName),
      'badge': raw['badge']?.toString() ?? '',
      'body': raw['body']?.toString() ?? '',
      'tag': raw['tag']?.toString() ?? 'Advice',
      'postType': raw['postType']?.toString() ?? 'question',
      'groupTitle': raw['groupTitle']?.toString() ?? '',
      'groupId': raw['groupId']?.toString() ?? '',
      'mediaAssets': [
        for (final item in (raw['mediaAssets'] as List? ?? const []))
          if (item != null && item.toString().isNotEmpty) item.toString(),
      ],
      'likesCount': likesCount < 0 ? 0 : likesCount,
      if (hasLikedBy) 'likedBy': {for (final id in likedBy) id: true},
      'commentsCount': commentsCount < 0 ? 0 : commentsCount,
      'likedByMe': likedByMe,
      'bookmarkedByMe': bookmarkedByMe,
      'createdAtMs': createdAtMs,
    };
  }

  Future<void> _writeLocalCommunityPosts(
    String journeyType,
    List<Map<String, dynamic>> posts,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localCommunityPostsKey(journeyType),
      jsonEncode(posts),
    );
  }

  Future<List<Map<String, dynamic>>> _readLocalCommunityPosts(
    String journeyType,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localCommunityPostsKey(journeyType));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map)
            _normalizeCommunityPost(Map<String, dynamic>.from(item)),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<Map<String, dynamic>> _communityAuthorMeta({
    required String journeyType,
  }) async {
    final uid = _uid;
    var authorName = 'Member';
    var badge = journeyType == 'new_mother'
        ? 'New Mom'
        : journeyType == 'miscarriage_support'
        ? 'Healing'
        : 'Pregnant';

    if (uid != null) {
      try {
        final profile = await getProfile(uid);
        final name = profile?.displayName.trim();
        if (name != null && name.isNotEmpty) authorName = name;
        final weeks =
            profile?.weeksPregnant ?? UserPreferences.instance.weeksPregnant;
        final days = profile?.daysPostpartum;
        if (journeyType == 'new_mother') {
          badge = days != null && days > 0 ? 'New Mom (${days}d)' : 'New Mom';
        } else if (journeyType == 'pregnant' && weeks > 0) {
          badge = 'Pregnant (W$weeks)';
        }
      } catch (_) {
        final authName = _auth.currentUser?.displayName?.trim();
        if (authName != null && authName.isNotEmpty) authorName = authName;
      }
    }

    return {
      'authorName': authorName,
      'authorInitials': _initialsFromName(authorName),
      'authorColorHex': _colorHexFromId(uid ?? authorName),
      'badge': badge,
    };
  }

  Future<Map<String, dynamic>> _loadPostReactions({
    required String journeyId,
  }) async {
    final uid = _uid;
    if (uid == null) {
      return {'likedIds': <String>[], 'bookmarkedIds': <String>[]};
    }
    try {
      final snap = await _communityPostReactionsRef(uid, journeyId).get();
      final data = snap.data() ?? const <String, dynamic>{};
      final liked = [
        for (final id in (data['likedIds'] as List? ?? const []))
          if (id != null && id.toString().isNotEmpty) id.toString(),
      ];
      final bookmarked = [
        for (final id in (data['bookmarkedIds'] as List? ?? const []))
          if (id != null && id.toString().isNotEmpty) id.toString(),
      ];
      return {'likedIds': liked, 'bookmarkedIds': bookmarked};
    } catch (_) {
      return {'likedIds': <String>[], 'bookmarkedIds': <String>[]};
    }
  }

  Future<void> _savePostReactions({
    required String journeyId,
    required List<String> likedIds,
    required List<String> bookmarkedIds,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');
    await _communityPostReactionsRef(uid, journeyId).set({
      'likedIds': likedIds,
      'bookmarkedIds': bookmarkedIds,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Uploads community post images to Firebase Storage and returns download URLs.
  Future<List<String>> uploadCommunityPostImages({
    required String journeyType,
    required List<Uint8List> images,
    List<String> contentTypes = const [],
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');
    if (images.isEmpty) return const [];
    if (images.length > 4) {
      throw StateError('You can add up to 4 photos');
    }

    final urls = <String>[];
    for (var i = 0; i < images.length; i++) {
      final bytes = images[i];
      if (bytes.isEmpty) continue;
      if (bytes.lengthInBytes > 8 * 1024 * 1024) {
        throw StateError('Each photo must be under 8 MB');
      }
      final contentType = i < contentTypes.length && contentTypes[i].isNotEmpty
          ? contentTypes[i]
          : 'image/jpeg';
      final ext = contentType.contains('png')
          ? 'png'
          : contentType.contains('webp')
          ? 'webp'
          : 'jpg';
      final path =
          'communityPosts/$uid/${journeyType}_${DateTime.now().millisecondsSinceEpoch}_$i.$ext';
      final ref = _storage.ref(path);
      await ref.putData(bytes, SettableMetadata(contentType: contentType));
      urls.add(await ref.getDownloadURL());
    }
    return urls;
  }

  Future<String> createCommunityPost({
    required String journeyId,
    required String journeyType,
    required String body,
    required String postType,
    required String groupTitle,
    String groupId = '',
    List<String> mediaAssets = const [],
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');
    final cleaned = body.trim();
    if (cleaned.isEmpty) throw StateError('Write something before posting');
    if (cleaned.length > 2000) throw StateError('Post is too long');

    final meta = await _communityAuthorMeta(journeyType: journeyType);
    final tag = switch (postType) {
      'tip' => 'Tip',
      'experience' => 'Experience',
      _ => 'Advice',
    };
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final ref = _communityPostsCol.doc();
    final payload = <String, dynamic>{
      'journeyType': journeyType,
      'journeyId': journeyId,
      'authorId': uid,
      'authorName': meta['authorName'],
      'authorInitials': meta['authorInitials'],
      'authorColorHex': meta['authorColorHex'],
      'badge': meta['badge'],
      'body': cleaned,
      'tag': tag,
      'postType': postType,
      'groupTitle': groupTitle.trim(),
      'groupId': groupId,
      'mediaAssets': mediaAssets,
      'likesCount': 0,
      'commentsCount': 0,
      'likedBy': <String, dynamic>{},
      'createdAt': FieldValue.serverTimestamp(),
      'createdAtMs': nowMs,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await ref.set(payload);

    final local = await _readLocalCommunityPosts(journeyType);
    final next = [
      _normalizeCommunityPost({...payload, 'id': ref.id, 'createdAtMs': nowMs}),
      ...local,
    ];
    await _writeLocalCommunityPosts(journeyType, next.take(40).toList());
    return ref.id;
  }

  Future<void> updateCommunityPost({
    required String journeyType,
    required String postId,
    required String body,
    required String postType,
    required String groupTitle,
    String groupId = '',
    List<String> mediaAssets = const [],
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('Sign in to edit a post');
    if (postId.isEmpty) throw StateError('Post not found');
    final cleaned = body.trim();
    if (cleaned.isEmpty) throw StateError('Write something before posting');
    if (cleaned.length > 2000) throw StateError('Post is too long');

    final ref = _communityPostsCol.doc(postId);
    final snap = await ref.get();
    if (!snap.exists) throw StateError('Post not found');
    if (snap.data()?['authorId']?.toString() != uid) {
      throw StateError('You can only edit your own post');
    }

    final tag = switch (postType) {
      'tip' => 'Tip',
      'experience' => 'Experience',
      _ => 'Advice',
    };
    await ref.set({
      'body': cleaned,
      'tag': tag,
      'postType': postType,
      'groupTitle': groupTitle.trim(),
      'groupId': groupId,
      'mediaAssets': mediaAssets,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final local = await _readLocalCommunityPosts(journeyType);
    await _writeLocalCommunityPosts(journeyType, [
      for (final post in local)
        if (post['id']?.toString() == postId)
          {
            ...post,
            'body': cleaned,
            'tag': tag,
            'postType': postType,
            'groupTitle': groupTitle.trim(),
            'groupId': groupId,
            'mediaAssets': mediaAssets,
          }
        else
          post,
    ]);
  }

  Future<void> deleteCommunityPost({
    required String journeyType,
    required String postId,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('Sign in to delete a post');
    if (postId.isEmpty) return;

    final ref = _communityPostsCol.doc(postId);
    final snap = await ref.get();
    if (!snap.exists) return;
    if (snap.data()?['authorId']?.toString() != uid) {
      throw StateError('You can only delete your own post');
    }
    await ref.delete();

    final local = await _readLocalCommunityPosts(journeyType);
    await _writeLocalCommunityPosts(journeyType, [
      for (final post in local)
        if (post['id']?.toString() != postId) post,
    ]);
  }

  Future<List<Map<String, dynamic>>> getCommunityPosts({
    required String journeyType,
    String journeyId = '',
    int limit = 40,
  }) async {
    final local = await _readLocalCommunityPosts(journeyType);
    final reactions = journeyId.isEmpty
        ? {'likedIds': <String>[], 'bookmarkedIds': <String>[]}
        : await _loadPostReactions(journeyId: journeyId);
    final liked = <String>{
      for (final id in (reactions['likedIds'] as List? ?? const []))
        if (id != null && id.toString().isNotEmpty) id.toString(),
    };
    final bookmarked = <String>{
      for (final id in (reactions['bookmarkedIds'] as List? ?? const []))
        if (id != null && id.toString().isNotEmpty) id.toString(),
    };
    final uid = _uid;
    final savedCounts = await _readSavedPostCounts(journeyType);
    try {
      QuerySnapshot<Map<String, dynamic>> snap;
      var fromCache = false;
      try {
        snap = await _communityPostsCol
            .where('journeyType', isEqualTo: journeyType)
            .orderBy('createdAtMs', descending: true)
            .limit(limit)
            .get(const GetOptions(source: Source.server));
      } catch (_) {
        fromCache = true;
        snap = await _communityPostsCol
            .where('journeyType', isEqualTo: journeyType)
            .orderBy('createdAtMs', descending: true)
            .limit(limit)
            .get();
      }
      final remote = [
        for (final doc in snap.docs)
          _keepSavedCounts(
            _normalizeCommunityPost(
              doc.data(),
              id: doc.id,
              currentUid: uid,
              likedIds: liked,
              bookmarkedIds: bookmarked,
            ),
            savedCounts[doc.id],
            fromCache: fromCache,
          ),
      ];
      if (remote.isNotEmpty) {
        await _writeLocalCommunityPosts(journeyType, remote);
        return remote;
      }
    } catch (_) {}
    return [
      for (final post in local)
        _keepSavedCounts(
          _normalizeCommunityPost(
            post,
            id: post['id']?.toString(),
            currentUid: uid,
            likedIds: liked,
            bookmarkedIds: bookmarked,
          ),
          savedCounts[post['id']?.toString() ?? ''],
          fromCache: true,
        ),
    ];
  }

  Stream<List<Map<String, dynamic>>> watchCommunityPosts({
    required String journeyType,
    String journeyId = '',
    int limit = 40,
  }) async* {
    final query = _communityPostsCol
        .where('journeyType', isEqualTo: journeyType)
        .orderBy('createdAtMs', descending: true)
        .limit(limit);

    await for (final snap in query.snapshots()) {
      final reactions = journeyId.isEmpty
          ? {'likedIds': <String>[], 'bookmarkedIds': <String>[]}
          : await _loadPostReactions(journeyId: journeyId);
      final liked = <String>{
        for (final id in (reactions['likedIds'] as List? ?? const []))
          if (id != null && id.toString().isNotEmpty) id.toString(),
      };
      final bookmarked = <String>{
        for (final id in (reactions['bookmarkedIds'] as List? ?? const []))
          if (id != null && id.toString().isNotEmpty) id.toString(),
      };
      final uid = _uid;
      final savedCounts = await _readSavedPostCounts(journeyType);
      final fromCache = snap.metadata.isFromCache;
      final posts = [
        for (final doc in snap.docs)
          _keepSavedCounts(
            _normalizeCommunityPost(
              doc.data(),
              id: doc.id,
              currentUid: uid,
              likedIds: liked,
              bookmarkedIds: bookmarked,
            ),
            savedCounts[doc.id],
            fromCache: fromCache,
          ),
      ];
      if (posts.isNotEmpty) {
        await _writeLocalCommunityPosts(journeyType, posts);
      }
      yield posts;
    }
  }

  Future<void> toggleCommunityPostLike({
    required String journeyId,
    required String postId,
    required bool liked,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');
    if (postId.isEmpty) return;

    final postRef = _communityPostsCol.doc(postId);
    var journeyType = '';
    int? savedLikes;
    await _db.runTransaction((tx) async {
      final snap = await tx.get(postRef);
      if (!snap.exists) {
        throw StateError('Post not found');
      }
      final data = snap.data() ?? const <String, dynamic>{};
      final likedBy = <String, dynamic>{};
      final rawLiked = data['likedBy'];
      if (rawLiked is Map) {
        for (final entry in rawLiked.entries) {
          final key = entry.key.toString();
          if (key.isEmpty || entry.value == false || entry.value == null) {
            continue;
          }
          likedBy[key] = true;
        }
      }
      final hadLike = likedBy.containsKey(uid);
      if (liked == hadLike) return;

      final stored = (data['likesCount'] as num?)?.toInt() ?? 0;
      final base = stored < likedBy.length ? likedBy.length : stored;
      if (liked) {
        likedBy[uid] = true;
      } else {
        likedBy.remove(uid);
      }
      var next = liked ? base + 1 : base - 1;
      if (next < likedBy.length) next = likedBy.length;
      if (next < 0) next = 0;
      journeyType = data['journeyType']?.toString() ?? '';
      savedLikes = next;
      tx.update(postRef, {
        'likesCount': next,
        'likedBy': likedBy,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    if (savedLikes != null) {
      await _rememberPostCounts(
        journeyType: journeyType,
        postId: postId,
        likesCount: savedLikes,
        likedByMe: liked,
      );
    }

    final reactions = await _loadPostReactions(journeyId: journeyId);
    final likedIds = [
      for (final id in (reactions['likedIds'] as List? ?? const []))
        id.toString(),
    ];
    final bookmarkedIds = [
      for (final id in (reactions['bookmarkedIds'] as List? ?? const []))
        id.toString(),
    ];
    final already = likedIds.contains(postId);
    if (liked && !already) {
      likedIds.add(postId);
    } else if (!liked && already) {
      likedIds.remove(postId);
    }
    await _savePostReactions(
      journeyId: journeyId,
      likedIds: likedIds,
      bookmarkedIds: bookmarkedIds,
    );
  }

  Future<void> toggleCommunityPostBookmark({
    required String journeyId,
    required String postId,
    required bool bookmarked,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');
    if (postId.isEmpty) return;
    final reactions = await _loadPostReactions(journeyId: journeyId);
    final likedIds = [
      for (final id in (reactions['likedIds'] as List? ?? const []))
        id.toString(),
    ];
    final bookmarkedIds = [
      for (final id in (reactions['bookmarkedIds'] as List? ?? const []))
        id.toString(),
    ];
    final already = bookmarkedIds.contains(postId);
    if (bookmarked && already) return;
    if (!bookmarked && !already) return;
    if (bookmarked) {
      bookmarkedIds.add(postId);
    } else {
      bookmarkedIds.remove(postId);
    }
    await _savePostReactions(
      journeyId: journeyId,
      likedIds: likedIds,
      bookmarkedIds: bookmarkedIds,
    );
  }

  Map<String, dynamic> _normalizeCommunityComment(
    Map<String, dynamic> raw, {
    String? id,
  }) {
    final authorName = raw['authorName']?.toString().trim().isNotEmpty == true
        ? raw['authorName'].toString().trim()
        : 'Member';
    return {
      'id': id ?? raw['id']?.toString() ?? '',
      'text': raw['text']?.toString() ?? '',
      'authorId': raw['authorId']?.toString() ?? '',
      'authorName': authorName,
      'authorInitials': raw['authorInitials']?.toString().isNotEmpty == true
          ? raw['authorInitials'].toString()
          : _initialsFromName(authorName),
      'authorColorHex': raw['authorColorHex']?.toString().isNotEmpty == true
          ? raw['authorColorHex'].toString()
          : _colorHexFromId(raw['authorId']?.toString() ?? authorName),
      'createdAtMs': (raw['createdAtMs'] as num?)?.toInt() ?? 0,
    };
  }

  Future<String> addCommunityPostComment({
    required String journeyType,
    required String postId,
    required String text,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');
    if (postId.isEmpty) throw StateError('Post not found');
    final cleaned = text.trim();
    if (cleaned.isEmpty) throw StateError('Write a comment first');
    if (cleaned.length > 1000) throw StateError('Comment is too long');

    final meta = await _communityAuthorMeta(journeyType: journeyType);
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final postRef = _communityPostsCol.doc(postId);
    final existingPost = await postRef.get();
    final postAuthorId = existingPost.data()?['authorId']?.toString() ?? '';
    final postJourneyId = existingPost.data()?['journeyId']?.toString();
    final alertJourney = postJourneyId != null && postJourneyId.isNotEmpty
        ? postJourneyId
        : journeyType;
    final commentRef = postRef.collection('comments').doc();
    var nextCount = 1;

    await _db.runTransaction((tx) async {
      final postSnap = await tx.get(postRef);
      final stored = (postSnap.data()?['commentsCount'] as num?)?.toInt() ?? 0;
      nextCount = stored + 1;
      tx.set(commentRef, {
        'text': cleaned,
        'authorId': uid,
        'authorName': meta['authorName'],
        'authorInitials': meta['authorInitials'],
        'authorColorHex': meta['authorColorHex'],
        'createdAt': FieldValue.serverTimestamp(),
        'createdAtMs': nowMs,
      });
      tx.set(postRef, {
        'commentsCount': nextCount,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
    await _rememberPostCounts(
      journeyType: journeyType,
      postId: postId,
      commentsCount: nextCount,
    );
    final who = meta['authorName']?.toString().trim();
    final name = who == null || who.isEmpty ? 'Someone' : who;
    await _writeCommunityAlert(
      recipientId: postAuthorId,
      journeyId: alertJourney,
      notificationId: 'post_cmt_${commentRef.id}',
      title: 'New reply',
      body: '$name: ${_alertPreview(cleaned)}',
      type: 'community_reply',
      sourceId: postId,
      screen: 'posts',
      messageId: commentRef.id,
      peerName: name,
    );
    return commentRef.id;
  }

  /// Writes the comment total so the feed matches the comments on the post.
  Future<void> alignCommunityPostCommentCount({
    required String postId,
    required int count,
  }) async {
    final uid = _uid;
    if (uid == null || postId.isEmpty || count < 0) return;
    final ref = _communityPostsCol.doc(postId);
    final snap = await ref.get();
    if (!snap.exists) return;
    final current = (snap.data()?['commentsCount'] as num?)?.toInt() ?? 0;
    if (count <= current) return;
    await ref.set({
      'commentsCount': count,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    final journeyType = snap.data()?['journeyType']?.toString() ?? '';
    await _rememberPostCounts(
      journeyType: journeyType,
      postId: postId,
      commentsCount: count,
    );
  }

  Stream<({List<Map<String, dynamic>> comments, bool fromCache})>
  watchCommunityPostComments({required String postId, int limit = 80}) {
    return _communityPostsCol
        .doc(postId)
        .collection('comments')
        .orderBy('createdAtMs', descending: false)
        .limit(limit)
        .snapshots()
        .map((snap) {
          return (
            comments: [
              for (final doc in snap.docs)
                _normalizeCommunityComment(doc.data(), id: doc.id),
            ],
            fromCache: snap.metadata.isFromCache,
          );
        });
  }

  Future<List<Map<String, dynamic>>> getCommunityPostComments({
    required String postId,
    int limit = 80,
  }) async {
    if (postId.isEmpty) return const [];
    try {
      final snap = await _communityPostsCol
          .doc(postId)
          .collection('comments')
          .orderBy('createdAtMs', descending: false)
          .limit(limit)
          .get();
      return [
        for (final doc in snap.docs)
          _normalizeCommunityComment(doc.data(), id: doc.id),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> deleteCommunityPostComment({
    required String postId,
    required String commentId,
    String journeyType = '',
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');
    if (postId.isEmpty || commentId.isEmpty) return;

    final postRef = _communityPostsCol.doc(postId);
    final commentRef = postRef.collection('comments').doc(commentId);
    final snap = await commentRef.get();
    if (!snap.exists) return;
    if (snap.data()?['authorId']?.toString() != uid) {
      throw StateError('You can only delete your own comment');
    }

    var nextCount = 0;
    await _db.runTransaction((tx) async {
      final commentSnap = await tx.get(commentRef);
      if (!commentSnap.exists) return;
      if (commentSnap.data()?['authorId']?.toString() != uid) {
        throw StateError('You can only delete your own comment');
      }
      final postSnap = await tx.get(postRef);
      final stored = (postSnap.data()?['commentsCount'] as num?)?.toInt() ?? 0;
      nextCount = stored > 0 ? stored - 1 : 0;
      tx.delete(commentRef);
      tx.set(postRef, {
        'commentsCount': nextCount,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
    await _rememberPostCounts(
      journeyType: journeyType,
      postId: postId,
      commentsCount: nextCount,
    );
  }

  Future<String> createHelpRequest({
    required String journeyId,
    required String needId,
    required String needLabel,
    required String details,
    required String shareWith,
    String groupId = '',
    required int startMs,
    required int endMs,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');
    final cleaned = details.trim();
    if (cleaned.isEmpty) throw StateError('Add a short note for helpers');

    final meta = await _communityAuthorMeta(journeyType: 'new_mother');
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final ref = _helpRequestsCol.doc();
    final payload = <String, dynamic>{
      'journeyId': journeyId,
      'journeyType': 'new_mother',
      'authorId': uid,
      'authorName': meta['authorName'],
      'authorInitials': meta['authorInitials'],
      'authorColorHex': meta['authorColorHex'],
      'needId': needId,
      'needLabel': needLabel,
      'details': cleaned,
      'shareWith': shareWith,
      'groupId': groupId.trim(),
      'startMs': startMs,
      'endMs': endMs,
      'status': 'open',
      'acceptedOfferId': '',
      'acceptedHelperId': '',
      'acceptedHelperName': '',
      'createdAt': FieldValue.serverTimestamp(),
      'createdAtMs': nowMs,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await ref.set(payload);
    try {
      final local = await getMyHelpRequests(journeyId: journeyId);
      await _writeLocalHelpRequests(journeyId, [
        {'id': ref.id, ...payload, 'createdAtMs': nowMs},
        for (final item in local)
          if (item['id']?.toString() != ref.id) item,
      ]);
    } catch (_) {}
    return ref.id;
  }

  Future<void> _writeLocalHelpRequests(
    String journeyId,
    List<Map<String, dynamic>> items,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localHelpRequestsKey(journeyId),
      jsonEncode([for (final item in items) _cacheSafeMap(item)]),
    );
  }

  Future<List<Map<String, dynamic>>> _readLocalHelpRequests(
    String journeyId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localHelpRequestsKey(journeyId));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map) Map<String, dynamic>.from(item),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<List<Map<String, dynamic>>> getMyHelpRequests({
    required String journeyId,
  }) async {
    final local = await _readLocalHelpRequests(journeyId);
    final uid = _uid;
    if (uid == null) return local;
    try {
      final snap = await _helpRequestsCol
          .where('authorId', isEqualTo: uid)
          .limit(40)
          .get();
      final remote = [
        for (final doc in snap.docs)
          if ((doc.data()['journeyType']?.toString() ?? 'new_mother') ==
              'new_mother')
            {'id': doc.id, ...doc.data()},
      ];
      remote.sort((a, b) {
        final am = (a['createdAtMs'] as num?)?.toInt() ?? 0;
        final bm = (b['createdAtMs'] as num?)?.toInt() ?? 0;
        return bm.compareTo(am);
      });
      if (remote.isNotEmpty) {
        await _writeLocalHelpRequests(journeyId, remote);
        return remote;
      }
    } catch (_) {}
    return local;
  }

  Future<List<Map<String, dynamic>>> getHelpOffersForRequest(
    String requestId,
  ) async {
    final id = requestId.trim();
    if (id.isEmpty) return const [];
    try {
      final snap = await _helpOffersCol
          .where('requestId', isEqualTo: id)
          .limit(20)
          .get();
      final offers = [
        for (final doc in snap.docs)
          if ((doc.data()['status']?.toString() ?? 'new') != 'declined')
            {'id': doc.id, ...doc.data()},
      ];
      offers.sort((a, b) {
        final am = (a['createdAtMs'] as num?)?.toInt() ?? 0;
        final bm = (b['createdAtMs'] as num?)?.toInt() ?? 0;
        return bm.compareTo(am);
      });
      return offers;
    } catch (_) {
      return const [];
    }
  }

  Future<void> deleteHelpRequest({
    required String requestId,
    required String journeyId,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('Sign in to delete your request');
    final id = requestId.trim();
    if (id.isEmpty) return;
    final ref = _helpRequestsCol.doc(id);
    final snap = await ref.get();
    if (snap.exists && snap.data()?['authorId']?.toString() != uid) {
      throw StateError('Only you can delete this request');
    }
    if (snap.exists) {
      try {
        final offers = await _helpOffersCol
            .where('requestId', isEqualTo: id)
            .limit(20)
            .get();
        for (final doc in offers.docs) {
          final status = doc.data()['status']?.toString() ?? 'new';
          if (status != 'new' && status != 'accepted') continue;
          await doc.reference.set({
            'status': 'declined',
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          final helperId = doc.data()['authorId']?.toString() ?? '';
          await _writeCommunityAlert(
            recipientId: helperId,
            journeyId: 'new_mother',
            notificationId:
                'help_offer_${doc.id}_declined_${DateTime.now().millisecondsSinceEpoch}',
            title: 'Request removed',
            body: 'The mother removed this help request.',
            type: 'help_offer',
            sourceId: doc.id,
            screen: 'offers',
          );
        }
      } catch (_) {}
      await ref.delete();
    }
    final local = await _readLocalHelpRequests(journeyId);
    await _writeLocalHelpRequests(journeyId, [
      for (final item in local)
        if (item['id']?.toString() != id) item,
    ]);
  }

  Future<void> cancelHelpRequest({required String requestId}) async {
    final uid = _uid;
    if (uid == null) throw StateError('Sign in to update your request');
    final ref = _helpRequestsCol.doc(requestId);
    final snap = await ref.get();
    if (!snap.exists) return;
    if (snap.data()?['authorId']?.toString() != uid) {
      throw StateError('Only you can cancel this request');
    }
    await ref.set({
      'status': 'cancelled',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    try {
      final offers = await _helpOffersCol
          .where('requestId', isEqualTo: requestId)
          .limit(20)
          .get();
      for (final doc in offers.docs) {
        if ((doc.data()['status']?.toString() ?? 'new') != 'new') continue;
        await doc.reference.set({
          'status': 'declined',
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        final helperId = doc.data()['authorId']?.toString() ?? '';
        await _writeCommunityAlert(
          recipientId: helperId,
          journeyId: 'new_mother',
          notificationId:
              'help_offer_${doc.id}_declined_${DateTime.now().millisecondsSinceEpoch}',
          title: 'Request cancelled',
          body: 'The mother cancelled this help request.',
          type: 'help_offer',
          sourceId: doc.id,
          screen: 'offers',
        );
      }
    } catch (_) {}
  }

  Future<void> completeHelpRequest({required String requestId}) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');
    final ref = _helpRequestsCol.doc(requestId);
    final before = await ref.get();
    final helperId = before.data()?['acceptedHelperId']?.toString() ?? '';
    final motherId = before.data()?['authorId']?.toString() ?? '';
    final need = before.data()?['needLabel']?.toString().trim() ?? '';
    await ref.set({
      'status': 'completed',
      'updatedAt': FieldValue.serverTimestamp(),
      'completedAtMs': DateTime.now().millisecondsSinceEpoch,
    }, SetOptions(merge: true));
    final recipientId = uid == helperId ? motherId : helperId;
    await _writeCommunityAlert(
      recipientId: recipientId,
      journeyId: 'new_mother',
      notificationId:
          'help_offer_${requestId}_completed_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Help marked complete',
      body: need.isEmpty
          ? 'This help was marked complete.'
          : '$need was marked complete.',
      type: 'help_offer',
      sourceId: before.data()?['acceptedOfferId']?.toString() ?? requestId,
      screen: uid == helperId ? 'requests' : 'offers',
    );
  }

  Future<String> createHelpOffer({
    required String journeyId,
    required List<String> optionIds,
    required List<String> optionLabels,
    required String note,
    String? requestId,
    String groupId = '',
    String shareWith = '',
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');
    if (optionIds.isEmpty) throw StateError('Pick at least one way to help');

    final meta = await _communityAuthorMeta(journeyType: 'new_mother');
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final ref = _helpOffersCol.doc();
    String toUserId = '';
    String toUserName = '';
    String needLabel = optionLabels.isNotEmpty ? optionLabels.first : 'Help';
    var linkedRequestId = requestId?.trim() ?? '';
    var linkedGroupId = groupId.trim();
    var linkedShare = shareWith.trim();

    if (linkedRequestId.isNotEmpty) {
      final existing = await _helpOffersCol
          .where('requestId', isEqualTo: linkedRequestId)
          .limit(30)
          .get();
      for (final doc in existing.docs) {
        if (doc.data()['authorId']?.toString() == uid) {
          throw StateError('You already offered to help with this request');
        }
      }
      final req = await _helpRequestsCol.doc(linkedRequestId).get();
      final data = req.data();
      if (data != null) {
        toUserId = data['authorId']?.toString() ?? '';
        toUserName = data['authorName']?.toString() ?? '';
        needLabel = data['needLabel']?.toString() ?? needLabel;
        if (linkedGroupId.isEmpty) {
          linkedGroupId = data['groupId']?.toString().trim() ?? '';
        }
        if (linkedShare.isEmpty) {
          linkedShare = data['shareWith']?.toString().trim() ?? '';
        }
      }
    }
    if (linkedRequestId.isEmpty && linkedGroupId.isEmpty) {
      throw StateError('Choose a community to send this offer to');
    }

    final payload = <String, dynamic>{
      'journeyId': journeyId,
      'journeyType': 'new_mother',
      'authorId': uid,
      'authorName': meta['authorName'],
      'authorInitials': meta['authorInitials'],
      'authorColorHex': meta['authorColorHex'],
      'optionIds': optionIds,
      'optionLabels': optionLabels,
      'note': note.trim(),
      'requestId': linkedRequestId,
      'groupId': linkedGroupId,
      'shareWith': linkedShare,
      'toUserId': toUserId,
      'toUserName': toUserName,
      'needLabel': needLabel,
      'status': 'new',
      'createdAt': FieldValue.serverTimestamp(),
      'createdAtMs': nowMs,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await ref.set(payload);
    if (toUserId.isNotEmpty && toUserId != uid) {
      final who = meta['authorName']?.toString().trim();
      final name = who == null || who.isEmpty ? 'Someone' : who;
      await _writeCommunityAlert(
        recipientId: toUserId,
        journeyId: 'new_mother',
        notificationId: 'help_offer_${ref.id}_new_$nowMs',
        title: 'New offer to help',
        body: '$name offered help with $needLabel.',
        type: 'help_offer',
        sourceId: ref.id,
        screen: 'requests',
        peerName: name,
      );
    }

    try {
      final local = await getHelpOffersForMe(journeyId: journeyId);
      await _writeLocalHelpOffers(journeyId, [
        {'id': ref.id, ...payload, 'createdAtMs': nowMs},
        for (final item in local)
          if (item['id']?.toString() != ref.id) item,
      ]);
    } catch (_) {}
    return ref.id;
  }

  Future<void> _writeLocalHelpOffers(
    String journeyId,
    List<Map<String, dynamic>> items,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localHelpOffersKey(journeyId),
      jsonEncode([for (final item in items) _cacheSafeMap(item)]),
    );
  }

  Future<List<Map<String, dynamic>>> _readLocalHelpOffers(
    String journeyId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localHelpOffersKey(journeyId));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map) Map<String, dynamic>.from(item),
      ];
    } catch (_) {
      return const [];
    }
  }

  bool _helpRequestVisibleTo(
    Map<String, dynamic> data,
    Set<String> joinedGroupIds,
  ) {
    final groupId = data['groupId']?.toString().trim() ?? '';
    if (groupId.isEmpty) return true;
    return joinedGroupIds.contains(groupId);
  }

  Future<List<Map<String, dynamic>>> getOpenHelpRequests() async {
    final uid = _uid;
    final joined = (await getJoinedCommunityGroups(
      journeyId: 'new_mother',
    )).toSet();
    try {
      final snap = await _helpRequestsCol
          .where('status', isEqualTo: 'open')
          .limit(40)
          .get();
      final items = [
        for (final doc in snap.docs)
          if ((doc.data()['journeyType']?.toString() ?? 'new_mother') ==
                  'new_mother' &&
              doc.data()['authorId']?.toString() != uid &&
              _helpRequestVisibleTo(doc.data(), joined))
            {'id': doc.id, ...doc.data()},
      ];
      items.sort((a, b) {
        final am = (a['createdAtMs'] as num?)?.toInt() ?? 0;
        final bm = (b['createdAtMs'] as num?)?.toInt() ?? 0;
        return bm.compareTo(am);
      });
      return items;
    } catch (_) {
      return const [];
    }
  }

  Future<List<Map<String, dynamic>>> getCommunityHelpOffers({
    required String journeyId,
  }) async {
    final uid = _uid;
    final byId = <String, Map<String, dynamic>>{};
    void take(QuerySnapshot<Map<String, dynamic>> snap) {
      for (final doc in snap.docs) {
        final data = doc.data();
        if ((data['journeyType']?.toString() ?? 'new_mother') != 'new_mother') {
          continue;
        }
        byId[doc.id] = {'id': doc.id, ...data};
      }
    }

    try {
      take(
        await _helpOffersCol.where('status', isEqualTo: 'new').limit(40).get(),
      );
    } catch (_) {}
    if (uid != null) {
      try {
        take(
          await _helpOffersCol
              .where('toUserId', isEqualTo: uid)
              .limit(40)
              .get(),
        );
      } catch (_) {}
      try {
        take(
          await _helpOffersCol
              .where('authorId', isEqualTo: uid)
              .limit(40)
              .get(),
        );
      } catch (_) {}
    }
    if (byId.isEmpty) {
      final local = await _readLocalHelpOffers(journeyId);
      for (final item in local) {
        final id = item['id']?.toString() ?? '';
        if (id.isNotEmpty) byId[id] = item;
      }
    } else {
      await _writeLocalHelpOffers(journeyId, byId.values.toList());
    }
    final joined = (await getJoinedCommunityGroups(
      journeyId: 'new_mother',
    )).toSet();
    byId.removeWhere((_, data) {
      final group = data['groupId']?.toString().trim() ?? '';
      if (group.isEmpty) return false;
      if (data['authorId']?.toString() == uid) return false;
      if (data['toUserId']?.toString() == uid) return false;
      return !joined.contains(group);
    });
    final items = byId.values.toList();
    items.sort((a, b) {
      final am = (a['createdAtMs'] as num?)?.toInt() ?? 0;
      final bm = (b['createdAtMs'] as num?)?.toInt() ?? 0;
      return bm.compareTo(am);
    });
    return items;
  }

  Future<List<Map<String, dynamic>>> getHelpOffersForMe({
    required String journeyId,
  }) async {
    final offers = await getCommunityHelpOffers(journeyId: journeyId);
    final uid = _uid;
    if (uid == null) return offers;
    return [
      for (final offer in offers)
        if (offer['toUserId']?.toString() == uid) offer,
    ];
  }

  Future<void> acceptHelpOffer({
    required String offerId,
    required String journeyId,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');
    final offerRef = _helpOffersCol.doc(offerId);
    final offerSnap = await offerRef.get();
    if (!offerSnap.exists || offerSnap.data() == null) {
      throw StateError('Offer not found');
    }
    final offer = offerSnap.data()!;
    final requestId = offer['requestId']?.toString() ?? '';
    final helperName = offer['authorName']?.toString() ?? 'Helper';
    final helperId = offer['authorId']?.toString() ?? '';
    final status = offer['status']?.toString() ?? 'new';
    if (helperId == uid) {
      throw StateError('You cannot accept your own offer');
    }
    if (status != 'new') {
      throw StateError('This offer is no longer available');
    }

    final meta = await _communityAuthorMeta(journeyType: 'new_mother');
    final patch = <String, dynamic>{
      'status': 'accepted',
      'acceptedAtMs': DateTime.now().millisecondsSinceEpoch,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (requestId.isNotEmpty) {
      final requestSnap = await _helpRequestsCol.doc(requestId).get();
      final request = requestSnap.data();
      if (request == null || request['authorId']?.toString() != uid) {
        throw StateError('Only the mother who asked can accept this offer');
      }
      if ((request['status']?.toString() ?? 'open') != 'open') {
        throw StateError('This request is no longer open');
      }
    } else {
      final toUserId = offer['toUserId']?.toString() ?? '';
      if (toUserId.isNotEmpty && toUserId != uid) {
        throw StateError('Someone else already accepted this offer');
      }
      patch['toUserId'] = uid;
      patch['toUserName'] = meta['authorName'];
    }

    await offerRef.set(patch, SetOptions(merge: true));
    final who = meta['authorName']?.toString().trim();
    final name = who == null || who.isEmpty ? 'A mother' : who;
    await _writeCommunityAlert(
      recipientId: helperId,
      journeyId: offer['journeyId']?.toString().isNotEmpty == true
          ? offer['journeyId'].toString()
          : 'new_mother',
      notificationId:
          'help_offer_${offerId}_accepted_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Offer accepted',
      body: '$name accepted your offer.',
      type: 'help_offer',
      sourceId: offerId,
      screen: 'offers',
      peerName: name,
    );

    if (requestId.isNotEmpty) {
      await _helpRequestsCol.doc(requestId).set({
        'status': 'matched',
        'acceptedOfferId': offerId,
        'acceptedHelperId': helperId,
        'acceptedHelperName': helperName,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    // Refresh local offer cache.
    await getHelpOffersForMe(journeyId: journeyId);
  }

  Future<void> completeHelpOffer({required String offerId}) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');
    final offerRef = _helpOffersCol.doc(offerId);
    final offerSnap = await offerRef.get();
    final data = offerSnap.data() ?? const <String, dynamic>{};
    final requestId = data['requestId']?.toString() ?? '';
    await offerRef.set({
      'status': 'completed',
      'completedAtMs': DateTime.now().millisecondsSinceEpoch,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    if (requestId.isNotEmpty) {
      await completeHelpRequest(requestId: requestId);
      return;
    }
    final authorId = data['authorId']?.toString() ?? '';
    final toUserId = data['toUserId']?.toString() ?? '';
    await _writeCommunityAlert(
      recipientId: uid == authorId ? toUserId : authorId,
      journeyId: data['journeyId']?.toString().isNotEmpty == true
          ? data['journeyId'].toString()
          : 'new_mother',
      notificationId:
          'help_offer_${offerId}_completed_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Help marked complete',
      body: 'This help was marked complete.',
      type: 'help_offer',
      sourceId: offerId,
      screen: uid == authorId ? 'requests' : 'offers',
    );
  }

  Stream<List<Map<String, dynamic>>> watchHelpChatMessages({
    required String offerId,
    int limit = 120,
  }) {
    return _helpOffersCol
        .doc(offerId)
        .collection('messages')
        .orderBy('createdAtMs', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) {
          final items = [
            for (final doc in snap.docs) {'id': doc.id, ...doc.data()},
          ];
          return items.reversed.toList();
        });
  }

  Future<void> sendHelpChatMessage({
    required String offerId,
    required String text,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');
    final cleaned = text.trim();
    if (cleaned.isEmpty) throw StateError('Message cannot be empty');
    if (cleaned.length > 2000) throw StateError('Message is too long');

    var authorName = 'Member';
    try {
      final profile = await getProfile(uid);
      final name = profile?.displayName.trim();
      if (name != null && name.isNotEmpty) authorName = name;
    } catch (_) {
      final authName = _auth.currentUser?.displayName?.trim();
      if (authName != null && authName.isNotEmpty) authorName = authName;
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final msgRef = _helpOffersCol.doc(offerId).collection('messages').doc();
    await msgRef.set({
      'text': cleaned,
      'authorId': uid,
      'authorName': authorName,
      'createdAt': FieldValue.serverTimestamp(),
      'createdAtMs': nowMs,
    });
    final offerSnap = await _helpOffersCol.doc(offerId).get();
    final offer = offerSnap.data() ?? const <String, dynamic>{};
    await _helpOffersCol.doc(offerId).set({
      'lastMessageAtMs': nowMs,
      'lastMessageText': cleaned,
      'lastMessageAuthorId': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    final authorId = offer['authorId']?.toString() ?? '';
    var recipientId = uid == authorId
        ? offer['toUserId']?.toString() ?? ''
        : authorId;
    if (recipientId.isEmpty) {
      final requestId = offer['requestId']?.toString() ?? '';
      if (requestId.isNotEmpty) {
        final request = await _helpRequestsCol.doc(requestId).get();
        final requestAuthor = request.data()?['authorId']?.toString() ?? '';
        if (requestAuthor.isNotEmpty && requestAuthor != uid) {
          recipientId = requestAuthor;
        }
      }
    }
    await _writeCommunityAlert(
      recipientId: recipientId,
      journeyId: offer['journeyId']?.toString().isNotEmpty == true
          ? offer['journeyId'].toString()
          : 'new_mother',
      notificationId: 'help_msg_${msgRef.id}',
      title: 'New message',
      body: '$authorName: ${_alertPreview(cleaned)}',
      type: 'help_message',
      sourceId: offerId,
      screen: 'chat',
      messageId: msgRef.id,
      peerName: authorName,
    );
  }

  Stream<List<Map<String, dynamic>>> watchHelpRequestMessages({
    required String requestId,
    int limit = 120,
  }) {
    return _helpRequestsCol
        .doc(requestId)
        .collection('messages')
        .orderBy('createdAtMs', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) {
          final items = [
            for (final doc in snap.docs) {'id': doc.id, ...doc.data()},
          ];
          return items.reversed.toList();
        });
  }

  Future<void> sendHelpRequestMessage({
    required String requestId,
    required String text,
    String peerId = '',
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');
    final cleaned = text.trim();
    if (cleaned.isEmpty) throw StateError('Message cannot be empty');
    if (cleaned.length > 2000) throw StateError('Message is too long');

    final requestSnap = await _helpRequestsCol.doc(requestId).get();
    final request = requestSnap.data() ?? const <String, dynamic>{};
    final authorId = request['authorId']?.toString() ?? '';
    var recipientId = uid == authorId ? peerId.trim() : authorId;
    if (uid == authorId && recipientId.isEmpty) {
      final earlier = await _helpRequestsCol
          .doc(requestId)
          .collection('messages')
          .limit(30)
          .get();
      var latest = 0;
      for (final doc in earlier.docs) {
        final other = doc.data()['authorId']?.toString() ?? '';
        final ms = (doc.data()['createdAtMs'] as num?)?.toInt() ?? 0;
        if (other.isEmpty || other == uid || ms < latest) continue;
        latest = ms;
        recipientId = other;
      }
    }
    if (recipientId.isEmpty || recipientId == uid) {
      throw StateError('This person cannot be messaged');
    }

    var authorName = 'Member';
    try {
      final profile = await getProfile(uid);
      final name = profile?.displayName.trim();
      if (name != null && name.isNotEmpty) authorName = name;
    } catch (_) {
      final authName = _auth.currentUser?.displayName?.trim();
      if (authName != null && authName.isNotEmpty) authorName = authName;
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final msgRef = _helpRequestsCol.doc(requestId).collection('messages').doc();
    await msgRef.set({
      'text': cleaned,
      'authorId': uid,
      'authorName': authorName,
      'toUserId': recipientId,
      'createdAt': FieldValue.serverTimestamp(),
      'createdAtMs': nowMs,
    });
    await _writeCommunityAlert(
      recipientId: recipientId,
      journeyId: request['journeyId']?.toString().isNotEmpty == true
          ? request['journeyId'].toString()
          : 'new_mother',
      notificationId: 'help_req_msg_${msgRef.id}',
      title: 'New message',
      body: '$authorName: ${_alertPreview(cleaned)}',
      type: 'help_message',
      sourceId: requestId,
      screen: 'chat',
      messageId: msgRef.id,
      peerName: authorName,
    );
  }

  Future<void> completeOnboarding({
    required String journeyId,
    required String displayName,
    required String planTier,
    required bool planYearly,
    int? weeksPregnant,
    int? daysPostpartum,
    String? babyName,
    Map<String, dynamic>? personalize,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');

    final region = UserPreferences.instance.isDesi ? 'desi' : 'international';

    final batch = _db.batch();
    batch.set(_userRef(uid), {
      'displayName': displayName.trim(),
      'activeJourneyId': journeyId,
      'onboardingComplete': true,
      'region': region,
      'planTier': planTier,
      'planYearly': planYearly,
      'weeksPregnant': ?weeksPregnant,
      'daysPostpartum': ?daysPostpartum,
      if (babyName != null && babyName.trim().isNotEmpty)
        'babyName': babyName.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(_journeyRef(uid, journeyId), {
      'journeyId': journeyId,
      'plan': {'tier': planTier, 'yearly': planYearly},
      'weeksPregnant': ?weeksPregnant,
      'daysPostpartum': ?daysPostpartum,
      if (babyName != null && babyName.trim().isNotEmpty)
        'babyName': babyName.trim(),
      'personalize': ?personalize,
      'region': region,
      'completedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();

    if (weeksPregnant != null) {
      UserPreferences.instance.ensureWeeksPregnant(weeksPregnant);
    }
    UserPreferences.instance.setJourneyId(journeyId);
  }

  CollectionReference<Map<String, dynamic>> get _localOffersCol =>
      _db.collection('localOffers');

  CollectionReference<Map<String, dynamic>> get _localSupportRequestsCol =>
      _db.collection('localSupportRequests');

  DocumentReference<Map<String, dynamic>> _localFavoritesRef(String uid) =>
      _journeyRef(
        uid,
        'new_mother',
      ).collection('localSupport').doc('favorites');

  String get _localOffersCacheKey => 'local_offers_catalog_v1';

  String get _localSupportCacheKey => 'local_support_requests_$_cacheUid';

  Object? _jsonSafe(Object? value) {
    if (value == null || value is num || value is String || value is bool) {
      return value;
    }
    if (value is FieldValue) return null;
    if (value is Timestamp) return value.millisecondsSinceEpoch;
    if (value is DateTime) return value.millisecondsSinceEpoch;
    if (value is GeoPoint) {
      return {'latitude': value.latitude, 'longitude': value.longitude};
    }
    if (value is List) {
      return [for (final item in value) _jsonSafe(item)];
    }
    if (value is Map) {
      final out = <String, dynamic>{};
      value.forEach((key, item) {
        if (item is FieldValue) return;
        out[key.toString()] = _jsonSafe(item);
      });
      return out;
    }
    return value.toString();
  }

  Map<String, dynamic> _cacheSafeMap(Map<String, dynamic> raw) {
    final safe = _jsonSafe(raw);
    if (safe is Map<String, dynamic>) return safe;
    if (safe is Map) return Map<String, dynamic>.from(safe);
    return {};
  }

  Future<void> _writeJsonList(
    String key,
    List<Map<String, dynamic>> items,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      key,
      jsonEncode([for (final item in items) _cacheSafeMap(item)]),
    );
  }

  Future<List<Map<String, dynamic>>> _readJsonList(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map) Map<String, dynamic>.from(item),
      ];
    } catch (_) {
      return const [];
    }
  }

  List<Map<String, dynamic>> _catalogLocalOffers() {
    const meals = [
      'Fresh, home-cooked meals',
      'Nutritious & recovery friendly',
      'Contactless delivery',
    ];
    return [
      {
        'id': 'catalog_meal_support',
        'title': 'New Mom Meal Support',
        'subtitle': 'Free home-cooked meals (3 days)',
        'detailSubtitle':
            'Free home-cooked meals for new mothers (up to 3 days)',
        'by': 'Happy Kitchen',
        'providerLabel': 'Happy Kitchen (Local Partner)',
        'imageAsset': 'assets/images/nm_meal_lunch.png',
        'categories': ['forMe', 'meals'],
        'durationLabel': 'Up to 3 days',
        'deliveryLabel': 'Within 5 km',
        'included': meals,
        'sponsored': true,
        'radiusKm': 5,
        'offerType': 'Free Support',
      },
      {
        'id': 'catalog_baby_kit',
        'title': 'Baby Essentials Kit',
        'subtitle': 'Diapers, wipes & baby care set',
        'detailSubtitle': 'Diapers, wipes & baby care essentials for newborns',
        'by': 'Little Ones Store',
        'providerLabel': 'Little Ones Store (Local Partner)',
        'imageAsset': 'assets/images/new_mother_tool_diaper.png',
        'categories': ['forBaby'],
        'durationLabel': 'One-time kit',
        'deliveryLabel': 'Within 5 km',
        'included': const [
          'Diapers & wipes',
          'Gentle baby care basics',
          'Contactless delivery',
        ],
        'sponsored': true,
        'radiusKm': 5,
        'offerType': 'Free Support',
      },
      {
        'id': 'catalog_baby_discount',
        'title': '20% off on Baby Products',
        'subtitle': 'Diapers, formula, clothes & more',
        'detailSubtitle': 'Save 20% on diapers, formula, clothes & more',
        'by': 'Baby Mart',
        'providerLabel': 'Baby Mart (Local Partner)',
        'imageAsset': 'assets/images/hospital_bag_hero.png',
        'categories': ['forBaby'],
        'durationLabel': 'This week only',
        'deliveryLabel': 'In-store & delivery',
        'included': const [
          'Diapers & formula',
          'Clothes & accessories',
          'Valid with local ID',
        ],
        'sponsored': true,
        'radiusKm': 10,
        'offerType': 'Discount',
      },
      {
        'id': 'catalog_recovery_pack',
        'title': 'Postpartum Recovery Pack',
        'subtitle': 'Pads, cooling packs & comfort items',
        'detailSubtitle': 'Comfort kit to support early postpartum recovery',
        'by': 'Care Corner',
        'providerLabel': 'Care Corner (Local Partner)',
        'imageAsset': 'assets/images/new_mother_recovery_physical.png',
        'categories': ['forMe'],
        'durationLabel': 'One-time pack',
        'deliveryLabel': 'Within 5 km',
        'included': const [
          'Pads & cooling packs',
          'Comfort essentials',
          'Contactless delivery',
        ],
        'sponsored': true,
        'radiusKm': 5,
        'offerType': 'Free Support',
      },
      {
        'id': 'catalog_community_dinner',
        'title': 'Community Dinner Drop',
        'subtitle': 'Warm dinner for you & baby tonight',
        'detailSubtitle': 'A warm dinner drop for you and baby tonight',
        'by': 'Neighborhood Moms',
        'providerLabel': 'Neighborhood Moms (Community)',
        'imageAsset': 'assets/images/nm_meal_dinner.png',
        'categories': ['forMe', 'meals'],
        'durationLabel': 'Tonight',
        'deliveryLabel': 'Within 5 km',
        'included': const [
          'Fresh, home-cooked dinner',
          'Nutritious & recovery friendly',
          'Contactless delivery',
        ],
        'sponsored': false,
        'radiusKm': 5,
        'offerType': 'Free Support',
      },
    ];
  }

  Future<void> ensureLocalOfferCatalog() async {
    final uid = _uid;
    if (uid == null) return;
    final catalog = _catalogLocalOffers();
    for (var i = 0; i < catalog.length; i++) {
      final item = catalog[i];
      final ref = _localOffersCol.doc(item['id'] as String);
      try {
        final snap = await ref.get();
        if (snap.exists) continue;
        await ref.set({
          ...item,
          'authorId': 'catalog',
          'partnerId': '',
          'catalog': true,
          'status': 'active',
          'favoriteCount': 0,
          'createdAt': FieldValue.serverTimestamp(),
          'createdAtMs': 1000 + i,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {}
    }
  }

  double? _asDouble(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }

  Map<String, dynamic> _offerPlaceFields({
    required double latitude,
    required double longitude,
    required String formattedAddress,
  }) {
    if (!latitude.isFinite ||
        !longitude.isFinite ||
        latitude.abs() > 90 ||
        longitude.abs() > 180) {
      throw StateError('Choose a valid store location before publishing.');
    }
    final address = formattedAddress.trim();
    return {
      'latitude': latitude,
      'longitude': longitude,
      'geohash': encodeGeohash(latitude, longitude),
      'formattedAddress': address,
      'placeLabel': address,
    };
  }

  /// Writes a geohash onto this mother's own offers that were saved earlier
  /// with only latitude and longitude. Other people's offers are not changed.
  Future<void> backfillOwnOfferGeohashes() async {
    final uid = _uid;
    if (uid == null) return;
    List<Map<String, dynamic>> mine;
    try {
      mine = await getMyLocalOffers();
    } catch (_) {
      return;
    }
    for (final item in mine) {
      if ((item['geohash']?.toString() ?? '').isNotEmpty) continue;
      final lat = _asDouble(item['latitude']);
      final lng = _asDouble(item['longitude']);
      final id = item['id']?.toString() ?? '';
      if (id.isEmpty || lat == null || lng == null) continue;
      try {
        await _localOffersCol
            .doc(id)
            .set(
              _offerPlaceFields(
                latitude: lat,
                longitude: lng,
                formattedAddress:
                    item['formattedAddress']?.toString() ??
                    item['placeLabel']?.toString() ??
                    '',
              ),
              SetOptions(merge: true),
            );
      } catch (_) {}
    }
  }

  /// Nearby public offers via geohash ranges. The caller still applies the
  /// precise distance, category, and expiry filters. The mother's position
  /// is not written.
  Future<List<Map<String, dynamic>>> listNearbyLocalOffers({
    required double latitude,
    required double longitude,
    required int radiusKm,
  }) async {
    if (!latitude.isFinite || !longitude.isFinite) {
      throw StateError('A location is needed before nearby offers can load.');
    }
    unawaited(backfillOwnOfferGeohashes());
    final bounds = geohashQueryBounds(
      latitude: latitude,
      longitude: longitude,
      radiusKm: radiusKm.toDouble(),
    );
    final merged = <String, Map<String, dynamic>>{};
    var failures = 0;

    void take(QuerySnapshot<Map<String, dynamic>> snap) {
      for (final doc in snap.docs) {
        final data = doc.data();
        final status = data['status']?.toString() ?? 'active';
        if (status == 'hidden' || status == 'inactive') continue;
        merged[doc.id] = {'id': doc.id, ...data};
      }
    }

    Future<void> read(Query<Map<String, dynamic>> query) async {
      try {
        take(await query.get(const GetOptions(source: Source.server)));
      } catch (_) {
        take(await query.get());
      }
    }

    final reads = <Future<void>>[
      for (final bound in bounds)
        read(
          _localOffersCol
              .orderBy('geohash')
              .startAt([bound.start])
              .endAt([bound.end])
              .limit(80),
        ).catchError((Object _) {
          failures++;
        }),
      read(
        _localOffersCol.where('catalog', isEqualTo: false).limit(120),
      ).catchError((Object _) {}),
    ];
    await Future.wait(reads);
    if (merged.isEmpty && failures == bounds.length) {
      throw StateError(
        'Could not load nearby offers. Check your connection and try again.',
      );
    }
    return merged.values.toList();
  }

  Future<List<Map<String, dynamic>>> getLocalOffersByIds(
    Iterable<String> ids,
  ) async {
    final out = <Map<String, dynamic>>[];
    final seen = <String>{};
    for (final raw in ids) {
      if (out.length >= 40) break;
      final id = raw.trim();
      if (id.isEmpty || !seen.add(id)) continue;
      try {
        final snap = await _localOffersCol.doc(id).get();
        final data = snap.data();
        if (data == null) continue;
        out.add({'id': snap.id, ...data});
      } catch (_) {}
    }
    return out;
  }

  Future<List<Map<String, dynamic>>> listLocalOffers() async {
    final cached = await _readJsonList(_localOffersCacheKey);
    try {
      await ensureLocalOfferCatalog();
      final snap = await _localOffersCol.limit(200).get();
      final remote = [
        for (final doc in snap.docs)
          if ((doc.data()['status']?.toString() ?? 'active') != 'hidden')
            {'id': doc.id, ...doc.data()},
      ];
      remote.sort((a, b) {
        final am = (a['createdAtMs'] as num?)?.toInt() ?? 0;
        final bm = (b['createdAtMs'] as num?)?.toInt() ?? 0;
        return bm.compareTo(am);
      });
      if (remote.isNotEmpty) {
        final uid = _uid;
        if (uid != null) {
          try {
            final mine = await getMyLocalOffers();
            final seen = {
              for (final item in remote) item['id']?.toString() ?? '',
            };
            for (final item in mine) {
              final id = item['id']?.toString() ?? '';
              if (id.isEmpty || seen.contains(id)) continue;
              remote.add(item);
            }
          } catch (_) {}
        }
        try {
          await _writeJsonList(_localOffersCacheKey, remote);
        } catch (_) {}
        return remote;
      }
    } catch (_) {}
    if (cached.isNotEmpty) return cached;
    return [
      for (final item in _catalogLocalOffers())
        {
          ...item,
          'authorId': 'catalog',
          'partnerId': '',
          'catalog': true,
          'favoriteCount': 0,
          'status': 'active',
        },
    ];
  }

  Future<Set<String>> getLocalOfferFavorites() async {
    final uid = _uid;
    if (uid == null) return {};
    try {
      final snap = await _localFavoritesRef(uid).get();
      final raw = snap.data()?['offerIds'];
      if (raw is! List) return {};
      return {for (final id in raw) id.toString()};
    } catch (_) {
      return {};
    }
  }

  Future<bool> toggleLocalOfferFavorite({
    required String offerId,
    required bool currentlyLiked,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('Sign in to save offers');
    final next = !currentlyLiked;
    await _localFavoritesRef(uid).set({
      'offerIds': next
          ? FieldValue.arrayUnion([offerId])
          : FieldValue.arrayRemove([offerId]),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    try {
      await _localOffersCol.doc(offerId).set({
        'favoriteCount': FieldValue.increment(next ? 1 : -1),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
    return next;
  }

  Future<String> createLocalSupportRequest({
    required String offerId,
    required String title,
    required String summary,
    required String imageAsset,
    required String providerName,
    required String partnerId,
    required bool catalog,
    required List<String> categories,
    required String deliveryLabel,
    required DateTime needDate,
    required int days,
    required String note,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('Sign in to request support');
    if (offerId.trim().isEmpty) throw StateError('Choose an offer first');
    if (days < 1) throw StateError('Choose how many days you need');
    if (ownsLocalOffer(partnerId: partnerId)) {
      throw StateError('You cannot request your own offer');
    }
    try {
      final offer = await _localOffersCol.doc(offerId.trim()).get();
      final data = offer.data();
      if (data != null &&
          ownsLocalOffer(
            partnerId: data['partnerId']?.toString() ?? '',
            authorId: data['authorId']?.toString() ?? '',
          )) {
        throw StateError('You cannot request your own offer');
      }
    } on StateError {
      rethrow;
    } catch (_) {}

    final meta = await _communityAuthorMeta(journeyType: 'new_mother');
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final autoApprove = catalog || partnerId.trim().isEmpty;
    final ref = _localSupportRequestsCol.doc();
    final payload = <String, dynamic>{
      'offerId': offerId,
      'title': title.trim(),
      'summary': summary.trim(),
      'imageAsset': imageAsset,
      'providerName': providerName.trim(),
      'partnerId': partnerId.trim(),
      'catalog': catalog,
      'categories': categories,
      'deliveryLabel': deliveryLabel,
      'authorId': uid,
      'authorName': meta['authorName'],
      'note': note.trim(),
      'needDateMs': DateTime(
        needDate.year,
        needDate.month,
        needDate.day,
      ).millisecondsSinceEpoch,
      'days': days,
      'status': autoApprove ? 'approved' : 'submitted',
      'rating': 0,
      'feedback': '',
      'createdAt': FieldValue.serverTimestamp(),
      'createdAtMs': nowMs,
      'updatedAt': FieldValue.serverTimestamp(),
      if (autoApprove) 'approvedAtMs': nowMs,
    };
    await ref.set(payload);
    if (!autoApprove) {
      final ownerId = partnerId.trim();
      if (ownerId.isNotEmpty) {
        try {
          final who = meta['authorName']?.toString().trim();
          final mother = who == null || who.isEmpty ? 'A mother' : who;
          final dayLabel = days == 1 ? '1 day' : '$days days';
          await _notificationsCol(
            ownerId,
            'new_mother',
          ).doc('offer_req_${ref.id}').set({
            'title': 'New request for your offer',
            'body': '$mother asked for "${title.trim()}" ($dayLabel).',
            'type': 'offer_request',
            'sourceId': ref.id,
            'deepLink': 'offer_request',
            'actionStatus': 'pending',
            'journeyId': 'new_mother',
            'isRead': false,
            'dismissed': false,
            'enabled': true,
            'createdAtMs': nowMs,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } catch (_) {}
      }
    }
    final saved = {
      'id': ref.id,
      ..._cacheSafeMap(payload),
      'createdAtMs': nowMs,
    };
    final local = await _readJsonList(_localSupportCacheKey);
    await _writeJsonList(_localSupportCacheKey, [saved, ...local]);
    return ref.id;
  }

  Future<List<Map<String, dynamic>>> getMyLocalSupportRequests() async {
    final local = await _readJsonList(_localSupportCacheKey);
    final uid = _uid;
    if (uid == null) return local;
    final remote = <Map<String, dynamic>>[];
    try {
      final snap = await _localSupportRequestsCol
          .where('authorId', isEqualTo: uid)
          .limit(80)
          .get();
      remote.addAll([
        for (final doc in snap.docs) {'id': doc.id, ...doc.data()},
      ]);
    } catch (_) {}
    final merged = <String, Map<String, dynamic>>{};
    for (final item in [...local, ...remote]) {
      final author = item['authorId']?.toString() ?? '';
      if (author.isNotEmpty && author != uid) continue;
      final id = item['id']?.toString() ?? '';
      if (id.isEmpty) continue;
      merged[id] = item;
    }
    final list = merged.values.toList();
    list.sort((a, b) {
      final am = (a['createdAtMs'] as num?)?.toInt() ?? 0;
      final bm = (b['createdAtMs'] as num?)?.toInt() ?? 0;
      return bm.compareTo(am);
    });
    await _writeJsonList(_localSupportCacheKey, list);
    return list;
  }

  Future<void> completeLocalSupportRequest({
    required String requestId,
    required int rating,
    required String feedback,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('Sign in to save feedback');
    final stars = rating.clamp(1, 5);
    await _localSupportRequestsCol.doc(requestId).set({
      'status': 'completed',
      'rating': stars,
      'feedback': feedback.trim(),
      'completedAtMs': DateTime.now().millisecondsSinceEpoch,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await getMyLocalSupportRequests();
  }

  Future<void> updateLocalSupportStatus({
    required String requestId,
    required String status,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('Sign in to update this request');
    const allowed = {'approved', 'declined', 'delivering', 'completed'};
    if (!allowed.contains(status)) {
      throw StateError('That status is not available');
    }
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await _localSupportRequestsCol.doc(requestId).set({
      'status': status,
      if (status == 'approved') 'approvedAtMs': nowMs,
      if (status == 'declined') 'declinedAtMs': nowMs,
      if (status == 'delivering') 'deliveringAtMs': nowMs,
      if (status == 'completed') 'completedAtMs': nowMs,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    if (status == 'approved' || status == 'declined') {
      await _markOfferRequestNotification(
        requestId: requestId,
        accepted: status == 'approved',
      );
    }
  }

  Future<void> _markOfferRequestNotification({
    required String requestId,
    required bool accepted,
  }) async {
    final uid = _uid;
    if (uid == null || requestId.isEmpty) return;
    final ref = _notificationsCol(
      uid,
      'new_mother',
    ).doc('offer_req_$requestId');
    try {
      final existing = await ref.get();
      if (!existing.exists) return;
      await ref.set({
        'actionStatus': accepted ? 'accepted' : 'declined',
        'isRead': true,
        'readAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  Future<String> publishLocalOffer({
    required String title,
    required String details,
    required String category,
    required String offerType,
    required bool limitArea,
    required String imageAsset,
    required double latitude,
    required double longitude,
    String placeLabel = '',
    String storeName = '',
    String subcategory = '',
    String discountType = 'none',
    double discountValue = 0,
    double originalPrice = 0,
    int? startsAtMs,
    int? expiresAtMs,
    String terms = '',
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('Sign in to publish an offer');
    final cleanedTitle = title.trim();
    final cleanedDetails = details.trim();
    if (cleanedTitle.isEmpty) throw StateError('Add a title for your offer');
    if (cleanedTitle.length > 120) {
      throw StateError('Keep the title under 120 characters');
    }
    if (cleanedDetails.isEmpty) {
      throw StateError(
        'Add a short description so mothers know what you offer',
      );
    }

    final meta = await _communityAuthorMeta(journeyType: 'new_mother');
    final authorName = meta['authorName']?.toString() ?? 'Local partner';
    final name = storeName.trim().isNotEmpty ? storeName.trim() : authorName;
    final commerce = _offerCommerceFields(
      storeName: name,
      subcategory: subcategory,
      discountType: discountType,
      discountValue: discountValue,
      originalPrice: originalPrice,
      startsAtMs: startsAtMs,
      expiresAtMs: expiresAtMs,
      terms: terms,
    );
    final categories = switch (category) {
      'For Baby' => ['forBaby'],
      'For Me' => ['forMe'],
      'Essentials' => ['forMe', 'forBaby'],
      'Discount' => ['forBaby'],
      _ => ['forMe', 'meals'],
    };
    final radiusKm = limitArea ? 5 : 20;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final ref = _localOffersCol.doc();
    await ref.set({
      'title': cleanedTitle,
      'subtitle': cleanedDetails.length > 80
          ? '${cleanedDetails.substring(0, 77)}...'
          : cleanedDetails,
      'detailSubtitle': cleanedDetails,
      'by': name,
      'providerLabel': '$name (Local Partner)',
      'imageAsset': imageAsset,
      'categories': categories,
      'durationLabel': offerType == 'Discount'
          ? 'This week only'
          : 'Up to 3 days',
      'deliveryLabel': limitArea ? 'Within 5 km' : 'Wider local area',
      'included': [
        cleanedDetails,
        limitArea ? 'Delivery within 5 km' : 'Wider local delivery',
        offerType,
      ],
      'sponsored': offerType != 'Free Support',
      'radiusKm': radiusKm,
      ..._offerPlaceFields(
        latitude: latitude,
        longitude: longitude,
        formattedAddress: placeLabel,
      ),
      'offerType': offerType,
      'category': category,
      ...commerce,
      'authorId': uid,
      'partnerId': uid,
      'catalog': false,
      'status': 'active',
      'favoriteCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
      'createdAtMs': nowMs,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<List<Map<String, dynamic>>> getMyLocalOffers() async {
    final uid = _uid;
    if (uid == null) return const [];
    final snap = await _localOffersCol
        .where('authorId', isEqualTo: uid)
        .limit(40)
        .get();
    final remote = [
      for (final doc in snap.docs)
        if ((doc.data()['catalog'] == true) == false &&
            (doc.data()['status']?.toString() ?? 'active') != 'hidden')
          {'id': doc.id, ...doc.data()},
    ];
    remote.sort((a, b) {
      final am = (a['createdAtMs'] as num?)?.toInt() ?? 0;
      final bm = (b['createdAtMs'] as num?)?.toInt() ?? 0;
      return bm.compareTo(am);
    });
    return remote;
  }

  Future<void> updateLocalOffer({
    required String offerId,
    required String title,
    required String details,
    required String category,
    required String offerType,
    required bool limitArea,
    required String imageAsset,
    required double latitude,
    required double longitude,
    String placeLabel = '',
    String storeName = '',
    String subcategory = '',
    String discountType = 'none',
    double discountValue = 0,
    double originalPrice = 0,
    int? startsAtMs,
    int? expiresAtMs,
    String terms = '',
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('Sign in to edit your offer');
    final cleanedTitle = title.trim();
    final cleanedDetails = details.trim();
    if (cleanedTitle.isEmpty) throw StateError('Add a title for your offer');
    if (cleanedTitle.length > 120) {
      throw StateError('Keep the title under 120 characters');
    }
    if (cleanedDetails.isEmpty) {
      throw StateError(
        'Add a short description so mothers know what you offer',
      );
    }
    final categories = switch (category) {
      'For Baby' => ['forBaby'],
      'For Me' => ['forMe'],
      'Essentials' => ['forMe', 'forBaby'],
      'Discount' => ['forBaby'],
      _ => ['forMe', 'meals'],
    };
    final radiusKm = limitArea ? 5 : 20;
    await _localOffersCol
        .doc(offerId)
        .set(
          {
            'title': cleanedTitle,
            'subtitle': cleanedDetails.length > 80
                ? '${cleanedDetails.substring(0, 77)}...'
                : cleanedDetails,
            'detailSubtitle': cleanedDetails,
            'imageAsset': imageAsset,
            'categories': categories,
            'durationLabel': offerType == 'Discount'
                ? 'This week only'
                : 'Up to 3 days',
            'deliveryLabel': limitArea ? 'Within 5 km' : 'Wider local area',
            'included': [
              cleanedDetails,
              limitArea ? 'Delivery within 5 km' : 'Wider local delivery',
              offerType,
            ],
            'sponsored': offerType != 'Free Support',
            'radiusKm': radiusKm,
            ..._offerPlaceFields(
              latitude: latitude,
              longitude: longitude,
              formattedAddress: placeLabel,
            ),
            'offerType': offerType,
            'category': category,
            'by': storeName.trim().isNotEmpty ? storeName.trim() : null,
            ..._offerCommerceFields(
              storeName: storeName,
              subcategory: subcategory,
              discountType: discountType,
              discountValue: discountValue,
              originalPrice: originalPrice,
              startsAtMs: startsAtMs,
              expiresAtMs: expiresAtMs,
              terms: terms,
            ),
            'updatedAt': FieldValue.serverTimestamp(),
          }..removeWhere((key, value) => value == null),
          SetOptions(merge: true),
        );
  }

  Map<String, dynamic> _offerCommerceFields({
    required String storeName,
    required String subcategory,
    required String discountType,
    required double discountValue,
    required double originalPrice,
    int? startsAtMs,
    int? expiresAtMs,
    required String terms,
  }) {
    if (startsAtMs != null &&
        expiresAtMs != null &&
        expiresAtMs <= startsAtMs) {
      throw StateError('The expiry date must be after the start date.');
    }
    final quote = quoteOfferPrice(
      discountType: discountType,
      discountValue: discountValue,
      originalPrice: originalPrice,
    );
    return {
      'storeName': storeName.trim(),
      'subcategory': subcategory.trim(),
      'discountType': quote.discountType,
      'discountValue': quote.discountValue,
      'originalPrice': quote.originalPrice,
      'discountedPrice': quote.discountedPrice,
      'discountPercent': quote.discountPercent,
      'startsAtMs': ?startsAtMs,
      'expiresAtMs': ?expiresAtMs,
      'terms': terms.trim(),
    };
  }

  Future<void> setLocalOfferActive({
    required String offerId,
    required bool active,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('Sign in to update your offer');
    final snap = await _localOffersCol.doc(offerId).get();
    final owner = snap.data()?['authorId']?.toString() ?? '';
    if (owner != uid || snap.data()?['catalog'] == true) {
      throw StateError('Only the owner can change this offer');
    }
    await _localOffersCol.doc(offerId).set({
      'status': active ? 'active' : 'inactive',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteLocalOffer(String offerId) async {
    final uid = _uid;
    if (uid == null) throw StateError('Sign in to delete your offer');
    final snap = await _localOffersCol.doc(offerId).get();
    final owner = snap.data()?['authorId']?.toString() ?? '';
    if (owner != uid || snap.data()?['catalog'] == true) {
      throw StateError('Only the owner can delete this offer');
    }
    await _localOffersCol.doc(offerId).delete();
  }

  Future<List<Map<String, dynamic>>> getPartnerLocalSupportRequests() async {
    final uid = _uid;
    if (uid == null) return const [];
    final snap = await _localSupportRequestsCol
        .where('partnerId', isEqualTo: uid)
        .limit(60)
        .get();
    final remote = [
      for (final doc in snap.docs) {'id': doc.id, ...doc.data()},
    ];
    remote.sort((a, b) {
      final am = (a['createdAtMs'] as num?)?.toInt() ?? 0;
      final bm = (b['createdAtMs'] as num?)?.toInt() ?? 0;
      return bm.compareTo(am);
    });
    return remote;
  }

  Future<Map<String, int>> getPartnerLocalImpact() async {
    final uid = _uid;
    if (uid == null) {
      return {
        'offers': 0,
        'requests': 0,
        'completed': 0,
        'mothers': 0,
        'meals': 0,
        'kits': 0,
      };
    }
    final offers = await _localOffersCol
        .where('authorId', isEqualTo: uid)
        .get();
    final requests = await getPartnerLocalSupportRequests();
    final completed = requests
        .where((item) => item['status'] == 'completed')
        .toList();
    final mothers = <String>{
      for (final item in completed)
        if ((item['authorId']?.toString() ?? '').isNotEmpty)
          item['authorId'].toString(),
    };
    var meals = 0;
    var kits = 0;
    for (final item in completed) {
      final categories = item['categories'];
      if (categories is List && categories.contains('meals')) meals++;
      if (categories is List && categories.contains('forBaby')) kits++;
    }
    return {
      'offers': offers.docs.length,
      'requests': requests.length,
      'completed': completed.length,
      'mothers': mothers.length,
      'meals': meals,
      'kits': kits,
    };
  }

  Stream<List<Map<String, dynamic>>> watchLocalSupportMessages({
    required String requestId,
    int limit = 120,
  }) {
    return _localSupportRequestsCol
        .doc(requestId)
        .collection('messages')
        .orderBy('createdAtMs', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) {
          final items = [
            for (final doc in snap.docs) {'id': doc.id, ...doc.data()},
          ];
          return items.reversed.toList();
        });
  }

  Future<void> sendLocalSupportMessage({
    required String requestId,
    required String text,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('Sign in to send a message');
    final cleaned = text.trim();
    if (cleaned.isEmpty) throw StateError('Message cannot be empty');
    if (cleaned.length > 2000) throw StateError('Message is too long');

    var authorName = 'Member';
    try {
      final profile = await getProfile(uid);
      final name = profile?.displayName.trim();
      if (name != null && name.isNotEmpty) authorName = name;
    } catch (_) {
      final authName = _auth.currentUser?.displayName?.trim();
      if (authName != null && authName.isNotEmpty) authorName = authName;
    }

    final requestRef = _localSupportRequestsCol.doc(requestId);
    final requestSnap = await requestRef.get();
    final request = requestSnap.data();
    if (request == null) {
      throw StateError('This request is no longer available');
    }
    final motherId = request['authorId']?.toString() ?? '';
    final supplierId = request['partnerId']?.toString() ?? '';
    if (uid != motherId && uid != supplierId) {
      throw StateError('You cannot message on this request');
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final msgRef = requestRef.collection('messages').doc();
    await msgRef.set({
      'text': cleaned,
      'authorId': uid,
      'authorName': authorName,
      'createdAt': FieldValue.serverTimestamp(),
      'createdAtMs': nowMs,
    });
    await requestRef.set({
      'lastMessageAtMs': nowMs,
      'lastMessageText': cleaned,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final recipientId = uid == motherId ? supplierId : motherId;
    if (recipientId.isEmpty || recipientId == uid) return;
    final preview = cleaned.length > 90
        ? '${cleaned.substring(0, 87)}...'
        : cleaned;
    final toSupplier = uid == motherId;
    try {
      await _notificationsCol(
        recipientId,
        'new_mother',
      ).doc('support_msg_${msgRef.id}').set({
        'title': toSupplier
            ? 'New message from a mother'
            : 'New message from your supporter',
        'body': '$authorName: $preview',
        'type': 'support_message',
        'sourceId': requestId,
        'messageId': msgRef.id,
        'peerName': authorName,
        'screen': 'chat',
        'deepLink': 'support_chat',
        'journeyId': 'new_mother',
        'isRead': false,
        'dismissed': false,
        'enabled': true,
        'createdAtMs': nowMs,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  String messageFor(Object error) {
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'Firestore permission denied. Enable Firestore and allow signed-in writes.';
        case 'unavailable':
          return 'Firestore is temporarily unavailable. Try again.';
        default:
          return error.message ?? 'Could not save your profile.';
      }
    }
    if (error is StateError) {
      return error.message;
    }
    return 'Could not save your profile. Please try again.';
  }
}
