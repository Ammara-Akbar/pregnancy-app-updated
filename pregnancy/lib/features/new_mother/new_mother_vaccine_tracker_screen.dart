import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/doctor_share.dart';

enum _VaccineStatus { upcoming, completed, missed }

/// Baby Vaccine Tracker — Firebase schedule + next dose highlight.
class NewMotherVaccineTrackerScreen extends StatefulWidget {
  const NewMotherVaccineTrackerScreen({
    super.key,
    this.babyName = 'Baby',
    this.daysPostpartum,
  });

  final String babyName;
  final int? daysPostpartum;

  @override
  State<NewMotherVaccineTrackerScreen> createState() =>
      _NewMotherVaccineTrackerScreenState();
}

class _NewMotherVaccineTrackerScreenState
    extends State<NewMotherVaccineTrackerScreen> {
  static const _journeyId = 'new_mother';

  static const _assetSyringe = 'assets/images/vaccine_icon_syringe.png';

  bool _loading = true;
  bool _saving = false;
  List<_VaccineItem> _schedule = [];
  DateTime? _deliveryDate;
  late String _babyName = widget.babyName;

  List<_VaccineItem> get _previewSchedule => _schedule.take(6).toList();

  _VaccineItem? get _nextVaccine {
    for (final e in _schedule) {
      if (e.status == _VaccineStatus.upcoming) return e;
    }
    return null;
  }

  int get _daysLeft {
    final next = _nextVaccine;
    if (next == null) return 0;
    final due = next.dueDate;
    if (due == null) return 0;
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final end = DateTime(due.year, due.month, due.day);
    return end.difference(start).inDays;
  }

  double get _ringProgress {
    final next = _nextVaccine;
    if (next == null) return 1;
    final left = _daysLeft;
    if (left <= 0) return 1;
    // Show progress through a ~2 week window before due.
    return (1 - (left / 14)).clamp(0.08, 1.0);
  }

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  DateTime? _readDate(dynamic raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is int) {
      return DateTime.fromMillisecondsSinceEpoch(raw);
    }
    if (raw is String && raw.trim().isNotEmpty) {
      return DateTime.tryParse(raw.trim());
    }
    return null;
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final repo = UserRepository.instance;
      final results = await Future.wait([
        repo.getBabyVaccineSchedule(journeyId: _journeyId),
        repo.hydrateLocalFromJourney(_journeyId),
      ]);
      final data = results[0] as Map<String, dynamic>;
      final journey = results[1];

      var name = widget.babyName.trim().isNotEmpty
          ? widget.babyName.trim()
          : 'Baby';
      DateTime? delivery;
      if (journey != null) {
        final personalize = journey['personalize'];
        if (personalize is Map) {
          final map = Map<String, dynamic>.from(personalize);
          final bn = map['babyName']?.toString().trim();
          if (bn != null && bn.isNotEmpty) name = bn;
          delivery = _readDate(map['deliveryDate']);
        }
        final jBaby = journey['babyName']?.toString().trim();
        if (jBaby != null && jBaby.isNotEmpty) name = jBaby;
        final dates = journey['dates'];
        if (dates is Map) {
          delivery ??= _readDate(dates['deliveryDate']);
        }
      }

      // Fallback: estimate birth from days postpartum.
      if (delivery == null && widget.daysPostpartum != null) {
        delivery = DateTime.now().subtract(
          Duration(days: widget.daysPostpartum!),
        );
      }
      delivery ??= DateTime.now().subtract(const Duration(days: 14));

      final items = ((data['items'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

      final birth = DateTime(delivery.year, delivery.month, delivery.day);

      final schedule = <_VaccineItem>[
        for (final raw in items)
          () {
            final dueDay = (raw['dueDay'] as num?)?.toInt() ?? 0;
            final due = birth.add(Duration(days: dueDay));
            var status = switch ((raw['status'] ?? 'upcoming').toString()) {
              'completed' => _VaccineStatus.completed,
              'missed' => _VaccineStatus.missed,
              _ => _VaccineStatus.upcoming,
            };
            return _VaccineItem(
              id: raw['id']?.toString() ?? '',
              name: raw['name']?.toString() ?? 'Vaccine',
              timing: raw['timing']?.toString() ?? '',
              dueDate: due,
              status: status,
              iconKey: raw['iconKey']?.toString() ?? 'syringe',
              note: raw['note']?.toString() ?? '',
            );
          }(),
      ];

      if (!mounted) return;
      setState(() {
        _babyName = name;
        _deliveryDate = birth;
        _schedule = schedule;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _updateStatus(_VaccineItem item) async {
    final result = await _showStatusSheet(context, item);
    if (result == null || !mounted) return;
    setState(() => _saving = true);
    try {
      await UserRepository.instance.updateBabyVaccineStatus(
        journeyId: _journeyId,
        vaccineId: item.id,
        status: switch (result) {
          _VaccineStatus.completed => 'completed',
          _VaccineStatus.missed => 'missed',
          _VaccineStatus.upcoming => 'upcoming',
        },
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result == _VaccineStatus.completed
                ? '${item.name} marked completed'
                : result == _VaccineStatus.missed
                ? '${item.name} marked missed'
                : '${item.name} set to upcoming',
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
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

  DoctorReport _doctorReport() {
    final rows = <List<String>>[];
    for (final e in _schedule) {
      rows.add([
        e.name,
        e.timing,
        e.dueDate == null ? '—' : DoctorShare.date(e.dueDate!),
        switch (e.status) {
          _VaccineStatus.completed => 'Completed',
          _VaccineStatus.missed => 'Missed',
          _VaccineStatus.upcoming => 'Upcoming',
        },
      ]);
    }
    final next = _nextVaccine;
    final done = _schedule
        .where((e) => e.status == _VaccineStatus.completed)
        .length;
    return DoctorReport(
      title: 'Baby vaccine schedule',
      clinicalFocus:
          'Parent-tracked immunization checklist (not a clinic record).',
      summary: [
        DoctorKv('Baby', _babyName),
        DoctorKv(
          'Birth date',
          _deliveryDate == null ? '—' : DoctorShare.date(_deliveryDate!),
        ),
        DoctorKv('Completed', '$done / ${_schedule.length}'),
        DoctorKv(
          'Next due',
          next == null
              ? 'None upcoming'
              : '${next.name} · ${next.dueDate == null ? '—' : DoctorShare.date(next.dueDate!)}',
        ),
      ],
      sections: [
        DoctorSection(
          title: 'Helpful notes',
          paragraphs: const [
            'Confirm doses and dates with the clinic card / digital immunization record.',
            'Please advise on catch-up doses for any marked missed.',
          ],
        ),
        DoctorSection(
          title: 'Schedule',
          tableHeaders: const ['Vaccine', 'Timing', 'Due', 'Status'],
          tableRows: rows,
        ),
      ],
    );
  }

  Future<void> _shareWithDoctor() {
    return DoctorShare.present(
      context,
      subject: 'Baby vaccine schedule for my care team',
      report: _doctorReport(),
    );
  }

  void _openFullSchedule() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.78,
              minChildSize: 0.45,
              maxChildSize: 0.92,
              builder: (context, controller) {
                return Container(
                  decoration: const BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.mistPink,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.fromLTRB(20, 16, 20, 4),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Full Vaccine Schedule',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Tap any vaccine to mark Completed or Missed',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: ListView.separated(
                          controller: controller,
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                          itemCount: _schedule.length,
                          separatorBuilder: (_, index) => Divider(
                            height: 1,
                            color: AppColors.mistPink.withValues(alpha: 0.55),
                          ),
                          itemBuilder: (context, index) {
                            final item = _schedule[index];
                            return _VaccineRow(
                              item: item,
                              onTap: () async {
                                await _updateStatus(item);
                                setSheetState(() {});
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final next = _nextVaccine;
    final daysLeft = _daysLeft;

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
                            'Vaccine Tracker',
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
                        else
                          DoctorShare.appBarIcon(
                            onPressed: _shareWithDoctor,
                            color: AppColors.textDark,
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.magenta,
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(14, 16, 12, 16),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  AppColors.blush,
                                  AppColors.white,
                                  AppColors.softPink,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: AppColors.mistPink.withValues(
                                  alpha: 0.8,
                                ),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.magenta.withValues(
                                    alpha: 0.08,
                                  ),
                                  blurRadius: 14,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 78,
                                  height: 78,
                                  child: CustomPaint(
                                    painter: _DaysRingPainter(
                                      progress: _ringProgress,
                                    ),
                                    child: Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            next == null
                                                ? '✓'
                                                : daysLeft <= 0
                                                ? 'Due'
                                                : '$daysLeft',
                                            style: const TextStyle(
                                              fontSize: 22,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.magenta,
                                              height: 1,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            next == null
                                                ? 'All set'
                                                : daysLeft <= 0
                                                ? 'Now'
                                                : 'Days Left',
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.magenta,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        next == null
                                            ? 'Great job'
                                            : 'Next Vaccine',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        next?.name ?? 'No upcoming vaccines',
                                        style: const TextStyle(
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        next == null
                                            ? 'Schedule is up to date'
                                            : 'Due on ${DoctorShare.date(next.dueDate!)}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.magenta,
                                        ),
                                      ),
                                      if (_babyName.trim().isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          'For ${_babyName.trim()}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                Opacity(
                                  opacity: 0.95,
                                  child: Image.asset(
                                    _assetSyringe,
                                    width: 52,
                                    height: 52,
                                    errorBuilder: (_, __, ___) =>
                                        Transform.rotate(
                                          angle: -0.45,
                                          child: const Icon(
                                            Icons.vaccines_rounded,
                                            size: 46,
                                            color: AppColors.magenta,
                                          ),
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Vaccine Schedule',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Tap a vaccine to mark Completed or Missed',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(12, 4, 8, 4),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.03),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                for (
                                  var i = 0;
                                  i < _previewSchedule.length;
                                  i++
                                ) ...[
                                  if (i > 0)
                                    Divider(
                                      height: 1,
                                      color: AppColors.mistPink.withValues(
                                        alpha: 0.55,
                                      ),
                                    ),
                                  _VaccineRow(
                                    item: _previewSchedule[i],
                                    onTap: () =>
                                        _updateStatus(_previewSchedule[i]),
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
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _openFullSchedule,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.magenta,
                          foregroundColor: AppColors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        child: const Text(
                          'View Full Schedule',
                          style: TextStyle(
                            fontSize: 15.5,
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

class _VaccineItem {
  _VaccineItem({
    required this.id,
    required this.name,
    required this.timing,
    required this.dueDate,
    required this.status,
    required this.iconKey,
    this.note = '',
  });

  final String id;
  final String name;
  final String timing;
  final DateTime? dueDate;
  _VaccineStatus status;
  final String iconKey;
  final String note;

  String get dateLabel => dueDate == null ? timing : DoctorShare.date(dueDate!);
}

Future<_VaccineStatus?> _showStatusSheet(
  BuildContext context,
  _VaccineItem item,
) {
  return showModalBottomSheet<_VaccineStatus>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => _VaccineStatusSheet(item: item),
  );
}

class _VaccineStatusSheet extends StatelessWidget {
  const _VaccineStatusSheet({required this.item});

  final _VaccineItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
          Text(
            item.name,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${item.timing}  ·  Due ${item.dateLabel}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'How should we mark this vaccine?',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 14),
          _StatusOption(
            asset: 'assets/images/vaccine_icon_done.png',
            color: AppColors.iconHealth,
            title: 'Completed',
            subtitle: 'Baby received this vaccine',
            selected: item.status == _VaccineStatus.completed,
            onTap: () => Navigator.pop(context, _VaccineStatus.completed),
          ),
          const SizedBox(height: 8),
          _StatusOption(
            asset: 'assets/images/vaccine_icon_upcoming.png',
            color: AppColors.magenta,
            title: 'Upcoming',
            subtitle: 'Still planned / not given yet',
            selected: item.status == _VaccineStatus.upcoming,
            onTap: () => Navigator.pop(context, _VaccineStatus.upcoming),
          ),
          const SizedBox(height: 8),
          _StatusOption(
            asset: 'assets/images/vaccine_icon_missed.png',
            color: AppColors.iconMedicine,
            title: 'Missed',
            subtitle: 'Due date passed without vaccine',
            selected: item.status == _VaccineStatus.missed,
            onTap: () => Navigator.pop(context, _VaccineStatus.missed),
          ),
        ],
      ),
    );
  }
}

class _StatusOption extends StatelessWidget {
  const _StatusOption({
    required this.asset,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String asset;
  final Color color;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? color.withValues(alpha: 0.12) : AppColors.softPink,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? color : Colors.transparent,
              width: 1.6,
            ),
          ),
          child: Row(
            children: [
              Image.asset(
                asset,
                width: 32,
                height: 32,
                errorBuilder: (_, __, ___) =>
                    Icon(Icons.circle, color: color, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected) Icon(Icons.check_rounded, color: color, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}

class _VaccineRow extends StatelessWidget {
  const _VaccineRow({required this.item, required this.onTap});

  final _VaccineItem item;
  final VoidCallback onTap;

  String get _statusAsset => switch (item.status) {
    _VaccineStatus.completed => 'assets/images/vaccine_icon_done.png',
    _VaccineStatus.missed => 'assets/images/vaccine_icon_missed.png',
    _VaccineStatus.upcoming => 'assets/images/vaccine_icon_upcoming.png',
  };

  @override
  Widget build(BuildContext context) {
    late final Color color;
    late final String label;

    switch (item.status) {
      case _VaccineStatus.completed:
        color = AppColors.iconHealth;
        label = 'Completed';
      case _VaccineStatus.upcoming:
        color = AppColors.magenta;
        label = 'Upcoming';
      case _VaccineStatus.missed:
        color = AppColors.iconMedicine;
        label = 'Missed';
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Image.asset(
                'assets/images/vaccine_icon_syringe.png',
                errorBuilder: (_, __, ___) =>
                    Icon(Icons.vaccines_rounded, color: color, size: 20),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${item.timing}  ·  ${item.dateLabel}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Image.asset(
                  _statusAsset,
                  width: 20,
                  height: 20,
                  errorBuilder: (_, __, ___) =>
                      Icon(Icons.circle, size: 18, color: color),
                ),
              ],
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

class _DaysRingPainter extends CustomPainter {
  const _DaysRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 6.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = AppColors.ringPink
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      Paint()
        ..color = AppColors.magenta
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _DaysRingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
