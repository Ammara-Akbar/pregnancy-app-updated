import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'new_mother_baby_profile_screen.dart';
import 'new_mother_baby_sleep_tracker_screen.dart';
import 'new_mother_care_guides_screen.dart';
import 'new_mother_diaper_tracker_screen.dart';
import 'new_mother_feeding_tracker_screen.dart';
import 'new_mother_health_symptoms_screen.dart';
import 'new_mother_hygiene_bath_screen.dart';

/// Baby Care hub — profile, quick actions, today's log, and tip.
class NewMotherBabyScreen extends StatefulWidget {
  const NewMotherBabyScreen({
    super.key,
    required this.daysPostpartum,
    this.motherName = 'Ayesha',
    this.babyName = 'Aaira',
    this.weightKg = 6.20,
    this.heightCm = 62.0,
    this.feedingType = 'Breastfeeding',
    this.onBack,
    this.onSelectTab,
    this.onOpenBabyProfile,
  });

  final int daysPostpartum;
  final String motherName;
  final String babyName;
  final double weightKg;
  final double heightCm;
  final String feedingType;
  final VoidCallback? onBack;
  final ValueChanged<int>? onSelectTab;
  final VoidCallback? onOpenBabyProfile;

  @override
  State<NewMotherBabyScreen> createState() => _NewMotherBabyScreenState();
}

class _NewMotherBabyScreenState extends State<NewMotherBabyScreen>
    with WidgetsBindingObserver {
  static const _journeyId = 'new_mother';
  static const _toolType = 'baby_daily';

  bool _loading = true;
  bool _loadInFlight = false;
  String _loadedDateKey = '';

  late String _babyName = widget.babyName;
  late double _weightKg = widget.weightKg;
  late double _heightCm = widget.heightCm;
  late String _feedingType = widget.feedingType;
  DateTime? _birthDate;

  int _feedCount = 0;
  int _sleepMinutes = 0;
  int _wetCount = 0;
  int _dirtyCount = 0;
  int _diaperCount = 0;

  String get _ageLabel {
    final days = widget.daysPostpartum.clamp(0, 9999);
    if (days <= 0) return 'Newborn today';
    if (days < 7) return '$days ${days == 1 ? 'Day' : 'Days'} Old';
    final weeks = days ~/ 7;
    final extra = days % 7;
    if (extra == 0) {
      return '$weeks ${weeks == 1 ? 'Week' : 'Weeks'} Old';
    }
    return '$weeks ${weeks == 1 ? 'Week' : 'Weeks'}, $extra ${extra == 1 ? 'Day' : 'Days'} Old';
  }

  String get _sleepLabel {
    if (_sleepMinutes <= 0) return 'Not logged';
    final h = _sleepMinutes ~/ 60;
    final m = _sleepMinutes % 60;
    if (h <= 0) return '${m}m';
    if (m <= 0) return '${h}h';
    return '${h}h ${m}m';
  }

  String get _diaperLabel {
    if (_wetCount == 0 && _dirtyCount == 0) {
      if (_diaperCount <= 0) return 'Not logged';
      return '$_diaperCount changes';
    }
    return '$_wetCount wet • $_dirtyCount dirty';
  }

  String get _feedLabel {
    if (_feedCount <= 0) return 'Not logged';
    return '$_feedCount ${_feedCount == 1 ? 'time' : 'times'}';
  }

  String get _careTip {
    final d = widget.daysPostpartum;
    if (d <= 14) {
      return 'Burp your baby after each feed to reduce gas and fussiness.';
    }
    if (d <= 42) {
      return 'Keep feeds frequent and watch wet diapers — they show $_babyName is getting enough milk.';
    }
    if (d <= 90) {
      return 'Short supervised tummy time helps build neck strength. Stop if $_babyName gets fussy.';
    }
    return 'Keep a gentle routine for sleep, feeds, and play. Ask your doctor about sudden changes.';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    UserPreferences.instance.setJourneyId(_journeyId);
    _birthDate =
        DateTime.now().subtract(Duration(days: widget.daysPostpartum));
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _ensureTodayData();
  }

  @override
  void didUpdateWidget(covariant NewMotherBabyScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.babyName != widget.babyName ||
        oldWidget.weightKg != widget.weightKg ||
        oldWidget.heightCm != widget.heightCm ||
        oldWidget.feedingType != widget.feedingType ||
        oldWidget.daysPostpartum != widget.daysPostpartum) {
      setState(() {
        _babyName = widget.babyName;
        _weightKg = widget.weightKg;
        _heightCm = widget.heightCm;
        _feedingType = widget.feedingType;
        _birthDate = DateTime.now()
            .subtract(Duration(days: widget.daysPostpartum));
      });
      _load();
    }
  }

  void _ensureTodayData() {
    final todayKey = UserRepository.dailyTaskDateKey();
    if (_loadedDateKey.isEmpty || _loadedDateKey != todayKey) {
      _load();
    }
  }

  Future<void> _load() async {
    if (_loadInFlight) return;
    _loadInFlight = true;
    final todayKey = UserRepository.dailyTaskDateKey();
    try {
      final repo = UserRepository.instance;
      final results = await Future.wait([
        repo.getProfileToolItems(journeyId: _journeyId, toolType: _toolType),
        repo.hydrateLocalFromJourney(_journeyId),
        repo.getFeedingLogs(journeyId: _journeyId),
        repo.getDiaperLogs(journeyId: _journeyId),
        repo.getBabySleepLogs(journeyId: _journeyId),
      ]);

      final dailyItems = results[0] as List<Map<String, dynamic>>;
      final journey = results[1] as Map<String, dynamic>?;
      final feedingData = results[2] as Map<String, dynamic>;
      final diaperData = results[3] as Map<String, dynamic>;
      final sleepData = results[4] as Map<String, dynamic>;

      var name = _babyName;
      var weight = _weightKg;
      var height = _heightCm;
      var feeding = _feedingType;
      DateTime? birth = _birthDate;
      if (journey != null) {
        final personalize = journey['personalize'];
        if (personalize is Map) {
          final map = Map<String, dynamic>.from(personalize);
          final bn = map['babyName']?.toString().trim();
          if (bn != null && bn.isNotEmpty) name = bn;
          final w = map['babyWeightKg'];
          if (w is num) weight = w.toDouble();
          final h = map['babyHeightCm'];
          if (h is num) height = h.toDouble();
          final f = map['feedingType']?.toString().trim();
          if (f != null && f.isNotEmpty) feeding = f;
          final bd = map['birthDate'] ?? map['deliveryDate'];
          final parsed = _parseDate(bd);
          if (parsed != null) birth = parsed;
        }
        final jBaby = journey['babyName']?.toString().trim();
        if (jBaby != null && jBaby.isNotEmpty) name = jBaby;
      }

      Map<String, dynamic>? today;
      for (final item in dailyItems) {
        if (item['id']?.toString() == todayKey) {
          today = item;
          break;
        }
      }

      final feedEntries = ((feedingData['entries'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .where((e) => e['dateKey']?.toString() == todayKey)
          .toList();
      final diaperEntries = ((diaperData['entries'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .where((e) => e['dateKey']?.toString() == todayKey)
          .toList();
      final sleepEntries = ((sleepData['entries'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .where((e) => e['dateKey']?.toString() == todayKey)
          .toList();

      var wet = 0;
      var dirty = 0;
      for (final e in diaperEntries) {
        final type = e['type']?.toString() ?? 'wet';
        if (type == 'dirty') {
          dirty++;
        } else if (type == 'mixed') {
          wet++;
          dirty++;
        } else {
          wet++;
        }
      }

      var sleepMin = 0;
      for (final e in sleepEntries) {
        sleepMin += (e['durationMin'] as num?)?.toInt() ?? 0;
      }

      final feedCount = feedEntries.isNotEmpty
          ? feedEntries.length
          : ((today?['feedCount'] as num?)?.toInt() ?? 0);
      final diaperCount = diaperEntries.isNotEmpty
          ? diaperEntries.length
          : ((today?['diaperCount'] as num?)?.toInt() ?? 0);
      if (sleepMin <= 0) {
        final hours = (today?['sleepHours'] as num?)?.toInt() ?? 0;
        sleepMin = hours * 60;
      }

      if (!mounted) return;
      setState(() {
        _babyName = name;
        _weightKg = weight;
        _heightCm = height;
        _feedingType = feeding;
        _birthDate = birth;
        _feedCount = feedCount;
        _diaperCount = diaperCount;
        _wetCount = wet;
        _dirtyCount = dirty;
        _sleepMinutes = sleepMin;
        _loadedDateKey = todayKey;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadedDateKey = todayKey;
        _loading = false;
      });
    } finally {
      _loadInFlight = false;
    }
  }

  DateTime? _parseDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return DateTime(raw.year, raw.month, raw.day);
    try {
      final d = (raw as dynamic).toDate() as DateTime;
      return DateTime(d.year, d.month, d.day);
    } catch (_) {
      if (raw is num) {
        final d = DateTime.fromMillisecondsSinceEpoch(raw.toInt());
        return DateTime(d.year, d.month, d.day);
      }
    }
    return null;
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
    if (mounted) await _load();
  }

  Future<void> _openBabyProfile() async {
    if (widget.onOpenBabyProfile != null) {
      widget.onOpenBabyProfile!();
      return;
    }
    final result = await Navigator.of(context).push<NewMotherBabyProfileData>(
      MaterialPageRoute(
        builder: (_) => NewMotherBabyProfileScreen(
          initial: NewMotherBabyProfileData(
            name: _babyName,
            weightKg: _weightKg,
            heightCm: _heightCm,
            feeding: _feedingType,
            birthDate: _birthDate,
          ),
          daysPostpartum: widget.daysPostpartum,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _babyName = result.name;
      _weightKg = result.weightKg;
      _heightCm = result.heightCm;
      _feedingType = result.feeding;
      _birthDate = result.birthDate;
    });
  }

  Future<void> _bumpFeed() async {
    await _bumpDailyField('feedCount');
  }

  Future<void> _bumpSleep() async {
    await _open(NewMotherBabySleepTrackerScreen(babyName: _babyName));
  }

  Future<void> _bumpDiaper() async {
    await _open(const NewMotherDiaperTrackerScreen());
  }

  Future<void> _bumpDailyField(String field, {int by = 1, int max = 30}) async {
    final todayKey = _loadedDateKey.isEmpty
        ? UserRepository.dailyTaskDateKey()
        : _loadedDateKey;
    final items = await UserRepository.instance.getProfileToolItems(
      journeyId: _journeyId,
      toolType: _toolType,
    );
    Map<String, dynamic>? existing;
    for (final item in items) {
      if (item['id']?.toString() == todayKey) {
        existing = Map<String, dynamic>.from(item);
        break;
      }
    }
    final today = existing ??
        <String, dynamic>{
          'id': todayKey,
          'title': 'Baby care $todayKey',
          'note': 'Daily baby care stats',
          'done': false,
          'dateMs': DateTime.now().millisecondsSinceEpoch,
          'feedCount': 0,
          'diaperCount': 0,
          'sleepHours': 0,
          'tummyMin': 0,
        };
    final cur = (today[field] as num?)?.toInt() ?? 0;
    final nextVal = (cur + by).clamp(0, max);
    today[field] = nextVal;
    today['updatedAtMs'] = DateTime.now().millisecondsSinceEpoch;
    await UserRepository.instance.saveProfileToolItems(
      journeyId: _journeyId,
      toolType: _toolType,
      items: [
        today,
        ...items.where((e) => e['id']?.toString() != todayKey),
      ].take(14).toList(),
    );
    if (!mounted) return;
    if (field == 'feedCount') {
      setState(() => _feedCount = nextVal);
    }
  }

  void _handleBack() {
    if (widget.onBack != null) {
      widget.onBack!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
              child: SizedBox(
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Text(
                      'Baby Care',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: _handleBack,
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.magenta),
                    )
                  : RefreshIndicator(
                      color: AppColors.magenta,
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          _ProfileCard(
                            babyName: _babyName,
                            ageLabel: _ageLabel,
                            onProfile: _openBabyProfile,
                          ),
                          const SizedBox(height: 16),
                          _QuickGrid(
                            onFeeding: () =>
                                _open(NewMotherFeedingTrackerScreen(
                                  babyName: _babyName,
                                  daysPostpartum: widget.daysPostpartum,
                                )),
                            onSleep: () => _open(
                              NewMotherBabySleepTrackerScreen(
                                babyName: _babyName,
                              ),
                            ),
                            onDiapers: () =>
                                _open(const NewMotherDiaperTrackerScreen()),
                            onBath: () => _open(
                              NewMotherHygieneBathScreen(
                                babyName: _babyName,
                                daysPostpartum: widget.daysPostpartum,
                              ),
                            ),
                            onHealth: () => _open(
                              NewMotherHealthSymptomsScreen(
                                babyName: _babyName,
                                daysPostpartum: widget.daysPostpartum,
                              ),
                            ),
                            onGuides: () => _open(
                              NewMotherCareGuidesScreen(babyName: _babyName),
                            ),
                          ),
                          const SizedBox(height: 18),
                          _TodaysLogCard(
                            feedLabel: _feedLabel,
                            sleepLabel: _sleepLabel,
                            diaperLabel: _diaperLabel,
                            onViewAll: () => _open(
                              _TodaysLogAllScreen(
                                babyName: _babyName,
                                feedLabel: _feedLabel,
                                sleepLabel: _sleepLabel,
                                diaperLabel: _diaperLabel,
                                onFeeding: () => _open(
                                  NewMotherFeedingTrackerScreen(
                                    babyName: _babyName,
                                    daysPostpartum: widget.daysPostpartum,
                                  ),
                                ),
                                onSleep: () => _open(
                                  NewMotherBabySleepTrackerScreen(
                                    babyName: _babyName,
                                  ),
                                ),
                                onDiapers: () => _open(
                                  const NewMotherDiaperTrackerScreen(),
                                ),
                              ),
                            ),
                            onFeedTap: () =>
                                _open(NewMotherFeedingTrackerScreen(
                                  babyName: _babyName,
                                  daysPostpartum: widget.daysPostpartum,
                                )),
                            onSleepTap: () => _open(
                              NewMotherBabySleepTrackerScreen(
                                babyName: _babyName,
                              ),
                            ),
                            onDiaperTap: () =>
                                _open(const NewMotherDiaperTrackerScreen()),
                            onFeedAdd: _bumpFeed,
                            onSleepAdd: _bumpSleep,
                            onDiaperAdd: _bumpDiaper,
                          ),
                          const SizedBox(height: 14),
                          _TipCard(tip: _careTip),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.babyName,
    required this.ageLabel,
    required this.onProfile,
  });

  final String babyName;
  final String ageLabel;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFE4EE),
            Color(0xFFF8D6E8),
            Color(0xFFF0D4F0),
          ],
        ),
        border: Border.all(color: AppColors.ringPink, width: 1.2),
      ),
      child: Row(
        children: [
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: AppColors.magenta.withValues(alpha: 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/images/new_mother_baby_face.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: AppColors.white,
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.child_care_rounded,
                    color: AppColors.magenta,
                    size: 36,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  babyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  ageLabel,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 10),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  child: InkWell(
                    onTap: onProfile,
                    borderRadius: BorderRadius.circular(22),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: AppColors.ringPink),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Baby Profile',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.magenta,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: AppColors.magenta,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickGrid extends StatelessWidget {
  const _QuickGrid({
    required this.onFeeding,
    required this.onSleep,
    required this.onDiapers,
    required this.onBath,
    required this.onHealth,
    required this.onGuides,
  });

  final VoidCallback onFeeding;
  final VoidCallback onSleep;
  final VoidCallback onDiapers;
  final VoidCallback onBath;
  final VoidCallback onHealth;
  final VoidCallback onGuides;

  @override
  Widget build(BuildContext context) {
    final items = <({
      String label,
      IconData icon,
      String asset,
      Color tint,
      Color iconColor,
      VoidCallback onTap,
    })>[
      (
        label: 'Feeding',
        icon: Icons.local_drink_rounded,
        asset: 'assets/images/baby_care_icon_feeding.png',
        tint: const Color(0xFFFFE6EF),
        iconColor: const Color(0xFFE85A8C),
        onTap: onFeeding,
      ),
      (
        label: 'Sleep',
        icon: Icons.nightlight_round,
        asset: 'assets/images/baby_care_icon_sleep.png',
        tint: const Color(0xFFEDE7F8),
        iconColor: const Color(0xFF8B6BC4),
        onTap: onSleep,
      ),
      (
        label: 'Diapers',
        icon: Icons.baby_changing_station_rounded,
        asset: 'assets/images/baby_care_icon_diaper.png',
        tint: const Color(0xFFE3F4FB),
        iconColor: const Color(0xFF4AA8D0),
        onTap: onDiapers,
      ),
      (
        label: 'Bath & Hygiene',
        icon: Icons.bathtub_outlined,
        asset: 'assets/images/baby_care_icon_bath.png',
        tint: const Color(0xFFE8E4F8),
        iconColor: const Color(0xFF6B5BC4),
        onTap: onBath,
      ),
      (
        label: 'Health &\nSymptoms',
        icon: Icons.medical_services_outlined,
        asset: 'assets/images/baby_care_icon_health.png',
        tint: const Color(0xFFFFE8EE),
        iconColor: const Color(0xFFE06A7A),
        onTap: onHealth,
      ),
      (
        label: 'Care Guides',
        icon: Icons.menu_book_rounded,
        asset: 'assets/images/baby_care_icon_guides.png',
        tint: const Color(0xFFEDE8F8),
        iconColor: const Color(0xFF8B6BC4),
        onTap: onGuides,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.92,
      ),
      itemBuilder: (context, i) {
        final item = items[i];
        return Material(
          color: item.tint,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            onTap: item.onTap,
            borderRadius: BorderRadius.circular(20),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: item.iconColor.withValues(alpha: 0.28),
                  width: 1.2,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      item.asset,
                      width: 40,
                      height: 40,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Icon(
                        item.icon,
                        size: 32,
                        color: item.iconColor,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      item.label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TodaysLogCard extends StatelessWidget {
  const _TodaysLogCard({
    required this.feedLabel,
    required this.sleepLabel,
    required this.diaperLabel,
    required this.onViewAll,
    required this.onFeedTap,
    required this.onSleepTap,
    required this.onDiaperTap,
    required this.onFeedAdd,
    required this.onSleepAdd,
    required this.onDiaperAdd,
  });

  final String feedLabel;
  final String sleepLabel;
  final String diaperLabel;
  final VoidCallback onViewAll;
  final VoidCallback onFeedTap;
  final VoidCallback onSleepTap;
  final VoidCallback onDiaperTap;
  final VoidCallback onFeedAdd;
  final VoidCallback onSleepAdd;
  final VoidCallback onDiaperAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.ringPink.withValues(alpha: 0.65)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  "Today's Log",
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              InkWell(
                onTap: onViewAll,
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'View All',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.magenta,
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: AppColors.magenta,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _LogRow(
            icon: Icons.local_drink_rounded,
            asset: 'assets/images/baby_care_icon_feeding.png',
            tint: const Color(0xFFFFE6EF),
            iconColor: const Color(0xFFE85A8C),
            title: 'Feeding',
            value: feedLabel,
            onTap: onFeedTap,
            onAdd: onFeedAdd,
          ),
          _LogRow(
            icon: Icons.nightlight_round,
            asset: 'assets/images/baby_care_icon_sleep.png',
            tint: const Color(0xFFEDE7F8),
            iconColor: const Color(0xFF8B6BC4),
            title: 'Sleep',
            value: sleepLabel,
            onTap: onSleepTap,
            onAdd: onSleepAdd,
          ),
          _LogRow(
            icon: Icons.baby_changing_station_rounded,
            asset: 'assets/images/baby_care_icon_diaper.png',
            tint: const Color(0xFFE3F4FB),
            iconColor: const Color(0xFF4AA8D0),
            title: 'Diapers',
            value: diaperLabel,
            onTap: onDiaperTap,
            onAdd: onDiaperAdd,
            showDivider: false,
          ),
        ],
      ),
    );
  }
}

class _LogRow extends StatelessWidget {
  const _LogRow({
    required this.icon,
    required this.asset,
    required this.tint,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.onTap,
    required this.onAdd,
    this.showDivider = true,
  });

  final IconData icon;
  final String asset;
  final Color tint;
  final Color iconColor;
  final String title;
  final String value;
  final VoidCallback onTap;
  final VoidCallback onAdd;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Image.asset(
                    asset,
                    width: 24,
                    height: 24,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) =>
                        Icon(icon, size: 20, color: iconColor),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: 10),
                Material(
                  color: AppColors.magenta,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onAdd,
                    child: const SizedBox(
                      width: 30,
                      height: 30,
                      child: Icon(
                        Icons.add_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            color: AppColors.ringPink.withValues(alpha: 0.55),
          ),
      ],
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.tip});

  final String tip;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFE8F0), Color(0xFFF8DCE8)],
        ),
        border: Border.all(color: AppColors.ringPink.withValues(alpha: 0.7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Image.asset(
              'assets/images/baby_care_icon_tip.png',
              width: 26,
              height: 26,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.lightbulb_rounded,
                color: Color(0xFFF0B429),
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Today's Baby Care Tip",
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tip,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Companion screens ──────────────────────────────────────────────────────

class _TodaysLogAllScreen extends StatelessWidget {
  const _TodaysLogAllScreen({
    required this.babyName,
    required this.feedLabel,
    required this.sleepLabel,
    required this.diaperLabel,
    required this.onFeeding,
    required this.onSleep,
    required this.onDiapers,
  });

  final String babyName;
  final String feedLabel;
  final String sleepLabel;
  final String diaperLabel;
  final VoidCallback onFeeding;
  final VoidCallback onSleep;
  final VoidCallback onDiapers;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      appBar: AppBar(
        backgroundColor: AppColors.softPink,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: AppColors.textDark,
          ),
        ),
        title: Text(
          "$babyName's Log",
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _FullLogTile(
            title: 'Feeding',
            value: feedLabel,
            icon: Icons.local_drink_rounded,
            tint: const Color(0xFFFFE6EF),
            iconColor: const Color(0xFFE85A8C),
            onTap: onFeeding,
          ),
          const SizedBox(height: 10),
          _FullLogTile(
            title: 'Sleep',
            value: sleepLabel,
            icon: Icons.nightlight_round,
            tint: const Color(0xFFEDE7F8),
            iconColor: const Color(0xFF8B6BC4),
            onTap: onSleep,
          ),
          const SizedBox(height: 10),
          _FullLogTile(
            title: 'Diapers',
            value: diaperLabel,
            icon: Icons.baby_changing_station_rounded,
            tint: const Color(0xFFE3F4FB),
            iconColor: const Color(0xFF4AA8D0),
            onTap: onDiapers,
          ),
        ],
      ),
    );
  }
}

class _FullLogTile extends StatelessWidget {
  const _FullLogTile({
    required this.title,
    required this.value,
    required this.icon,
    required this.tint,
    required this.iconColor,
    required this.onTap,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color tint;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

