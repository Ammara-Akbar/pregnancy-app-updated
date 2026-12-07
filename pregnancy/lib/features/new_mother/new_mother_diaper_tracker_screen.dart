import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/doctor_share.dart';

/// Diaper Tracker — summary card, add button, and today's log.
class NewMotherDiaperTrackerScreen extends StatefulWidget {
  const NewMotherDiaperTrackerScreen({super.key});

  @override
  State<NewMotherDiaperTrackerScreen> createState() =>
      _NewMotherDiaperTrackerScreenState();
}

class _NewMotherDiaperTrackerScreenState
    extends State<NewMotherDiaperTrackerScreen> {
  static const _journeyId = 'new_mother';
  static const _babyDailyTool = 'baby_daily';

  bool _loading = true;
  bool _saving = false;
  List<Map<String, dynamic>> _entries = [];

  String get _todayKey => UserRepository.dailyTaskDateKey();

  List<Map<String, dynamic>> get _todayEntries {
    final list = [
      for (final e in _entries)
        if (e['dateKey']?.toString() == _todayKey) e,
    ];
    list.sort((a, b) {
      final aMs = (a['createdAtMs'] as num?)?.toInt() ?? 0;
      final bMs = (b['createdAtMs'] as num?)?.toInt() ?? 0;
      return bMs.compareTo(aMs);
    });
    return list;
  }

  int get _todayCount => _todayEntries.length;

  String get _dateLabel {
    final n = DateTime.now();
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
    return 'Today, ${n.day} ${months[n.month - 1]}';
  }

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await UserRepository.instance.getDiaperLogs(
        journeyId: _journeyId,
      );
      final list = ((data['entries'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (!mounted) return;
      setState(() {
        _entries = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String _typeLabel(String type) => switch (type) {
        'dirty' => 'Dirty',
        'mixed' => 'Wet + Dirty',
        _ => 'Wet',
      };

  String _formatTime(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    final period = d.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }

  Future<void> _syncBabyDailyCount() async {
    try {
      final todayKey = _todayKey;
      final count = _todayCount.clamp(0, 40);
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
      today['diaperCount'] = count;
      today['updatedAtMs'] = DateTime.now().millisecondsSinceEpoch;
      final next = <Map<String, dynamic>>[
        today,
        ...items.where((e) => e['id']?.toString() != todayKey),
      ];
      await UserRepository.instance.saveProfileToolItems(
        journeyId: _journeyId,
        toolType: _babyDailyTool,
        items: next.take(14).toList(),
      );
      if (count > 0) {
        await UserRepository.instance.setDailyTaskDone(
          journeyId: _journeyId,
          taskId: 'diaper',
          done: true,
        );
      }
    } catch (_) {}
  }

  DoctorReport _doctorReport() {
    final rows = <List<String>>[];
    for (final e in _entries.take(40)) {
      final ms = (e['createdAtMs'] as num?)?.toInt() ?? 0;
      final at = DateTime.fromMillisecondsSinceEpoch(ms);
      final note = (e['note'] ?? '').toString().trim();
      rows.add([
        '${DoctorShare.date(at)} ${DoctorShare.clock(at)}',
        _typeLabel(e['type']?.toString() ?? 'wet'),
        e['rash'] == true ? 'Yes' : 'No',
        note.isEmpty ? '—' : note,
      ]);
    }

    return DoctorReport(
      title: 'Baby diaper log',
      clinicalFocus:
          'Parent-reported diaper output (wet / dirty / mixed) and rash notes.',
      summary: [
        DoctorKv('Changes logged today', '$_todayCount'),
        DoctorKv('Total saved entries', '${_entries.length}'),
      ],
      sections: [
        DoctorSection(
          title: 'Helpful notes for review',
          paragraphs: const [
            'Wet diaper count is a useful hydration signal once milk supply is established.',
            'Please review fewer wet diapers, blood in stool, or a spreading rash with me.',
          ],
        ),
        if (rows.isNotEmpty)
          DoctorSection(
            title: 'Recent changes (newest first)',
            tableHeaders: const ['When', 'Type', 'Rash', 'Note'],
            tableRows: rows,
          ),
      ],
    );
  }

  Future<void> _shareWithDoctor() {
    return DoctorShare.present(
      context,
      subject: 'Baby diaper log for my care team',
      report: _doctorReport(),
    );
  }

  Future<void> _saveEntry(Map<String, dynamic> entry) async {
    setState(() => _saving = true);
    try {
      await UserRepository.instance.addDiaperLog(
        journeyId: _journeyId,
        entry: entry,
      );
      await _load();
      await _syncBabyDailyCount();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Diaper change saved'),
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

  Future<void> _confirmDelete(Map<String, dynamic> entry) async {
    final id = entry['id']?.toString() ?? '';
    if (id.isEmpty) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this change?'),
        content: const Text(
          'This removes it from your history.',
          style: TextStyle(height: 1.35),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.magenta),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _deleteEntry(id);
  }

  Future<void> _deleteEntry(String id) async {
    final previous = List<Map<String, dynamic>>.from(_entries);
    setState(() {
      _entries = [
        for (final e in _entries)
          if (e['id']?.toString() != id) e,
      ];
      _saving = true;
    });
    try {
      await UserRepository.instance.deleteDiaperLog(
        journeyId: _journeyId,
        entryId: id,
      );
      await _syncBabyDailyCount();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Removed from your history'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _entries = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openAddSheet({String initialType = 'wet'}) async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AddDiaperSheet(initialType: initialType),
    );
    if (result == null || !mounted) return;
    await _saveEntry(result);
  }

  Future<void> _openDetail(Map<String, dynamic> entry) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final ms = (entry['createdAtMs'] as num?)?.toInt() ?? 0;
        final at = DateTime.fromMillisecondsSinceEpoch(ms);
        final note = (entry['note'] ?? '').toString().trim();
        final rash = entry['rash'] == true;
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _typeLabel(entry['type']?.toString() ?? 'wet'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _formatTime(at),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              if (rash) ...[
                const SizedBox(height: 10),
                const Text(
                  'Diaper rash noted',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.magenta,
                  ),
                ),
              ],
              if (note.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  note,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textDark,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _confirmDelete(entry);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.magenta,
                    side: const BorderSide(color: AppColors.magenta),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Delete',
                    style: TextStyle(fontWeight: FontWeight.w700),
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
    final today = _todayEntries;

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
                    child: SizedBox(
                      height: 48,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const Text(
                            'Diaper Tracker',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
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
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: _saving
                                ? const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.magenta,
                                      ),
                                    ),
                                  )
                                : DoctorShare.appBarIcon(
                                    onPressed: _entries.isEmpty
                                        ? null
                                        : _shareWithDoctor,
                                    color: AppColors.textDark,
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
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          Text(
                            _dateLabel,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              vertical: 28,
                              horizontal: 16,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.blush,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: AppColors.ringPink.withValues(alpha: 0.8),
                              ),
                            ),
                            child: Column(
                              children: [
                                Image.asset(
                                  'assets/images/baby_care_icon_diaper.png',
                                  width: 42,
                                  height: 42,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.baby_changing_station_rounded,
                                    size: 40,
                                    color: AppColors.magenta,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  '$_todayCount',
                                  style: const TextStyle(
                                    fontSize: 42,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.magenta,
                                    height: 1.05,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Diaper Changes',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: FilledButton(
                              onPressed:
                                  _saving ? null : () => _openAddSheet(),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.magenta,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(26),
                                ),
                              ),
                              child: const Text(
                                '+ Add Diaper Change',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          const Text(
                            "Today's Log",
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (today.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: AppColors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: AppColors.ringPink),
                              ),
                              child: const Text(
                                'No diaper changes logged yet today.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            )
                          else
                            Container(
                              decoration: BoxDecoration(
                                color: AppColors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: AppColors.ringPink),
                              ),
                              child: Column(
                                children: [
                                  for (var i = 0; i < today.length; i++) ...[
                                    if (i > 0)
                                      const Divider(
                                        height: 1,
                                        color: AppColors.ringPink,
                                      ),
                                    _LogRow(
                                      time: _formatTime(
                                        DateTime.fromMillisecondsSinceEpoch(
                                          (today[i]['createdAtMs'] as num?)
                                                  ?.toInt() ??
                                              0,
                                        ),
                                      ),
                                      type: _typeLabel(
                                        today[i]['type']?.toString() ?? 'wet',
                                      ),
                                      onTap: () => _openDetail(today[i]),
                                    ),
                                  ],
                                ],
                              ),
                            ),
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

class _LogRow extends StatelessWidget {
  const _LogRow({
    required this.time,
    required this.type,
    required this.onTap,
  });

  final String time;
  final String type;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.blush,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Image.asset(
                  'assets/images/baby_care_icon_diaper.png',
                  width: 22,
                  height: 22,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.baby_changing_station_rounded,
                    color: AppColors.magenta,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      time,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      type,
                      style: const TextStyle(
                        fontSize: 13,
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

class _AddDiaperSheet extends StatefulWidget {
  const _AddDiaperSheet({this.initialType = 'wet'});

  final String initialType;

  @override
  State<_AddDiaperSheet> createState() => _AddDiaperSheetState();
}

class _AddDiaperSheetState extends State<_AddDiaperSheet> {
  late String _type = widget.initialType;
  bool _rash = false;
  final _noteCtrl = TextEditingController();
  DateTime _when = DateTime.now();

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_when),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.magenta,
                ),
          ),
          child: child!,
        );
      },
    );
    if (t == null) return;
    setState(() {
      _when = DateTime(_when.year, _when.month, _when.day, t.hour, t.minute);
    });
  }

  void _save() {
    Navigator.pop(context, <String, dynamic>{
      'createdAtMs': _when.millisecondsSinceEpoch,
      'dateKey': UserRepository.dailyTaskDateKey(_when),
      'type': _type,
      'rash': _rash,
      'note': _noteCtrl.text.trim(),
    });
  }

  Widget _typeOption({
    required String id,
    required String label,
  }) {
    final selected = _type == id;
    return Expanded(
      child: Material(
        color: selected ? AppColors.blush : AppColors.softPink,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () => setState(() => _type = id),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? AppColors.magenta : AppColors.ringPink,
                width: selected ? 1.5 : 1.1,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.magenta : AppColors.textDark,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(28),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add Diaper Change',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Type',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _typeOption(id: 'wet', label: 'Wet'),
                  const SizedBox(width: 8),
                  _typeOption(id: 'dirty', label: 'Dirty'),
                  const SizedBox(width: 8),
                  _typeOption(id: 'mixed', label: 'Wet + Dirty'),
                ],
              ),
              const SizedBox(height: 14),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.schedule_rounded,
                  color: AppColors.magenta,
                ),
                title: const Text(
                  'Time',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(DoctorShare.clock(_when)),
                trailing: TextButton(
                  onPressed: _pickTime,
                  child: const Text('Change'),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _rash,
                onChanged: (v) => setState(() => _rash = v),
                activeThumbColor: AppColors.magenta,
                title: const Text(
                  'Diaper rash noted',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              TextField(
                controller: _noteCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Note (optional)',
                  hintText: 'Color, amount, cream used…',
                  filled: true,
                  fillColor: AppColors.softPink.withValues(alpha: 0.45),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Save change',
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
