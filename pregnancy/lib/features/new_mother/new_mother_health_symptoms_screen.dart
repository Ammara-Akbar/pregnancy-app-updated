import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'new_mother_baby_temperature_screen.dart';
import 'new_mother_growth_tracker_screen.dart';
import 'new_mother_vaccine_tracker_screen.dart';

/// Baby Health & Symptoms hub + Check Symptoms flow.
class NewMotherHealthSymptomsScreen extends StatelessWidget {
  const NewMotherHealthSymptomsScreen({
    super.key,
    this.babyName = 'Baby',
    this.daysPostpartum = 14,
  });

  final String babyName;
  final int daysPostpartum;

  Future<void> _open(BuildContext context, Widget page) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tiles = [
      _HubTile(
        title: 'Check Symptoms',
        subtitle: 'Find possible causes & care tips',
        icon: Icons.monitor_heart_outlined,
        iconColor: AppColors.magenta,
        onTap: () => _open(
          context,
          _CheckSymptomsScreen(babyName: babyName),
        ),
      ),
      _HubTile(
        title: 'Illness Log',
        subtitle: 'Record fever, cold, cough, etc.',
        icon: Icons.event_note_outlined,
        iconColor: AppColors.magenta,
        onTap: () => _open(
          context,
          _IllnessLogScreen(babyName: babyName),
        ),
      ),
      _HubTile(
        title: 'Vitals Tracker',
        subtitle: 'Temperature, weight, etc.',
        icon: Icons.thermostat_rounded,
        iconColor: AppColors.magenta,
        onTap: () => _open(
          context,
          _VitalsTrackerScreen(babyName: babyName),
        ),
      ),
      _HubTile(
        title: 'Vaccinations',
        subtitle: 'Schedule and record vaccines',
        icon: Icons.vaccines_outlined,
        iconColor: AppColors.magenta,
        onTap: () => _open(
          context,
          NewMotherVaccineTrackerScreen(
            babyName: babyName,
            daysPostpartum: daysPostpartum,
          ),
        ),
      ),
      _HubTile(
        title: 'When to See a Doctor',
        subtitle: 'Important warning signs',
        icon: Icons.warning_amber_rounded,
        iconColor: const Color(0xFFE07A4A),
        onTap: () => _open(
          context,
          _WhenToSeeDoctorScreen(babyName: babyName),
        ),
      ),
    ];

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
                      'Health & Symptoms',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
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
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: AspectRatio(
                      aspectRatio: 16 / 10,
                      child: Image.asset(
                        'assets/images/new_mother_baby_sleep.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Image.asset(
                          'assets/images/new_mother_health_baby.png',
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: AppColors.blush,
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.child_care_rounded,
                              size: 56,
                              color: AppColors.magenta,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (final t in tiles) ...[
                    _MenuCard(tile: t),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HubTile {
  const _HubTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.tile});

  final _HubTile tile;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: tile.onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.ringPink, width: 1.1),
          ),
          child: Row(
            children: [
              Icon(tile.icon, color: tile.iconColor, size: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tile.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tile.subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Check Symptoms ─────────────────────────────────────────────────────────

class _CheckSymptomsScreen extends StatefulWidget {
  const _CheckSymptomsScreen({required this.babyName});

  final String babyName;

  @override
  State<_CheckSymptomsScreen> createState() => _CheckSymptomsScreenState();
}

class _CheckSymptomsScreenState extends State<_CheckSymptomsScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  late final List<_SymptomItem> _symptoms = [
    _SymptomItem(
      title: 'Fever',
      subtitle: 'High body temperature',
      icon: Icons.thermostat_rounded,
      tips: [
        'Use a reliable thermometer and note the reading and time.',
        'For babies under 3 months, contact a clinician promptly for fever.',
        'Offer feeds and keep ${widget.babyName} comfortably dressed.',
        'Seek urgent care for lethargy, breathing trouble, or poor feeding.',
      ],
    ),
    _SymptomItem(
      title: 'Cough',
      subtitle: 'Frequent or persistent cough',
      icon: Icons.air_rounded,
      tips: [
        'Note if the cough is dry, wet, or comes with wheezing.',
        'Keep ${widget.babyName} upright during feeds and after.',
        'Offer smaller, more frequent feeds if coughing interrupts feeding.',
        'Call a clinician for breathing difficulty, blue lips, or fever with cough.',
      ],
    ),
    _SymptomItem(
      title: 'Cold / Runny Nose',
      subtitle: 'Nasal congestion or discharge',
      icon: Icons.sick_outlined,
      tips: [
        'Saline drops and gentle suction can ease stuffiness before feeds.',
        'Raise the head of the mattress slightly only if your clinician advises.',
        'Watch wet diapers and feeding interest closely.',
        'Seek care if breathing is hard, feeding drops sharply, or fever appears.',
      ],
    ),
    _SymptomItem(
      title: 'Vomiting',
      subtitle: 'Throwing up after feeding',
      icon: Icons.water_drop_outlined,
      tips: [
        'Distinguish spit-up (small, effortless) from forceful vomiting.',
        'Burp during and after feeds; keep ${widget.babyName} upright afterward.',
        'Offer smaller feeds more often if advised by your clinician.',
        'Get urgent help for green/bloody vomit, dehydration signs, or projectile vomiting.',
      ],
    ),
    _SymptomItem(
      title: 'Diarrhea',
      subtitle: 'Loose or frequent stools',
      icon: Icons.baby_changing_station_rounded,
      tips: [
        'Track stool frequency, color, and wet diaper count.',
        'Continue breastmilk or formula unless a clinician says otherwise.',
        'Watch for dehydration: fewer wet diapers, dry mouth, sunken fontanelle.',
        'Call promptly for blood in stool, high fever, or marked lethargy.',
      ],
    ),
    _SymptomItem(
      title: 'Rash',
      subtitle: 'Redness, bumps or irritation',
      icon: Icons.brightness_5_outlined,
      tips: [
        'Note location, spreading pattern, and any fever or itch.',
        'Keep the area clean and dry; avoid harsh soaps and fragrances.',
        'For diaper rash, change promptly and use a barrier cream.',
        'Seek care for purple spots, blistering, swelling of face/lips, or fever with rash.',
      ],
    ),
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<_SymptomItem> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _symptoms;
    return _symptoms
        .where(
          (s) =>
              s.title.toLowerCase().contains(q) ||
              s.subtitle.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;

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
                      'Check Symptoms',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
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
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.ringPink, width: 1.2),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.search_rounded,
                          color: AppColors.textMuted,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            onChanged: (v) => setState(() => _query = v),
                            textInputAction: TextInputAction.search,
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                              hintText: 'Search a symptom (e.g., fever)',
                              hintStyle: TextStyle(
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w500,
                                fontSize: 14,
                              ),
                            ),
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        if (_query.isNotEmpty)
                          IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (items.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.ringPink),
                      ),
                      child: const Text(
                        'No symptoms match your search.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                    )
                  else
                    for (final s in items) ...[
                      _SymptomCard(
                        item: s,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => _SymptomDetailScreen(
                                item: s,
                                babyName: widget.babyName,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SymptomItem {
  const _SymptomItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tips,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<String> tips;
}

class _SymptomCard extends StatelessWidget {
  const _SymptomCard({
    required this.item,
    required this.onTap,
  });

  final _SymptomItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.ringPink, width: 1.1),
          ),
          child: Row(
            children: [
              Icon(item.icon, color: AppColors.magenta, size: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textDark,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SymptomDetailScreen extends StatelessWidget {
  const _SymptomDetailScreen({
    required this.item,
    required this.babyName,
  });

  final _SymptomItem item;
  final String babyName;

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
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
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
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.ringPink),
                    ),
                    child: Row(
                      children: [
                        Icon(item.icon, color: AppColors.magenta, size: 32),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.subtitle,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Care tips for $babyName',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < item.tips.length; i++) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.ringPink),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.blush,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.magenta,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              item.tips[i],
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.4,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.blush,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.ringPink),
                    ),
                    child: const Text(
                      'This guide is educational and not a diagnosis. '
                      'Contact your clinician if you are worried.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Illness Log ────────────────────────────────────────────────────────────

class _IllnessLogScreen extends StatefulWidget {
  const _IllnessLogScreen({required this.babyName});

  final String babyName;

  @override
  State<_IllnessLogScreen> createState() => _IllnessLogScreenState();
}

class _IllnessLogScreenState extends State<_IllnessLogScreen> {
  static const _journeyId = 'new_mother';
  static const _toolType = 'baby_illness_log';

  bool _loading = true;
  List<Map<String, dynamic>> _entries = const [];

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final items = await UserRepository.instance.getProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
      );
      if (!mounted) return;
      setState(() {
        _entries = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _addEntry() async {
    final saved = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(builder: (_) => const _AddIllnessScreen()),
    );
    if (saved == null || !mounted) return;
    final next = [saved, ..._entries];
    setState(() => _entries = next);
    try {
      await UserRepository.instance.saveProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
        items: next.take(80).toList(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Illness entry saved'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  String _formatWhen(Map<String, dynamic> e) {
    final ms = (e['dateMs'] as num?)?.toInt();
    if (ms == null || ms <= 0) return 'Saved';
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    final period = d.hour >= 12 ? 'PM' : 'AM';
    return '${d.day}/${d.month}/${d.year}, $h:$m $period';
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
                      'Illness Log',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _addEntry,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.magenta,
                        ),
                        child: const Text(
                          '+ Add',
                          style: TextStyle(fontWeight: FontWeight.w700),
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
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          Text(
                            'Track how ${widget.babyName} is feeling day to day.',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (_entries.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: AppColors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.ringPink),
                              ),
                              child: const Text(
                                'No illness entries yet. Tap + Add to log one.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            )
                          else
                            for (final e in _entries) ...[
                              Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.ringPink),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.event_note_outlined,
                                      color: AppColors.magenta,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            e['title']?.toString() ?? 'Illness',
                                            style: const TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.textDark,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            _formatWhen(e),
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                          if ((e['note']?.toString() ?? '')
                                              .isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              e['note'].toString(),
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w500,
                                                color: AppColors.textDark,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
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

class _AddIllnessScreen extends StatefulWidget {
  const _AddIllnessScreen();

  @override
  State<_AddIllnessScreen> createState() => _AddIllnessScreenState();
}

class _AddIllnessScreenState extends State<_AddIllnessScreen> {
  String _type = 'Fever';
  final _notesCtrl = TextEditingController();
  late DateTime _at;

  static const _types = [
    'Fever',
    'Cold',
    'Cough',
    'Vomiting',
    'Diarrhea',
    'Rash',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _at = DateTime.now();
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  void _save() {
    Navigator.of(context).pop(<String, dynamic>{
      'id': 'illness_${_at.millisecondsSinceEpoch}',
      'title': _type,
      'note': _notesCtrl.text.trim(),
      'done': true,
      'dateMs': _at.millisecondsSinceEpoch,
      'dateKey': UserRepository.dailyTaskDateKey(_at),
      'kind': 'baby_illness',
    });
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
                      'Add Illness',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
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
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  const Text(
                    'Type',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final t in _types)
                        ChoiceChip(
                          label: Text(t),
                          selected: _type == t,
                          onSelected: (_) => setState(() => _type = t),
                          selectedColor: AppColors.magenta,
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w700,
                            color:
                                _type == t ? Colors.white : AppColors.textDark,
                          ),
                          backgroundColor: AppColors.white,
                          side: BorderSide(
                            color: _type == t
                                ? AppColors.magenta
                                : AppColors.ringPink,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Notes (optional)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.ringPink),
                    ),
                    child: TextField(
                      controller: _notesCtrl,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: 'e.g., fever started overnight',
                        hintStyle: TextStyle(
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.magenta,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    child: const Text(
                      'Save',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Vitals ─────────────────────────────────────────────────────────────────

class _VitalsTrackerScreen extends StatelessWidget {
  const _VitalsTrackerScreen({required this.babyName});

  final String babyName;

  @override
  Widget build(BuildContext context) {
    Future<void> open(Widget page) {
      return Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => page),
      );
    }

    final tiles = [
      (
        'Temperature',
        'Log fever checks',
        Icons.thermostat_rounded,
        () => open(NewMotherBabyTemperatureScreen(babyName: babyName)),
      ),
      (
        'Growth',
        'Weight & height',
        Icons.show_chart_rounded,
        () => open(NewMotherGrowthTrackerScreen(babyName: babyName)),
      ),
    ];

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
                      'Vitals Tracker',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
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
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  for (final t in tiles) ...[
                    Material(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        onTap: t.$4,
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.ringPink),
                          ),
                          child: Row(
                            children: [
                              Icon(t.$3, color: AppColors.magenta, size: 28),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      t.$1,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      t.$2,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.textDark,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── When to see a doctor ───────────────────────────────────────────────────

class _WhenToSeeDoctorScreen extends StatelessWidget {
  const _WhenToSeeDoctorScreen({required this.babyName});

  final String babyName;

  @override
  Widget build(BuildContext context) {
    final signs = [
      'Fever in a baby under 3 months',
      'Difficulty breathing, flaring nostrils, or bluish lips',
      'Won’t wake to feed or is unusually hard to rouse',
      'Fewer wet diapers / signs of dehydration',
      'Seizure, stiff neck, or purple/red rash that doesn’t blanch',
      'Forceful/green vomiting or blood in stool',
    ];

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
                      'When to See a Doctor',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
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
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF0E8),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFF0C8B0)),
                    ),
                    child: Text(
                      'If you’re worried about $babyName, trust your instincts and seek care. '
                      'These are common urgent warning signs:',
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (final s in signs) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.ringPink),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: Color(0xFFE07A4A),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              s,
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.4,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
