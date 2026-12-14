import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/doctor_share.dart';

/// Baby Temperature — simple home log for tired moms (Firebase-backed).
class NewMotherBabyTemperatureScreen extends StatefulWidget {
  const NewMotherBabyTemperatureScreen({super.key, this.babyName = 'Baby'});

  final String babyName;

  @override
  State<NewMotherBabyTemperatureScreen> createState() =>
      _NewMotherBabyTemperatureScreenState();
}

enum _TempBand { low, normal, elevated, fever }

class _NewMotherBabyTemperatureScreenState
    extends State<NewMotherBabyTemperatureScreen> {
  static const _journeyId = 'new_mother';
  static const _babyDailyTool = 'baby_daily';

  /// One-tap common readings (°C).
  static const _quickTemps = [36.5, 36.8, 37.0, 37.5, 38.0];

  bool _loading = true;
  bool _saving = false;
  List<_TempEntry> _logs = [];
  late String _babyName = widget.babyName;

  _TempEntry? get _latest => _logs.isEmpty ? null : _logs.first;

  _TempBand _bandFor(double tempC) {
    if (tempC < 36.0) return _TempBand.low;
    if (tempC <= 37.5) return _TempBand.normal;
    if (tempC < 38.0) return _TempBand.elevated;
    return _TempBand.fever;
  }

  Color _colorFor(double? tempC) {
    if (tempC == null) return AppColors.magenta;
    switch (_bandFor(tempC)) {
      case _TempBand.normal:
        return AppColors.iconHealth;
      case _TempBand.low:
      case _TempBand.elevated:
        return AppColors.iconMedicine;
      case _TempBand.fever:
        return const Color(0xFFD45A5A);
    }
  }

  String _labelFor(double? tempC) {
    if (tempC == null) return 'No reading yet';
    switch (_bandFor(tempC)) {
      case _TempBand.low:
        return 'A bit low';
      case _TempBand.normal:
        return 'Looks normal';
      case _TempBand.elevated:
        return 'A bit high';
      case _TempBand.fever:
        return 'Fever range';
    }
  }

  String get _whatToDo {
    final name = _babyName.trim().isEmpty ? 'baby' : _babyName.trim();
    final latest = _latest;
    if (latest == null) {
      return 'Tap a number below to log a reading in one step — or Add for a custom time.';
    }
    switch (_bandFor(latest.tempC)) {
      case _TempBand.low:
        return 'Recheck in a warm room. Call your doctor if $name seems unwell.';
      case _TempBand.normal:
        return 'Keep watching how $name feeds and acts. Log again if they feel warm.';
      case _TempBand.elevated:
        return 'Recheck in 30–60 min. Offer feeds. Call if under 3 months or you’re worried.';
      case _TempBand.fever:
        return 'Call your doctor — especially if $name is under 3 months, hard to wake, or very irritable.';
    }
  }

  String _fmtWhen(DateTime d) {
    final tod = TimeOfDay.fromDateTime(d);
    final h = tod.hourOfPeriod == 0 ? 12 : tod.hourOfPeriod;
    final m = tod.minute.toString().padLeft(2, '0');
    final p = tod.period == DayPeriod.am ? 'AM' : 'PM';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    if (day == today) return 'Today · $h:$m $p';
    if (day == today.subtract(const Duration(days: 1))) {
      return 'Yesterday · $h:$m $p';
    }
    return '${d.day}/${d.month} · $h:$m $p';
  }

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final repo = UserRepository.instance;
      final results = await Future.wait([
        repo.getBabyTempLogs(journeyId: _journeyId),
        repo.hydrateLocalFromJourney(_journeyId),
      ]);
      final data = results[0] as Map<String, dynamic>;
      final journey = results[1];

      var name = widget.babyName.trim().isNotEmpty
          ? widget.babyName.trim()
          : 'Baby';
      if (journey != null) {
        final personalize = journey['personalize'];
        if (personalize is Map) {
          final bn = Map<String, dynamic>.from(
            personalize,
          )['babyName']?.toString().trim();
          if (bn != null && bn.isNotEmpty) name = bn;
        }
        final jBaby = journey['babyName']?.toString().trim();
        if (jBaby != null && jBaby.isNotEmpty) name = jBaby;
      }

      final logs = <_TempEntry>[
        for (final e in ((data['entries'] as List?) ?? const []))
          if (e is Map) _TempEntry.fromMap(Map<String, dynamic>.from(e)),
      ]..sort((a, b) => b.when.compareTo(a.when));

      if (!mounted) return;
      setState(() {
        _babyName = name;
        _logs = logs;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _syncBabyDaily() async {
    try {
      final todayKey = UserRepository.dailyTaskDateKey();
      final items = await UserRepository.instance.getProfileToolItems(
        journeyId: _journeyId,
        toolType: _babyDailyTool,
      );
      Map<String, dynamic>? existing;
      for (final item in items) {
        if (item['id']?.toString() == todayKey) {
          existing = Map<String, dynamic>.from(item);
          break;
        }
      }
      final today =
          existing ??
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

      double? todayTemp;
      for (final e in _logs) {
        if (UserRepository.dailyTaskDateKey(e.when) == todayKey) {
          todayTemp = e.tempC;
          break;
        }
      }
      if (todayTemp != null) {
        today['tempC'] = double.parse(todayTemp.toStringAsFixed(1));
      } else {
        today.remove('tempC');
      }
      today['updatedAtMs'] = DateTime.now().millisecondsSinceEpoch;

      await UserRepository.instance.saveProfileToolItems(
        journeyId: _journeyId,
        toolType: _babyDailyTool,
        items: [
          today,
          ...items.where((e) => e['id']?.toString() != todayKey),
        ].take(14).toList(),
      );
    } catch (_) {}
  }

  Future<void> _saveReading({
    required double tempC,
    DateTime? when,
    String? method,
    String? note,
  }) async {
    setState(() => _saving = true);
    final at = when ?? DateTime.now();
    try {
      await UserRepository.instance.addBabyTempLog(
        journeyId: _journeyId,
        entry: {
          'tempC': tempC,
          'createdAtMs': at.millisecondsSinceEpoch,
          'dateKey': UserRepository.dailyTaskDateKey(at),
          if (note != null && note.isNotEmpty) 'note': note,
          if (method != null && method.isNotEmpty) 'method': method,
        },
      );
      await _load(silent: true);
      await _syncBabyDaily();
      if (!mounted) return;
      final fever = _bandFor(tempC) == _TempBand.fever;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            fever
                ? 'Saved ${tempC.toStringAsFixed(1)} °C — call if worried'
                : 'Saved ${tempC.toStringAsFixed(1)} °C',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _quickLog(double tempC) async {
    if (_saving) return;
    await _saveReading(tempC: tempC);
  }

  Future<void> _addCustom() async {
    final result = await _showAddSheet(
      context,
      initialTemp: _latest?.tempC ?? 36.8,
    );
    if (result == null || !mounted) return;
    await _saveReading(
      tempC: result.tempC,
      when: result.when,
      method: result.method,
      note: result.note,
    );
  }

  Future<void> _deleteEntry(_TempEntry entry) async {
    final previous = List<_TempEntry>.from(_logs);
    setState(() {
      _logs = [
        for (final e in _logs)
          if (e.id != entry.id) e,
      ];
      _saving = true;
    });
    try {
      await UserRepository.instance.deleteBabyTempLog(
        journeyId: _journeyId,
        entryId: entry.id,
      );
      await _syncBabyDaily();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Removed'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _logs = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  DoctorReport _doctorReport() {
    final rows = <List<String>>[
      for (final e in _logs.take(40))
        [
          '${DoctorShare.date(e.when)} ${DoctorShare.clock(e.when)}',
          '${e.tempC.toStringAsFixed(1)} °C',
          e.method?.isNotEmpty == true ? e.method! : '—',
          e.note?.isNotEmpty == true ? e.note! : '—',
        ],
    ];
    final latest = _latest;
    return DoctorReport(
      title: 'Baby temperature log',
      clinicalFocus: 'Parent-reported home temperature readings.',
      summary: [
        DoctorKv('Baby', _babyName),
        DoctorKv(
          'Latest',
          latest == null
              ? '—'
              : '${latest.tempC.toStringAsFixed(1)} °C (${_labelFor(latest.tempC)})',
        ),
        DoctorKv('Readings', '${_logs.length}'),
      ],
      sections: [
        const DoctorSection(
          title: 'Note',
          paragraphs: [
            'Home readings vary by site. Not a diagnosis — contact care team if worried.',
          ],
        ),
        if (rows.isNotEmpty)
          DoctorSection(
            title: 'History',
            tableHeaders: const ['When', 'Temp', 'Method', 'Note'],
            tableRows: rows,
          ),
      ],
    );
  }

  void _showGuide() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.mistPink,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Quick guide',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 12),
              const _GuideLine(
                color: AppColors.iconHealth,
                title: 'Normal',
                detail: 'about 36.0–37.5 °C',
              ),
              const SizedBox(height: 8),
              const _GuideLine(
                color: AppColors.iconMedicine,
                title: 'A bit high',
                detail: '37.6–37.9 °C — recheck soon',
              ),
              const SizedBox(height: 8),
              const _GuideLine(
                color: Color(0xFFD45A5A),
                title: 'Fever range',
                detail: '38.0 °C+ — call your doctor if worried',
              ),
              const SizedBox(height: 14),
              Text(
                'How ${_babyName.trim().isEmpty ? 'baby' : _babyName} acts matters as much as the number. This is a home log, not a diagnosis.',
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: AppColors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: const Text(
                    'Got it',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final latest = _latest;
    final statusColor = _colorFor(latest?.tempC);
    final recent = _logs.take(4).toList();

    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.arrow_back_rounded),
                          color: AppColors.textDark,
                        ),
                        const Expanded(
                          child: Text(
                            'Temperature',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 17.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        if (_saving)
                          const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.magenta,
                              ),
                            ),
                          )
                        else ...[
                          if (_logs.isNotEmpty)
                            DoctorShare.appBarIcon(
                              onPressed: () => DoctorShare.present(
                                context,
                                subject: 'Baby temperature log',
                                report: _doctorReport(),
                              ),
                            ),
                          IconButton(
                            onPressed: _showGuide,
                            icon: const Icon(Icons.info_outline_rounded),
                            color: AppColors.textDark,
                          ),
                        ],
                      ],
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.magenta,
                      onRefresh: () => _load(silent: true),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                        children: [
                          // Latest status
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: statusColor.withValues(alpha: 0.28),
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  _labelFor(latest?.tempC),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: statusColor,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  latest == null
                                      ? '— °C'
                                      : '${latest.tempC.toStringAsFixed(1)} °C',
                                  style: TextStyle(
                                    fontSize: 44,
                                    fontWeight: FontWeight.w800,
                                    color: statusColor,
                                    height: 1,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  latest == null
                                      ? 'Log the first reading for ${_babyName.trim().isEmpty ? 'baby' : _babyName}'
                                      : _fmtWhen(latest.when),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          // What to do
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.mistPink),
                            ),
                            child: Text(
                              _whatToDo,
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.4,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          const Text(
                            'Quick log (now)',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Tap the temperature you just measured',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final t in _quickTemps)
                                _QuickTempChip(
                                  tempC: t,
                                  color: _colorFor(t),
                                  enabled: !_saving,
                                  onTap: () => _quickLog(t),
                                ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Recent',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ),
                              if (_logs.isNotEmpty)
                                Text(
                                  'Swipe to delete',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textMuted.withValues(
                                      alpha: 0.9,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppColors.mistPink),
                            ),
                            child: recent.isEmpty
                                ? const Padding(
                                    padding: EdgeInsets.symmetric(
                                      vertical: 28,
                                      horizontal: 16,
                                    ),
                                    child: Text(
                                      'No readings yet.\nTap a quick log above.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        height: 1.4,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  )
                                : Column(
                                    children: [
                                      for (
                                        var i = 0;
                                        i < recent.length;
                                        i++
                                      ) ...[
                                        if (i > 0)
                                          Divider(
                                            height: 1,
                                            color: AppColors.mistPink
                                                .withValues(alpha: 0.6),
                                          ),
                                        Builder(
                                          builder: (context) {
                                            final entry = recent[i];
                                            return Dismissible(
                                              key: ValueKey(entry.id),
                                              direction:
                                                  DismissDirection.endToStart,
                                              background: Container(
                                                alignment:
                                                    Alignment.centerRight,
                                                padding: const EdgeInsets.only(
                                                  right: 16,
                                                ),
                                                color: const Color(
                                                  0xFFD45A5A,
                                                ).withValues(alpha: 0.12),
                                                child: const Icon(
                                                  Icons.delete_outline_rounded,
                                                  color: Color(0xFFD45A5A),
                                                ),
                                              ),
                                              onDismissed: (_) =>
                                                  _deleteEntry(entry),
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.fromLTRB(
                                                      16,
                                                      14,
                                                      16,
                                                      14,
                                                    ),
                                                child: Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        _fmtWhen(entry.when),
                                                        style: const TextStyle(
                                                          fontSize: 14,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: AppColors
                                                              .textDark,
                                                        ),
                                                      ),
                                                    ),
                                                    Text(
                                                      '${entry.tempC.toStringAsFixed(1)} °C',
                                                      style: TextStyle(
                                                        fontSize: 15,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: _colorFor(
                                                          entry.tempC,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ],
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton(
                        onPressed: _saving ? null : _addCustom,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.magenta,
                          side: const BorderSide(
                            color: AppColors.magenta,
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        child: const Text(
                          'Add custom reading',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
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

class _QuickTempChip extends StatelessWidget {
  const _QuickTempChip({
    required this.tempC,
    required this.color,
    required this.enabled,
    required this.onTap,
  });

  final double tempC;
  final Color color;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 64,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.45)),
          ),
          child: Column(
            children: [
              Text(
                tempC.toStringAsFixed(1),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              Text(
                '°C',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: color.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideLine extends StatelessWidget {
  const _GuideLine({
    required this.color,
    required this.title,
    required this.detail,
  });

  final Color color;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(
                fontSize: 14,
                height: 1.35,
                color: AppColors.textDark,
              ),
              children: [
                TextSpan(
                  text: '$title · ',
                  style: TextStyle(fontWeight: FontWeight.w800, color: color),
                ),
                TextSpan(
                  text: detail,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TempEntry {
  const _TempEntry({
    required this.id,
    required this.tempC,
    required this.when,
    this.note,
    this.method,
  });

  final String id;
  final double tempC;
  final DateTime when;
  final String? note;
  final String? method;

  factory _TempEntry.fromMap(Map<String, dynamic> raw) {
    final ms =
        (raw['createdAtMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final note = (raw['note'] ?? '').toString().trim();
    final method = (raw['method'] ?? '').toString().trim();
    return _TempEntry(
      id: raw['id']?.toString() ?? 'temp_$ms',
      tempC: (raw['tempC'] as num?)?.toDouble() ?? 36.6,
      when: DateTime.fromMillisecondsSinceEpoch(ms),
      note: note.isEmpty ? null : note,
      method: method.isEmpty ? null : method,
    );
  }
}

Future<_TempDraft?> _showAddSheet(
  BuildContext context, {
  double initialTemp = 36.8,
}) {
  return showModalBottomSheet<_TempDraft>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AddTempSheet(initialTemp: initialTemp),
  );
}

class _TempDraft {
  const _TempDraft({
    required this.tempC,
    required this.when,
    this.method,
    this.note,
  });

  final double tempC;
  final DateTime when;
  final String? method;
  final String? note;
}

class _AddTempSheet extends StatefulWidget {
  const _AddTempSheet({this.initialTemp = 36.8});

  final double initialTemp;

  @override
  State<_AddTempSheet> createState() => _AddTempSheetState();
}

class _AddTempSheetState extends State<_AddTempSheet> {
  static const _methods = ['Forehead', 'Underarm', 'Rectal', 'Ear'];

  late final TextEditingController _tempController;
  final _noteController = TextEditingController();
  late DateTime _when;
  String? _method;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tempController = TextEditingController(
      text: widget.initialTemp.toStringAsFixed(1),
    );
    _when = DateTime.now();
  }

  @override
  void dispose() {
    _tempController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickWhen() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _when,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.magenta,
              onPrimary: AppColors.white,
              surface: AppColors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_when),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.magenta,
              onPrimary: AppColors.white,
              surface: AppColors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (time == null) return;
    setState(() {
      _when = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  void _save() {
    final value = double.tryParse(
      _tempController.text.trim().replaceAll(',', '.'),
    );
    if (value == null) {
      setState(() => _error = 'Enter a number');
      return;
    }
    if (value < 34.0 || value > 42.0) {
      setState(() => _error = 'Use 34–42 °C');
      return;
    }
    final note = _noteController.text.trim();
    Navigator.pop(
      context,
      _TempDraft(
        tempC: double.parse(value.toStringAsFixed(1)),
        when: _when,
        method: _method,
        note: note.isEmpty ? null : note,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final preview = double.tryParse(
      _tempController.text.trim().replaceAll(',', '.'),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(28),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.mistPink,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Custom reading',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                    color: AppColors.skipGrey,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _tempController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                autofocus: true,
                onChanged: (_) => setState(() => _error = null),
                decoration: InputDecoration(
                  labelText: 'Temperature °C',
                  suffixText: '°C',
                  errorText: _error,
                  filled: true,
                  fillColor: AppColors.softPink,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: AppColors.magenta,
                      width: 1.4,
                    ),
                  ),
                ),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: preview == null
                      ? AppColors.textDark
                      : (preview >= 36.0 && preview <= 37.5
                            ? AppColors.iconHealth
                            : AppColors.iconMedicine),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Where measured?',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in _methods)
                    ChoiceChip(
                      label: Text(m),
                      selected: _method == m,
                      onSelected: (v) => setState(() => _method = v ? m : null),
                      selectedColor: AppColors.magenta.withValues(alpha: 0.16),
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _method == m
                            ? AppColors.magenta
                            : AppColors.textDark,
                      ),
                      side: BorderSide(
                        color: _method == m
                            ? AppColors.magenta
                            : AppColors.mistPink,
                      ),
                      backgroundColor: AppColors.softPink,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.schedule_rounded,
                  color: AppColors.magenta,
                ),
                title: Text(
                  DoctorShare.clock(_when),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                subtitle: Text(
                  DoctorShare.date(_when),
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
                trailing: const Text(
                  'Change',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.magenta,
                  ),
                ),
                onTap: _pickWhen,
              ),
              TextField(
                controller: _noteController,
                maxLines: 1,
                decoration: InputDecoration(
                  hintText: 'Note (optional)',
                  filled: true,
                  fillColor: AppColors.softPink,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: AppColors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: const Text(
                    'Save',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
