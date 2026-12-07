import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'bride_supplement_detail_screen.dart';

/// Vitamins & supplements recommended for bride-to-be wellness.
class BrideVitaminsScreen extends StatefulWidget {
  const BrideVitaminsScreen({
    super.key,
    this.journeyId = 'bride',
  });

  final String journeyId;

  @override
  State<BrideVitaminsScreen> createState() => _BrideVitaminsScreenState();
}

class _BrideVitaminsScreenState extends State<BrideVitaminsScreen> {
  static const _bg = Color(0xFFFFF5F7);

  bool _loading = true;
  final Set<String> _added = {};
  final Set<String> _takenToday = {};
  List<BrideVitaminReminder> _reminders = [];

  int get _activeReminders => _reminders.where((r) => r.enabled).length;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final plan = await UserRepository.instance.getVitaminPlan(
        journeyId: widget.journeyId,
      );
      final taken = await UserRepository.instance.getVitaminsTaken(
        journeyId: widget.journeyId,
      );
      final reminderMaps = await UserRepository.instance.getVitaminReminders(
        journeyId: widget.journeyId,
      );
      if (!mounted) return;
      setState(() {
        _added
          ..clear()
          ..addAll(plan.entries.where((e) => e.value).map((e) => e.key));
        _takenToday
          ..clear()
          ..addAll(taken.entries.where((e) => e.value).map((e) => e.key));
        _reminders = reminderMaps
            .map(BrideVitaminReminder.fromMap)
            .where((r) => r.id.isNotEmpty && r.supplementId.isNotEmpty)
            .toList();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _persistReminders() async {
    await UserRepository.instance.saveVitaminReminders(
      journeyId: widget.journeyId,
      reminders: _reminders.map((r) => r.toMap()).toList(),
    );
  }

  String _formatTime(TimeOfDay time) {
    final h = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final m = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $period';
  }

  InputDecoration _fieldDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: AppColors.softPink,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.mistPink),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.mistPink),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.magenta),
      ),
    );
  }

  Future<void> _showRemindersSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModal) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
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
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Vitamin reminders',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            await _addReminder(setModal);
                          },
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Add'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.magenta,
                          ),
                        ),
                      ],
                    ),
                    const Text(
                      'Reminders are saved with your account.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_reminders.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 18),
                        child: Text(
                          'No reminders yet. Add one for a supplement in your plan.',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            height: 1.4,
                          ),
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: _reminders.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final reminder = _reminders[index];
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.softPink,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.mistPink),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.notifications_active_outlined,
                                    color: AppColors.magenta,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          reminder.title,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textDark,
                                          ),
                                        ),
                                        Text(
                                          'Every day · ${reminder.timeLabel}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Switch.adaptive(
                                    value: reminder.enabled,
                                    activeThumbColor: AppColors.magenta,
                                    onChanged: (v) async {
                                      setState(() {
                                        _reminders[index] =
                                            reminder.copyWith(enabled: v);
                                      });
                                      setModal(() {});
                                      try {
                                        await _persistReminders();
                                      } catch (error) {
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              UserRepository.instance
                                                  .messageFor(error),
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                  ),
                                  IconButton(
                                    onPressed: () async {
                                      setState(() {
                                        _reminders.removeAt(index);
                                      });
                                      setModal(() {});
                                      try {
                                        await _persistReminders();
                                      } catch (error) {
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              UserRepository.instance
                                                  .messageFor(error),
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _addReminder(StateSetter setModal) async {
    var selected = brideSupplements.first;
    if (_added.isNotEmpty) {
      selected = brideSupplements.firstWhere(
        (s) => _added.contains(s.id),
        orElse: () => brideSupplements.first,
      );
    }
    var time = const TimeOfDay(hour: 9, minute: 0);

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialog) {
            return AlertDialog(
              title: const Text('Add vitamin reminder'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<BrideSupplement>(
                    initialValue: selected,
                    decoration: _fieldDecoration('Supplement'),
                    items: [
                      for (final s in brideSupplements)
                        DropdownMenuItem(
                          value: s,
                          child: Text(
                            s.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialog(() => selected = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.schedule_rounded,
                      color: AppColors.magenta,
                    ),
                    title: const Text(
                      'Reminder time',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    trailing: Text(
                      _formatTime(time),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.magenta,
                      ),
                    ),
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: time,
                      );
                      if (picked != null) setDialog(() => time = picked);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (ok != true || !mounted) return;

    final reminder = BrideVitaminReminder(
      id: 'vr_${DateTime.now().millisecondsSinceEpoch}',
      supplementId: selected.id,
      title: selected.name,
      hour: time.hour,
      minute: time.minute,
    );

    final needsPlan = !_added.contains(selected.id);
    setState(() {
      _reminders = [..._reminders, reminder];
      if (needsPlan) _added.add(selected.id);
    });
    setModal(() {});

    try {
      if (needsPlan) {
        await UserRepository.instance.setVitaminInPlan(
          journeyId: widget.journeyId,
          supplementId: selected.id,
          selected: true,
        );
      }
      await _persistReminders();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Reminder set for ${reminder.timeLabel}'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _reminders.removeWhere((r) => r.id == reminder.id);
        if (needsPlan) _added.remove(selected.id);
      });
      setModal(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    }
  }

  Future<void> _toggleInPlan(BrideSupplement item) async {
    final next = !_added.contains(item.id);
    setState(() {
      if (next) {
        _added.add(item.id);
      } else {
        _added.remove(item.id);
      }
    });

    try {
      await UserRepository.instance.setVitaminInPlan(
        journeyId: widget.journeyId,
        supplementId: item.id,
        selected: next,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            next
                ? '${item.name} added to your plan'
                : '${item.name} removed from your plan',
          ),
          duration: const Duration(seconds: 1),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        if (next) {
          _added.remove(item.id);
        } else {
          _added.add(item.id);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    }
  }

  Future<void> _openDetail(BrideSupplement item) async {
    final result = await Navigator.of(context).push<SupplementDetailResult>(
      MaterialPageRoute(
        builder: (_) => BrideSupplementDetailScreen(
          item: item,
          journeyId: widget.journeyId,
          inPlan: _added.contains(item.id),
          takenToday: _takenToday.contains(item.id),
        ),
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      if (result.inPlan) {
        _added.add(item.id);
      } else {
        _added.remove(item.id);
      }
      if (result.takenToday) {
        _takenToday.add(item.id);
      } else {
        _takenToday.remove(item.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final planned = brideSupplements
        .where((s) => _added.contains(s.id))
        .toList();
    final takenCount =
        planned.where((s) => _takenToday.contains(s.id)).length;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        centerTitle: true,
        foregroundColor: AppColors.textDark,
        title: const Column(
          children: [
            Text(
              'Vitamins & Supplements',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
            SizedBox(height: 2),
            Text(
              'Nourish your body, support your health',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Reminders',
            onPressed: _loading ? null : _showRemindersSheet,
            icon: Badge(
              isLabelVisible: _activeReminders > 0,
              label: Text('$_activeReminders'),
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.magenta),
            )
          : RefreshIndicator(
              color: AppColors.magenta,
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  if (planned.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.softPink,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.mistPink),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.medication_outlined,
                            color: AppColors.magenta,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Today: $takenCount of ${planned.length} taken',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_activeReminders > 0) ...[
                    Material(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        onTap: _showRemindersSheet,
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.mistPink),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.notifications_active_outlined,
                                color: AppColors.magenta,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '$_activeReminders active reminder${_activeReminders == 1 ? '' : 's'}',
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textDark,
                                  ),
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
                    ),
                    const SizedBox(height: 16),
                  ] else if (planned.isNotEmpty)
                    const SizedBox(height: 4),
                  const Text(
                    'Recommended for You',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Tap + to save to your plan. Open a card to mark taken today.',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final item in brideSupplements) ...[
                    _SupplementCard(
                      item: item,
                      added: _added.contains(item.id),
                      takenToday: _takenToday.contains(item.id),
                      onAdd: () => _toggleInPlan(item),
                      onOpen: () => _openDetail(item),
                    ),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: AppColors.softPink,
                      border: Border.all(color: AppColors.mistPink),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tip of the Day',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: AppColors.textDark,
                                ),
                              ),
                              SizedBox(height: 6),
                              Text(
                                'Ask your doctor before starting any new supplement.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.35,
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Image.asset(
                          'assets/images/bride_vit_tip.png',
                          width: 86,
                          height: 72,
                          fit: BoxFit.contain,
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

class SupplementDetailResult {
  const SupplementDetailResult({
    required this.inPlan,
    required this.takenToday,
  });

  final bool inPlan;
  final bool takenToday;
}

class _SupplementCard extends StatelessWidget {
  const _SupplementCard({
    required this.item,
    required this.added,
    required this.takenToday,
    required this.onAdd,
    required this.onOpen,
  });

  final BrideSupplement item;
  final bool added;
  final bool takenToday;
  final VoidCallback onAdd;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.mistPink),
          ),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.softPink,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Image.asset(item.image, fit: BoxFit.contain),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        if (takenToday)
                          const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Icon(
                              Icons.check_circle_rounded,
                              size: 16,
                              color: AppColors.iconHealth,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.shortDescription,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _DotBadge(
                          color: AppColors.magenta,
                          label: item.dose,
                        ),
                        const SizedBox(width: 10),
                        _DotBadge(
                          color: AppColors.iconMedicine,
                          label: item.frequency,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: added ? AppColors.iconHealth : AppColors.magenta,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onAdd,
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: Icon(
                      added ? Icons.check_rounded : Icons.add_rounded,
                      color: AppColors.white,
                      size: 22,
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

class _DotBadge extends StatelessWidget {
  const _DotBadge({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

/// Vitamin reminder saved from Vitamins & Supplements.
class BrideVitaminReminder {
  const BrideVitaminReminder({
    required this.id,
    required this.supplementId,
    required this.title,
    required this.hour,
    required this.minute,
    this.enabled = true,
  });

  final String id;
  final String supplementId;
  final String title;
  final int hour;
  final int minute;
  final bool enabled;

  String get timeLabel {
    final h = hour % 12 == 0 ? 12 : hour % 12;
    final m = minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }

  BrideVitaminReminder copyWith({bool? enabled, int? hour, int? minute}) {
    return BrideVitaminReminder(
      id: id,
      supplementId: supplementId,
      title: title,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      enabled: enabled ?? this.enabled,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'supplementId': supplementId,
        'title': title,
        'hour': hour,
        'minute': minute,
        'enabled': enabled,
      };

  factory BrideVitaminReminder.fromMap(Map<String, dynamic> map) {
    return BrideVitaminReminder(
      id: (map['id'] ?? '').toString(),
      supplementId: (map['supplementId'] ?? '').toString(),
      title: (map['title'] ?? 'Vitamin reminder').toString(),
      hour: (map['hour'] as num?)?.toInt() ?? 9,
      minute: (map['minute'] as num?)?.toInt() ?? 0,
      enabled: map['enabled'] != false,
    );
  }
}

/// Shared model for list + detail screens.
class BrideSupplement {
  const BrideSupplement({
    required this.id,
    required this.name,
    required this.shortDescription,
    required this.detailDescription,
    required this.dose,
    required this.frequency,
    required this.whenToTake,
    required this.image,
    required this.benefits,
    required this.nutrients,
  });

  final String id;
  final String name;
  final String shortDescription;
  final String detailDescription;
  final String dose;
  final String frequency;
  final String whenToTake;
  final String image;
  final List<String> benefits;
  final List<(String, String)> nutrients;
}

const brideSupplements = <BrideSupplement>[
  BrideSupplement(
    id: 'prenatal',
    name: 'Prenatal Multivitamin',
    shortDescription: 'Daily essential nutrients',
    detailDescription: 'Daily essential nutrients for overall health.',
    dose: '1 tablet',
    frequency: 'Daily',
    whenToTake: 'After breakfast',
    image: 'assets/images/bride_vit_prenatal.png',
    benefits: [
      'Supports overall health',
      'Boosts immunity',
      'Supports baby’s healthy growth',
      'Fills nutritional gaps',
    ],
    nutrients: [
      ('Folic Acid', '400 mcg'),
      ('Iron', '27 mg'),
      ('Calcium', '200 mg'),
      ('Vitamin D', '600 IU'),
    ],
  ),
  BrideSupplement(
    id: 'iron',
    name: 'Iron',
    shortDescription: 'Supports healthy blood levels',
    detailDescription:
        'Helps maintain healthy iron levels for energy and bridal stamina.',
    dose: '1 tablet',
    frequency: 'Daily',
    whenToTake: 'With lunch',
    image: 'assets/images/bride_vit_iron.png',
    benefits: [
      'Supports healthy blood levels',
      'Helps reduce fatigue',
      'Boosts wedding-day energy',
      'Important for future pregnancy prep',
    ],
    nutrients: [
      ('Iron', '18 mg'),
      ('Vitamin C', '50 mg'),
      ('Folate', '200 mcg'),
      ('B12', '6 mcg'),
    ],
  ),
  BrideSupplement(
    id: 'omega3',
    name: 'Omega 3',
    shortDescription: 'Heart & brain support',
    detailDescription:
        'Supports heart, brain, and skin health with essential fatty acids.',
    dose: '1 softgel',
    frequency: 'Daily',
    whenToTake: 'With dinner',
    image: 'assets/images/bride_vit_omega.png',
    benefits: [
      'Supports heart health',
      'Nourishes brain & mood',
      'Helps skin glow',
      'Supports future baby brain development',
    ],
    nutrients: [
      ('EPA', '180 mg'),
      ('DHA', '120 mg'),
      ('Omega-3', '300 mg'),
      ('Vitamin E', '2 IU'),
    ],
  ),
  BrideSupplement(
    id: 'd3',
    name: 'Vitamin D3',
    shortDescription: 'Bone & immunity support',
    detailDescription:
        'Supports strong bones, immunity, and balanced mood for busy bridal weeks.',
    dose: '1 capsule',
    frequency: 'Daily',
    whenToTake: 'Morning',
    image: 'assets/images/bride_vit_d3.png',
    benefits: [
      'Supports bone strength',
      'Boosts immunity',
      'Helps mood balance',
      'Important for calcium absorption',
    ],
    nutrients: [
      ('Vitamin D3', '1000 IU'),
      ('Calcium', '—'),
      ('Magnesium', '—'),
      ('Zinc', '—'),
    ],
  ),
];
