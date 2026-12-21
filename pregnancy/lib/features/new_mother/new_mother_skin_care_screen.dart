import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'new_mother_care_log_forms.dart';

const _kHero = 'assets/images/skincare_hero.jpg';
const _kCheck = 'assets/images/skincare_icon_check.png';
const _kObserve = 'assets/images/skincare_icon_observe.png';
const _kBottle = 'assets/images/skincare_icon_bottle.png';
const _kBorder = Color(0xFFF0D5DE);
const _kBg = Color(0xFFFDF1F3);

const _observations = [
  'Looks good',
  'Looks dry',
  'Mild redness',
  'Diaper rash',
];

/// Skin Care — today's routine, products, recent logs, Firebase save.
class NewMotherSkinCareScreen extends StatefulWidget {
  const NewMotherSkinCareScreen({super.key});

  @override
  State<NewMotherSkinCareScreen> createState() =>
      _NewMotherSkinCareScreenState();
}

class _NewMotherSkinCareScreenState extends State<NewMotherSkinCareScreen> {
  static const _journeyId = 'new_mother';
  static const _toolType = 'baby_skin_care';

  bool _loading = true;
  bool _saving = false;
  List<Map<String, dynamic>> _logs = const [];
  final Set<String> _products = {'moisturizer'};
  String _observation = 'Looks good';

  String get _todayKey => UserRepository.dailyTaskDateKey();

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  DateTime _at(Map<String, dynamic> item) {
    final ms = (item['dateMs'] as num?)?.toInt() ?? 0;
    if (ms > 0) return DateTime.fromMillisecondsSinceEpoch(ms);
    return DateTime.now();
  }

  String _clock(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    final period = d.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }

  String _whenLabel(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    if (day == today) return 'Today, ${_clock(d)}';
    if (day == today.subtract(const Duration(days: 1))) {
      return 'Yesterday, ${_clock(d)}';
    }
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[d.month - 1]} ${d.day}, ${_clock(d)}';
  }

  List<String> _productsOf(Map<String, dynamic> log) {
    final raw = log['products'];
    if (raw is List) {
      return [
        for (final item in raw)
          if (item.toString().trim().isNotEmpty) item.toString(),
      ];
    }
    return const [];
  }

  Map<String, dynamic>? get _todayMoisturizer {
    for (final log in _logs) {
      if (log['dateKey']?.toString() != _todayKey) continue;
      final products = _productsOf(log);
      final title = log['title']?.toString().toLowerCase() ?? '';
      if (products.contains('moisturizer') || title.contains('moisturizer')) {
        return log;
      }
    }
    return null;
  }

  String get _todayObservation {
    for (final log in _logs) {
      if (log['dateKey']?.toString() != _todayKey) continue;
      final value = (log['observation'] ?? log['note'] ?? '').toString().trim();
      if (value.isNotEmpty) return value;
    }
    return _observation;
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final logs = await UserRepository.instance.getProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
      );
      logs.sort((a, b) => _at(b).compareTo(_at(a)));
      if (!mounted) return;
      setState(() {
        _logs = logs;
        _loading = false;
        final todayObs = _todayObservationFrom(logs);
        if (todayObs != null) _observation = todayObs;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String? _todayObservationFrom(List<Map<String, dynamic>> logs) {
    for (final log in logs) {
      if (log['dateKey']?.toString() != _todayKey) continue;
      final value = (log['observation'] ?? '').toString().trim();
      if (value.isNotEmpty) return value;
    }
    return null;
  }

  Future<void> _pickObservation() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Skin observation',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF2C2430),
                ),
              ),
              const SizedBox(height: 8),
              for (final option in _observations)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    option,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: _observation == option
                      ? Image.asset(_kCheck, width: 22, height: 22)
                      : null,
                  onTap: () => Navigator.pop(ctx, option),
                ),
            ],
          ),
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() => _observation = picked);
  }

  Future<void> _logSkinCare() async {
    if (_saving) return;
    final entry = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(builder: (_) => const LogSkinCareScreen()),
    );
    if (entry == null || !mounted) return;
    setState(() => _saving = true);
    final next = [entry, ..._logs];
    try {
      await UserRepository.instance.saveProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
        items: next.take(60).toList(),
      );
      if (!mounted) return;
      setState(() {
        _logs = next;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Skin care saved'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _openLog(Map<String, dynamic> log) async {
    final products = _productsOf(log);
    final observation = (log['observation'] ?? log['note'] ?? '').toString();
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                log['title']?.toString() ?? 'Skin care',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF2C2430),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _whenLabel(_at(log)),
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              if (observation.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  observation,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2C2430),
                  ),
                ),
              ],
              if (products.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  products
                      .map(
                        (p) => switch (p) {
                          'moisturizer' => 'Moisturizer',
                          'rash' => 'Rash Cream',
                          _ => 'Other',
                        },
                      )
                      .join(' · '),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await _deleteLog(log['id']?.toString() ?? '');
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.magenta,
                    side: const BorderSide(color: AppColors.magenta),
                  ),
                  child: const Text('Delete'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _deleteLog(String id) async {
    if (id.isEmpty) return;
    final next = [
      for (final log in _logs)
        if (log['id']?.toString() != id) log,
    ];
    try {
      await UserRepository.instance.saveProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
        items: next,
      );
      if (!mounted) return;
      setState(() => _logs = next);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final moisturizer = _todayMoisturizer;
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
                    child: SizedBox(
                      height: 48,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const Text(
                            'Skin Care',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF2C2430),
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: IconButton(
                              onPressed: () =>
                                  Navigator.of(context).maybePop(),
                              icon: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                size: 18,
                                color: Color(0xFF2C2430),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.magenta,
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(0, 0, 0, 16),
                        children: [
                          Image.asset(
                            _kHero,
                            width: double.infinity,
                            fit: BoxFit.fitWidth,
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Today's Routine",
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF2C2430),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _RoutineCard(
                                  leading: moisturizer != null
                                      ? Image.asset(
                                          _kCheck,
                                          width: 28,
                                          height: 28,
                                        )
                                      : const _EmptyCheck(),
                                  title: 'Moisturizer / Oil',
                                  subtitle: moisturizer == null
                                      ? 'Not applied yet today'
                                      : 'Applied today at ${_clock(_at(moisturizer))}',
                                  onTap: () => setState(() {
                                    if (_products.contains('moisturizer')) {
                                      _products.remove('moisturizer');
                                    } else {
                                      _products.add('moisturizer');
                                    }
                                  }),
                                ),
                                const SizedBox(height: 10),
                                _RoutineCard(
                                  leading: Image.asset(
                                    _kObserve,
                                    width: 28,
                                    height: 28,
                                  ),
                                  title: 'Skin Observation',
                                  subtitle: _todayObservation,
                                  onTap: _pickObservation,
                                ),
                                const SizedBox(height: 18),
                                const Text(
                                  'Products Used (Optional)',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF8A7A84),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    _ProductChip(
                                      label: 'Moisturizer',
                                      selected:
                                          _products.contains('moisturizer'),
                                      onTap: () => setState(() {
                                        if (_products.contains('moisturizer')) {
                                          _products.remove('moisturizer');
                                        } else {
                                          _products.add('moisturizer');
                                        }
                                      }),
                                    ),
                                    _ProductChip(
                                      label: 'Rash Cream',
                                      selected: _products.contains('rash'),
                                      onTap: () => setState(() {
                                        if (_products.contains('rash')) {
                                          _products.remove('rash');
                                        } else {
                                          _products.add('rash');
                                        }
                                      }),
                                    ),
                                    _ProductChip(
                                      label: 'Other',
                                      selected: _products.contains('other'),
                                      onTap: () => setState(() {
                                        if (_products.contains('other')) {
                                          _products.remove('other');
                                        } else {
                                          _products.add('other');
                                        }
                                      }),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 22),
                                const Text(
                                  'Recent Logs',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF2C2430),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                if (_logs.isEmpty)
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(color: _kBorder),
                                    ),
                                    child: const Text(
                                      'No skin care logged yet.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  )
                                else
                                  for (final log in _logs.take(8)) ...[
                                    _RoutineCard(
                                      leading: Image.asset(
                                        _kBottle,
                                        width: 28,
                                        height: 28,
                                      ),
                                      title: log['title']?.toString() ??
                                          'Skin care',
                                      subtitle: _whenLabel(_at(log)),
                                      onTap: () => _openLog(log),
                                    ),
                                    const SizedBox(height: 10),
                                  ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                      child: SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: FilledButton(
                          onPressed: _saving ? null : _logSkinCare,
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFC24D7F),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                          ),
                          child: Text(
                            _saving ? 'Saving…' : 'Log skin care',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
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

class _EmptyCheck extends StatelessWidget {
  const _EmptyCheck();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFD7C4CC), width: 1.6),
      ),
    );
  }
}

class _RoutineCard extends StatelessWidget {
  const _RoutineCard({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Widget leading;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
            child: Row(
              children: [
                leading,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF2C2430),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF8A7A84),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFFB0A4AC),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProductChip extends StatelessWidget {
  const _ProductChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFF8E4EC) : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.magenta : _kBorder,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected)
                Image.asset(_kCheck, width: 18, height: 18)
              else
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: const Color(0xFFD7C4CC)),
                  ),
                ),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2C2430),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
