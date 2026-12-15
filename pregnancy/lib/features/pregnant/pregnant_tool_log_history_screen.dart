import 'package:flutter/material.dart';

import '../../core/utils/doctor_share.dart';

/// One saved tool log for the shared history screen.
class PregnantToolLogItem {
  const PregnantToolLogItem({
    required this.id,
    required this.at,
    required this.title,
    required this.subtitle,
    this.details = const [],
    this.badge,
    this.badgeColor,
    this.raw,
  });

  final String id;
  final DateTime at;
  final String title;
  final String subtitle;
  final List<({String label, String value})> details;
  final String? badge;
  final Color? badgeColor;
  final Map<String, dynamic>? raw;
}

/// Kick-counter-style history: day chips, full list, tap for detail, delete.
class PregnantToolLogHistoryScreen extends StatefulWidget {
  const PregnantToolLogHistoryScreen({
    super.key,
    required this.title,
    required this.accent,
    required this.background,
    required this.ink,
    required this.muted,
    required this.border,
    required this.surface,
    required this.loadLogs,
    this.onDelete,
    this.doctorReport,
    this.emptyMessage = 'No saved logs yet.',
  });

  final String title;
  final Color accent;
  final Color background;
  final Color ink;
  final Color muted;
  final Color border;
  final Color surface;
  final Future<List<PregnantToolLogItem>> Function() loadLogs;
  final Future<void> Function(PregnantToolLogItem item)? onDelete;
  final DoctorReport Function(List<PregnantToolLogItem> items)? doctorReport;
  final String emptyMessage;

  @override
  State<PregnantToolLogHistoryScreen> createState() =>
      _PregnantToolLogHistoryScreenState();
}

class _PregnantToolLogHistoryScreenState
    extends State<PregnantToolLogHistoryScreen> {
  bool _loading = true;
  List<PregnantToolLogItem> _all = const [];
  DateTime? _selectedDay; // null = All

  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  List<PregnantToolLogItem> get _filtered {
    final day = _selectedDay;
    if (day == null) return _all;
    return [
      for (final item in _all)
        if (_sameDay(_dateOnly(item.at), day)) item,
    ];
  }

  List<DateTime> get _dayChoices {
    final days = <DateTime>{};
    for (final item in _all) {
      days.add(_dateOnly(item.at));
    }
    final sorted = days.toList()..sort((a, b) => b.compareTo(a));
    return sorted.take(21).toList();
  }

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    setState(() => _loading = true);
    try {
      final logs = await widget.loadLogs();
      logs.sort((a, b) => b.at.compareTo(a.at));
      if (!mounted) return;
      setState(() {
        _all = logs;
        _loading = false;
        if (_selectedDay != null &&
            !_dayChoices.any((d) => _sameDay(d, _selectedDay!))) {
          _selectedDay = null;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _all = const [];
        _loading = false;
      });
    }
  }

  String _chipLabel(DateTime d) {
    if (_sameDay(d, _today)) return 'Today';
    final yday = _today.subtract(const Duration(days: 1));
    if (_sameDay(d, yday)) return 'Yest';
    return '${d.month}/${d.day}';
  }

  String _dayHeading(DateTime? d) {
    if (d == null) return 'All logs';
    if (_sameDay(d, _today)) return 'Today';
    final yday = _today.subtract(const Duration(days: 1));
    if (_sameDay(d, yday)) return 'Yesterday';
    return DoctorShare.date(d);
  }

  String _formatWhen(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    final period = d.hour >= 12 ? 'PM' : 'AM';
    return '${DoctorShare.date(d)} · $h:$m $period';
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDay ?? _today,
      firstDate: _today.subtract(const Duration(days: 365)),
      lastDate: _today,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: widget.accent,
              onPrimary: Colors.white,
              surface: widget.background,
              onSurface: widget.ink,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() => _selectedDay = _dateOnly(picked));
  }

  Future<void> _share() async {
    final builder = widget.doctorReport;
    if (builder == null) return;
    await DoctorShare.present(
      context,
      subject: '${widget.title} for my care team',
      report: builder(_filtered.isEmpty ? _all : _filtered),
    );
  }

  Future<void> _confirmDelete(PregnantToolLogItem item) async {
    final delete = widget.onDelete;
    if (delete == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: widget.surface,
        title: Text('Delete log?', style: TextStyle(color: widget.ink)),
        content: Text(
          'Remove “${item.title}” from history.',
          style: TextStyle(color: widget.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: widget.accent),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await delete(item);
      if (!mounted) return;
      setState(() {
        _all = [for (final e in _all) if (e.id != item.id) e];
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Log deleted'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Couldn’t delete. Try again.')),
      );
    }
  }

  Future<void> _showDetail(PregnantToolLogItem item) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: widget.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: widget.border,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: widget.ink,
                        ),
                      ),
                    ),
                    if (item.badge != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: (item.badgeColor ?? widget.accent)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          item.badge!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: item.badgeColor ?? widget.accent,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _formatWhen(item.at),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: widget.muted,
                  ),
                ),
                if (item.subtitle.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    item.subtitle,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                      color: widget.ink,
                    ),
                  ),
                ],
                if (item.details.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    decoration: BoxDecoration(
                      color: widget.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: widget.border),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < item.details.length; i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 110,
                                child: Text(
                                  item.details[i].label,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: widget.muted,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  item.details[i].value,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: widget.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (widget.onDelete != null)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        Navigator.pop(context);
                        await _confirmDelete(item);
                      },
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text(
                        'Delete this log',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: widget.accent,
                        side: BorderSide(color: widget.border),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    return Scaffold(
      backgroundColor: widget.background,
      appBar: AppBar(
        backgroundColor: widget.background,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        foregroundColor: widget.ink,
        centerTitle: true,
        title: Text(
          widget.title,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          if (widget.doctorReport != null)
            IconButton(
              tooltip: 'Share with doctor',
              onPressed: _loading || _all.isEmpty ? null : _share,
              icon: const Icon(Icons.ios_share_rounded),
            ),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: widget.accent))
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Pick a day',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: widget.ink,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _pickDay,
                      icon: const Icon(Icons.calendar_today_rounded, size: 16),
                      label: const Text(
                        'Calendar',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      style: TextButton.styleFrom(foregroundColor: widget.accent),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text('All (${_all.length})'),
                          selected: _selectedDay == null,
                          onSelected: (_) =>
                              setState(() => _selectedDay = null),
                          selectedColor: widget.accent.withValues(alpha: 0.18),
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: _selectedDay == null
                                ? widget.accent
                                : widget.ink,
                          ),
                          side: BorderSide(
                            color: _selectedDay == null
                                ? widget.accent
                                : widget.border,
                          ),
                          backgroundColor: widget.surface,
                          showCheckmark: false,
                        ),
                      ),
                      for (final day in _dayChoices)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(() {
                              final count = _all
                                  .where((e) => _sameDay(_dateOnly(e.at), day))
                                  .length;
                              return '${_chipLabel(day)} ($count)';
                            }()),
                            selected: _selectedDay != null &&
                                _sameDay(_selectedDay!, day),
                            onSelected: (_) =>
                                setState(() => _selectedDay = day),
                            selectedColor:
                                widget.accent.withValues(alpha: 0.18),
                            labelStyle: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: _selectedDay != null &&
                                      _sameDay(_selectedDay!, day)
                                  ? widget.accent
                                  : widget.ink,
                            ),
                            side: BorderSide(
                              color: _selectedDay != null &&
                                      _sameDay(_selectedDay!, day)
                                  ? widget.accent
                                  : widget.border,
                            ),
                            backgroundColor: widget.surface,
                            showCheckmark: false,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '${_dayHeading(_selectedDay)} · ${filtered.length} '
                  '${filtered.length == 1 ? 'log' : 'logs'}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: widget.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tap a log to see full details.',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: widget.muted,
                  ),
                ),
                if (widget.doctorReport != null) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _all.isEmpty ? null : _share,
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    label: const Text(
                      'Share PDF with doctor',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: widget.accent,
                      side: BorderSide(color: widget.border),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                if (filtered.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: widget.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: widget.border),
                    ),
                    child: Text(
                      _selectedDay == null
                          ? widget.emptyMessage
                          : 'No logs on ${_dayHeading(_selectedDay)}.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: widget.muted,
                      ),
                    ),
                  )
                else
                  for (final item in filtered) ...[
                    Material(
                      color: widget.surface,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _showDetail(item),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: widget.border),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: widget.accent.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.history_rounded,
                                  color: widget.accent,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: widget.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _formatWhen(item.at),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: widget.muted,
                                      ),
                                    ),
                                    if (item.subtitle.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        item.subtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                          color: widget.muted,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (item.badge != null)
                                Padding(
                                  padding: const EdgeInsets.only(right: 4),
                                  child: Text(
                                    item.badge!,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: item.badgeColor ?? widget.accent,
                                    ),
                                  ),
                                ),
                              if (widget.onDelete != null)
                                IconButton(
                                  tooltip: 'Delete',
                                  onPressed: () => _confirmDelete(item),
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    color: widget.muted,
                                    size: 20,
                                  ),
                                )
                              else
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: widget.muted,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
              ],
            ),
    );
  }
}
