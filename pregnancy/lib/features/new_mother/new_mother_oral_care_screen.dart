import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'new_mother_care_log_forms.dart';

const _kBaby = 'assets/images/oral_icon_baby.png';
const _kTooth = 'assets/images/oral_icon_tooth.png';
const _kCheck = 'assets/images/oral_icon_check.png';
const _kBorder = Color(0xFFF0D5DE);
const _kBg = Color(0xFFFFF5F7);

/// Oral Care — age badge, today's gum-cleaning status, recent logs, Firebase.
class NewMotherOralCareScreen extends StatefulWidget {
  const NewMotherOralCareScreen({
    super.key,
    this.daysPostpartum = 14,
  });

  final int daysPostpartum;

  @override
  State<NewMotherOralCareScreen> createState() =>
      _NewMotherOralCareScreenState();
}

class _NewMotherOralCareScreenState extends State<NewMotherOralCareScreen> {
  static const _journeyId = 'new_mother';
  static const _toolType = 'baby_oral_care';

  bool _loading = true;
  bool _saving = false;
  List<Map<String, dynamic>> _logs = const [];

  String get _todayKey => UserRepository.dailyTaskDateKey();

  String get _ageLabel {
    final days = widget.daysPostpartum.clamp(0, 9999);
    if (days < 14) {
      return days == 1 ? '1 day old' : '$days days old';
    }
    if (days < 60) {
      final weeks = (days / 7).floor();
      return weeks == 1 ? '1 week old' : '$weeks weeks old';
    }
    final months = (days / 30).floor().clamp(2, 36);
    return months == 1 ? '1 month old' : '$months months old';
  }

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

  Map<String, dynamic>? get _todayLog {
    for (final log in _logs) {
      if (log['dateKey']?.toString() == _todayKey) return log;
    }
    return null;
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
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _logOralCare() async {
    if (_saving) return;
    final entry = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => LogOralCareScreen(
          daysPostpartum: widget.daysPostpartum,
        ),
      ),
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
          content: Text('Oral care saved'),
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
                log['title']?.toString() ?? 'Gum cleaned',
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
    final today = _todayLog;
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
                            'Oral Care',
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
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                        children: [
                          Center(
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(12, 7, 14, 7),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8E4EC),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Image.asset(_kBaby, width: 18, height: 18),
                                  const SizedBox(width: 6),
                                  Text(
                                    _ageLabel,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.magenta,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          const Text(
                            "Today's Status",
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF2C2430),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _OralCard(
                            title: today == null
                                ? 'Gum not cleaned yet'
                                : (today['title']?.toString() ?? 'Gum cleaned'),
                            subtitle: today == null
                                ? 'Log oral care when gums are cleaned'
                                : _whenLabel(_at(today)),
                            trailing: today == null
                                ? null
                                : Image.asset(_kCheck, width: 26, height: 26),
                            showChevron: false,
                            onTap: today == null ? _logOralCare : () => _openLog(today),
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
                                'No oral care logged yet.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            )
                          else
                            for (final log in _logs.take(12)) ...[
                              _OralCard(
                                title: log['title']?.toString() ?? 'Gum cleaned',
                                subtitle: _whenLabel(_at(log)),
                                showChevron: true,
                                onTap: () => _openLog(log),
                              ),
                              const SizedBox(height: 10),
                            ],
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
                          onPressed: _saving ? null : _logOralCare,
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFC24D7F),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                          ),
                          child: Text(
                            _saving ? 'Saving…' : 'Log oral care',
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

class _OralCard extends StatelessWidget {
  const _OralCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
    this.showChevron = true,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool showChevron;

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
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
            child: Row(
              children: [
                Image.asset(_kTooth, width: 28, height: 28),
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
                ?trailing,
                if (showChevron)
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
