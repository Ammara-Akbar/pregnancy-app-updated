import 'package:flutter/foundation.dart';

/// Kept for pricing helpers and legacy Firebase fields.
/// Content is unified — the app no longer offers Desi vs International.
enum ContentRegion { desi, international }

extension ContentRegionX on ContentRegion {
  String get label => 'General';

  String get shortLabel => 'General';

  String get description =>
      'General meals, tips & guidance for everyone.';

  String get currencyCode => 'USD';

  /// Converts a PKR monthly amount label into USD display currency.
  String formatMoney(String pkrAmountLabel) {
    if (pkrAmountLabel == '0') return 'Free';
    final pkr = int.tryParse(pkrAmountLabel) ?? 0;
    // Approx display conversion for UI mock pricing.
    final usd = (pkr / 280).round().clamp(1, 9999);
    return '\$$usd';
  }
}

class UserPreferences extends ChangeNotifier {
  UserPreferences._();
  static final UserPreferences instance = UserPreferences._();

  ContentRegion _region = ContentRegion.international;
  int _weeksPregnant = 12;
  DateTime? _dueDate;
  DateTime? _lastPeriodDate;
  DateTime? _weddingDate;
  String? _journeyId;
  String _language = 'en';

  /// Always general/international — Desi vs International selection was removed.
  ContentRegion get region => ContentRegion.international;

  /// Always false so diet/tips use one general content set.
  bool get isDesi => false;

  int get weeksPregnant => _weeksPregnant;

  String? get journeyId => _journeyId;

  /// App language preference from Settings (`en` or `en_ur`).
  String get language => _language;

  bool get includeUrduTips => _language == 'en_ur';

  bool get isBrideJourney => _journeyId == 'bride';

  /// True only when the user (or Firebase) has set LMP and/or due date.
  bool get hasPregnancyDates => _lastPeriodDate != null || _dueDate != null;

  /// Stored due date only — never invents one when the user skipped logging dates.
  DateTime? get dueDateOrNull => _dueDate;

  DateTime get dueDate {
    if (_dueDate != null) return _dueDate!;
    // Fallback for screens that still require a DateTime; callers should
    // prefer [hasPregnancyDates] / [dueDateOrNull] before displaying.
    final remaining = (40 - _weeksPregnant).clamp(0, 40);
    return DateTime.now().add(Duration(days: remaining * 7));
  }

  DateTime? get lastPeriodDate => _lastPeriodDate;

  DateTime? get weddingDate => _weddingDate;

  /// Gestational age in days from LMP (0-based). Flo-style day counter.
  int get gestationalDays {
    final today = DateTime.now();
    final todayDay = DateTime(today.year, today.month, today.day);
    if (_lastPeriodDate != null) {
      final lmp = DateTime(
        _lastPeriodDate!.year,
        _lastPeriodDate!.month,
        _lastPeriodDate!.day,
      );
      return todayDay.difference(lmp).inDays.clamp(0, 294);
    }
    if (_dueDate != null) {
      final due = DateTime(_dueDate!.year, _dueDate!.month, _dueDate!.day);
      final remaining = due.difference(todayDay).inDays;
      return (280 - remaining).clamp(0, 294);
    }
    // No dates logged yet — do not invent a personal gestational age.
    return 0;
  }

  int get gestationalWeeks => gestationalDays ~/ 7;

  int get gestationalDayOfWeek => gestationalDays % 7;

  /// Current pregnancy week used by home + baby growth (shared source of truth).
  /// Soft default of 12 only when dates were never logged (content fallback).
  int get currentPregnancyWeek {
    if (!hasPregnancyDates) return 12;
    final weeks = gestationalDays ~/ 7;
    return weeks.clamp(1, 42);
  }

  String get gestationalAgeLabel {
    if (!hasPregnancyDates) return 'Add your dates';
    final w = gestationalWeeks;
    final d = gestationalDayOfWeek;
    final weekPart = w == 1 ? '1 week' : '$w weeks';
    final dayPart = d == 1 ? '1 day' : '$d days';
    return '$weekPart, $dayPart';
  }

  void setRegion(ContentRegion region) {
    // Region selection removed — keep a single general content style.
    if (_region == ContentRegion.international) return;
    _region = ContentRegion.international;
    notifyListeners();
  }

  void setJourneyId(String journeyId) {
    final next = journeyId.trim().isEmpty ? null : journeyId;
    if (_journeyId == next) return;
    _journeyId = next;
    notifyListeners();
  }

  void setLanguage(String language) {
    final next = language == 'en_ur' ? 'en_ur' : 'en';
    if (_language == next) return;
    _language = next;
    notifyListeners();
  }

  /// Clears user-scoped session fields (call on sign-out / account switch).
  void clearSessionLocal() {
    _journeyId = null;
    _weddingDate = null;
    _dueDate = null;
    _lastPeriodDate = null;
    _weeksPregnant = 12;
    _language = 'en';
    notifyListeners();
  }

  /// Resets dates before applying another user's Firebase journey data.
  void clearUserDates() {
    _weddingDate = null;
    _dueDate = null;
    _lastPeriodDate = null;
    notifyListeners();
  }

  /// Clears pregnancy timeline after the user skips "Log important dates".
  void clearPregnancyDates() {
    _dueDate = null;
    _lastPeriodDate = null;
    _weeksPregnant = 12;
    notifyListeners();
  }

  void setWeddingDate(DateTime date) {
    _weddingDate = DateTime(date.year, date.month, date.day);
    notifyListeners();
  }

  void clearWeddingDate() {
    _weddingDate = null;
    notifyListeners();
  }

  /// Updates the soft week used for content when dates already exist.
  /// Does **not** invent a due date — skipping onboarding must leave dates empty.
  void ensureWeeksPregnant(int weeks) {
    if (!hasPregnancyDates) return;
    final clamped = weeks.clamp(1, 42);
    if (_weeksPregnant == clamped) return;
    _weeksPregnant = clamped;
    notifyListeners();
  }

  void setWeeksPregnant(int weeks) {
    final clamped = weeks.clamp(1, 42);
    final remaining = (40 - clamped).clamp(0, 40);
    _weeksPregnant = clamped;
    _dueDate = DateTime.now().add(Duration(days: remaining * 7));
    _lastPeriodDate = _dueDate!.subtract(const Duration(days: 280));
    notifyListeners();
  }

  void setDueDate(DateTime date) {
    final today = DateTime.now();
    final clean = DateTime(date.year, date.month, date.day);
    final daysLeft = clean
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    final weeksLeft = (daysLeft / 7).round().clamp(0, 40);
    _dueDate = clean;
    _weeksPregnant = (40 - weeksLeft).clamp(1, 42);
    _lastPeriodDate = clean.subtract(const Duration(days: 280));
    notifyListeners();
  }

  void setLastPeriodDate(DateTime date) {
    final clean = DateTime(date.year, date.month, date.day);
    final today = DateTime.now();
    final days = DateTime(
      today.year,
      today.month,
      today.day,
    ).difference(clean).inDays;
    _lastPeriodDate = clean;
    _dueDate = clean.add(const Duration(days: 280));
    _weeksPregnant = (days / 7).floor().clamp(1, 42);
    notifyListeners();
  }

  /// Stores cycle start without rewriting pregnancy week/due date.
  void setCycleStartDate(DateTime date) {
    _lastPeriodDate = DateTime(date.year, date.month, date.day);
    notifyListeners();
  }
}
