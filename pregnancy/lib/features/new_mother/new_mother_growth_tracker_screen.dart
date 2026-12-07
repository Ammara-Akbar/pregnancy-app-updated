import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/models/app_user_profile.dart';
import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/doctor_share.dart';

/// Simple baby growth tracker — weight / height / head with Firebase + doctor PDF.
class NewMotherGrowthTrackerScreen extends StatefulWidget {
  const NewMotherGrowthTrackerScreen({
    super.key,
    this.babyName = 'Baby',
  });

  final String babyName;

  @override
  State<NewMotherGrowthTrackerScreen> createState() =>
      _NewMotherGrowthTrackerScreenState();
}

class _NewMotherGrowthTrackerScreenState
    extends State<NewMotherGrowthTrackerScreen> {
  static const _journeyId = 'new_mother';

  static const _assetWeight = 'assets/images/growth_icon_weight.png';
  static const _assetHeight = 'assets/images/growth_icon_height.png';
  static const _assetHead = 'assets/images/growth_icon_head.png';
  static const _assetChart = 'assets/images/growth_icon_chart.png';
  static const _assetHistory = 'assets/images/feed_icon_history.png';

  static const _metrics = ['weight', 'height', 'head'];
  static const _metricLabels = ['Weight', 'Height', 'Head'];
  static const _ranges = ['All', '1M', '3M', '6M', '1Y'];
  static const _rangeDays = [0, 30, 90, 180, 365];

  bool _loading = true;
  bool _saving = false;
  int _metric = 0;
  int _range = 0;
  List<Map<String, dynamic>> _entries = [];
  late String _babyName = widget.babyName;

  String get _metricId => _metrics[_metric];

  List<Map<String, dynamic>> get _metricEntries {
    final now = DateTime.now();
    final days = _rangeDays[_range];
    final cutoff = days <= 0
        ? null
        : now.subtract(Duration(days: days)).millisecondsSinceEpoch;
    return [
      for (final e in _entries)
        if (e['metric']?.toString() == _metricId)
          if (cutoff == null ||
              ((e['createdAtMs'] as num?)?.toInt() ?? 0) >= cutoff)
            e,
    ];
  }

  /// Chronological (oldest → newest) for the chart.
  List<Map<String, dynamic>> get _chartEntries {
    final list = List<Map<String, dynamic>>.from(_metricEntries);
    list.sort(
      (a, b) => ((a['createdAtMs'] as num?)?.toInt() ?? 0)
          .compareTo((b['createdAtMs'] as num?)?.toInt() ?? 0),
    );
    if (list.length > 8) return list.sublist(list.length - 8);
    return list;
  }

  Map<String, dynamic>? _latestOf(String metric) {
    for (final e in _entries) {
      if (e['metric']?.toString() == metric) return e;
    }
    return null;
  }

  Map<String, dynamic>? _previousOf(String metric) {
    var seen = 0;
    for (final e in _entries) {
      if (e['metric']?.toString() != metric) continue;
      seen++;
      if (seen == 2) return e;
    }
    return null;
  }

  double? get _latestValue {
    final e = _latestOf(_metricId);
    return (e?['value'] as num?)?.toDouble();
  }

  double? get _prevValue {
    final e = _previousOf(_metricId);
    return (e?['value'] as num?)?.toDouble();
  }

  String get _unit => _metricId == 'weight' ? 'kg' : 'cm';

  String get _valueLabel {
    final v = _latestValue;
    if (v == null) return '—';
    if (_metricId == 'weight') return '${v.toStringAsFixed(2)} kg';
    return '${v.toStringAsFixed(1)} cm';
  }

  String get _deltaLabel {
    final cur = _latestValue;
    final prev = _prevValue;
    if (cur == null || prev == null) return '—';
    final d = cur - prev;
    final digits = _metricId == 'weight' ? 2 : 1;
    final sign = d >= 0 ? '+' : '';
    return '$sign${d.toStringAsFixed(digits)} $_unit';
  }

  bool get _deltaUp {
    final cur = _latestValue;
    final prev = _prevValue;
    if (cur == null || prev == null) return true;
    return cur >= prev;
  }

  String get _friendlyTip {
    final name = _babyName.trim().isEmpty ? 'Baby' : _babyName.trim();
    if (_entries.isEmpty) {
      return 'Log weight, height, or head size after checkups. Share the PDF with your doctor anytime.';
    }
    if (_latestOf('weight') == null) {
      return 'Weight helps track feeding. Add $name’s next weigh-in when you can.';
    }
    return 'Steady logging beats perfect numbers. Ask your doctor about growth charts for $name.';
  }

  String get _statusMessage {
    final name = _babyName.trim().isEmpty ? 'your baby' : _babyName.trim();
    if (_entries.isEmpty) {
      return 'Add the first measurement to start $name’s growth story.';
    }
    final w = _latestOf('weight');
    final h = _latestOf('height');
    if (w != null && h != null) {
      return '$name’s latest numbers are saved. Bring them to the next checkup.';
    }
    return 'Keep logging — small updates help you and your care team.';
  }

  List<double> get _chartPoints {
    final vals = [
      for (final e in _chartEntries) (e['value'] as num?)?.toDouble() ?? 0.0,
    ];
    if (vals.isEmpty) return const [];
    final minV = vals.reduce((a, b) => a < b ? a : b);
    final maxV = vals.reduce((a, b) => a > b ? a : b);
    final span = (maxV - minV).abs() < 0.0001 ? 1.0 : (maxV - minV);
    return [
      for (final v in vals) ((v - minV) / span * 0.75 + 0.15).clamp(0.05, 0.98),
    ];
  }

  List<String> get _chartXLabels => [
        for (final e in _chartEntries)
          DoctorShare.date(
            DateTime.fromMillisecondsSinceEpoch(
              (e['createdAtMs'] as num?)?.toInt() ?? 0,
            ),
          ).replaceAll(RegExp(r', \d{4}$'), ''),
      ];

  List<String> get _yLabels {
    final vals = [
      for (final e in _chartEntries) (e['value'] as num?)?.toDouble() ?? 0.0,
    ];
    if (vals.isEmpty) {
      return _metricId == 'weight'
          ? ['7 kg', '6 kg', '5 kg', '4 kg']
          : ['70 cm', '60 cm', '50 cm', '40 cm'];
    }
    final minV = vals.reduce((a, b) => a < b ? a : b);
    final maxV = vals.reduce((a, b) => a > b ? a : b);
    final top = maxV;
    final bottom = minV;
    final midHigh = bottom + (top - bottom) * 2 / 3;
    final midLow = bottom + (top - bottom) / 3;
    String fmt(double v) => _metricId == 'weight'
        ? '${v.toStringAsFixed(1)} kg'
        : '${v.toStringAsFixed(0)} cm';
    return [fmt(top), fmt(midHigh), fmt(midLow), fmt(bottom)];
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
      final repo = UserRepository.instance;
      final results = await Future.wait([
        repo.getBabyGrowthLogs(journeyId: _journeyId),
        repo.getProfile(),
        repo.hydrateLocalFromJourney(_journeyId),
      ]);
      final data = results[0] as Map<String, dynamic>;
      final profile = results[1] as AppUserProfile?;
      final journey = results[2] as Map<String, dynamic>?;

      var name =
          widget.babyName.trim().isNotEmpty ? widget.babyName.trim() : 'Baby';
      final profileBaby = profile?.babyName?.trim();
      if (profileBaby != null && profileBaby.isNotEmpty) name = profileBaby;
      if (journey != null) {
        final personalize = journey['personalize'];
        if (personalize is Map) {
          final bn = Map<String, dynamic>.from(personalize)['babyName']
              ?.toString()
              .trim();
          if (bn != null && bn.isNotEmpty) name = bn;
        }
        final jBaby = journey['babyName']?.toString().trim();
        if (jBaby != null && jBaby.isNotEmpty) name = jBaby;
      }

      final list = ((data['entries'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (!mounted) return;
      setState(() {
        _babyName = name;
        _entries = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String _assetFor(String metric) => switch (metric) {
        'height' => _assetHeight,
        'head' => _assetHead,
        _ => _assetWeight,
      };

  Color _colorFor(String metric) => switch (metric) {
        'height' => AppColors.iconBlue,
        'head' => AppColors.iconBaby,
        _ => AppColors.magenta,
      };

  String _labelFor(String metric) => switch (metric) {
        'height' => 'Height',
        'head' => 'Head',
        _ => 'Weight',
      };

  String _valueText(Map<String, dynamic> e) {
    final metric = e['metric']?.toString() ?? 'weight';
    final v = (e['value'] as num?)?.toDouble() ?? 0;
    if (metric == 'weight') return '${v.toStringAsFixed(2)} kg';
    return '${v.toStringAsFixed(1)} cm';
  }

  Future<void> _syncLatestToProfile() async {
    try {
      final w = _latestOf('weight');
      final h = _latestOf('height');
      final patch = <String, dynamic>{};
      if (w != null) {
        patch['babyWeightKg'] = (w['value'] as num?)?.toDouble();
      }
      if (h != null) {
        patch['babyHeightCm'] = (h['value'] as num?)?.toDouble();
      }
      if (patch.isEmpty) return;
      await UserRepository.instance.savePersonalize(
        journeyId: _journeyId,
        personalize: patch,
        babyName: _babyName.trim().isEmpty ? null : _babyName.trim(),
      );
    } catch (_) {}
  }

  DoctorReport _doctorReport() {
    final rows = <List<String>>[];
    for (final e in _entries.take(40)) {
      final ms = (e['createdAtMs'] as num?)?.toInt() ?? 0;
      final at = DateTime.fromMillisecondsSinceEpoch(ms);
      final note = (e['note'] ?? '').toString().trim();
      rows.add([
        DoctorShare.date(at),
        _labelFor(e['metric']?.toString() ?? 'weight'),
        _valueText(e),
        note.isEmpty ? '—' : note,
      ]);
    }

    String latest(String metric) {
      final e = _latestOf(metric);
      return e == null ? '—' : _valueText(e);
    }

    return DoctorReport(
      title: 'Baby growth log',
      clinicalFocus:
          'Parent-reported weight, length/height, and head circumference.',
      summary: [
        DoctorKv('Baby', _babyName),
        DoctorKv('Latest weight', latest('weight')),
        DoctorKv('Latest height', latest('height')),
        DoctorKv('Latest head', latest('head')),
        DoctorKv('Total saved entries', '${_entries.length}'),
      ],
      sections: [
        DoctorSection(
          title: 'Helpful notes for review',
          paragraphs: const [
            'Home scales can vary. Clinic measurements are best for growth charts.',
            'Please review sudden drops, poor weight gain, or head-size concerns with me.',
          ],
        ),
        if (rows.isNotEmpty)
          DoctorSection(
            title: 'Recent measurements (newest first)',
            tableHeaders: const ['Date', 'Metric', 'Value', 'Note'],
            tableRows: rows,
          ),
      ],
    );
  }

  Future<void> _shareWithDoctor() {
    return DoctorShare.present(
      context,
      subject: 'Baby growth log for my care team',
      report: _doctorReport(),
    );
  }

  Future<void> _saveEntry(Map<String, dynamic> entry) async {
    setState(() => _saving = true);
    try {
      await UserRepository.instance.addBabyGrowthLog(
        journeyId: _journeyId,
        entry: entry,
      );
      await _load();
      await _syncLatestToProfile();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Measurement saved'),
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
        title: const Text('Delete this measurement?'),
        content: Text(
          '${_labelFor(entry['metric']?.toString() ?? 'weight')} · ${_valueText(entry)}',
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

    setState(() => _saving = true);
    try {
      await UserRepository.instance.deleteBabyGrowthLog(
        journeyId: _journeyId,
        entryId: id,
      );
      await _load();
      await _syncLatestToProfile();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openAddSheet({String? initialMetric}) async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddGrowthSheet(
        initialMetric: initialMetric ?? _metricId,
        babyName: _babyName,
      ),
    );
    if (result == null || !mounted) return;
    final metric = result['metric']?.toString() ?? 'weight';
    final idx = _metrics.indexOf(metric);
    if (idx >= 0) setState(() => _metric = idx);
    await _saveEntry(result);
  }

  String _summaryValue(String metric) {
    final e = _latestOf(metric);
    if (e == null) return '—';
    return _valueText(e);
  }

  @override
  Widget build(BuildContext context) {
    final points = _chartPoints;
    final xLabels = _chartXLabels;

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
                            'Growth Tracker',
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
                            onPressed:
                                _entries.isEmpty ? null : _shareWithDoctor,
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
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppColors.mistPink),
                            ),
                            child: Row(
                              children: [
                                _GrowthAsset(
                                  asset: _assetHistory,
                                  size: 52,
                                  bg: const Color(0xFFFDEAF1),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    _friendlyTip,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      height: 1.4,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            '1. Log a measurement',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Tap the picture that matches what you measured',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _TypeCard(
                                  asset: _assetWeight,
                                  label: 'Weight',
                                  hint: 'kg',
                                  bg: const Color(0xFFFDEAF1),
                                  onTap: _saving
                                      ? null
                                      : () => _openAddSheet(
                                            initialMetric: 'weight',
                                          ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _TypeCard(
                                  asset: _assetHeight,
                                  label: 'Height',
                                  hint: 'cm',
                                  bg: const Color(0xFFE0F2FE),
                                  onTap: _saving
                                      ? null
                                      : () => _openAddSheet(
                                            initialMetric: 'height',
                                          ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _TypeCard(
                                  asset: _assetHead,
                                  label: 'Head',
                                  hint: 'cm',
                                  bg: const Color(0xFFF3E8FF),
                                  onTap: _saving
                                      ? null
                                      : () => _openAddSheet(
                                            initialMetric: 'head',
                                          ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            '2. Trend at a glance',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AppColors.blush,
                              borderRadius: BorderRadius.circular(28),
                            ),
                            child: Row(
                              children: [
                                for (var i = 0; i < _metricLabels.length; i++)
                                  Expanded(
                                    child: Material(
                                      color: _metric == i
                                          ? AppColors.magenta
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(24),
                                      child: InkWell(
                                        onTap: () =>
                                            setState(() => _metric = i),
                                        borderRadius: BorderRadius.circular(24),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 11,
                                            horizontal: 4,
                                          ),
                                          child: Text(
                                            _metricLabels[i],
                                            textAlign: TextAlign.center,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              color: _metric == i
                                                  ? AppColors.white
                                                  : AppColors.textDark,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppColors.mistPink),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    _GrowthAsset(
                                      asset: _assetFor(_metricId),
                                      size: 48,
                                      bg: _colorFor(_metricId)
                                          .withValues(alpha: 0.12),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _metricLabels[_metric],
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.textDark,
                                            ),
                                          ),
                                          Text(
                                            _latestOf(_metricId) == null
                                                ? 'No reading yet'
                                                : DoctorShare.date(
                                                    DateTime
                                                        .fromMillisecondsSinceEpoch(
                                                      (_latestOf(_metricId)![
                                                                  'createdAtMs']
                                                              as num?)
                                                          ?.toInt() ??
                                                          0,
                                                    ),
                                                  ),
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          _valueLabel,
                                          style: const TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textDark,
                                          ),
                                        ),
                                        if (_prevValue != null)
                                          Row(
                                            children: [
                                              Icon(
                                                _deltaUp
                                                    ? Icons
                                                        .arrow_upward_rounded
                                                    : Icons
                                                        .arrow_downward_rounded,
                                                size: 14,
                                                color: AppColors.iconHealth,
                                              ),
                                              Text(
                                                '$_deltaLabel vs last',
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.iconHealth,
                                                ),
                                              ),
                                            ],
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                SizedBox(
                                  height: 160,
                                  child: points.isEmpty
                                      ? Center(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Image.asset(
                                                _assetChart,
                                                width: 56,
                                                height: 56,
                                                errorBuilder: (_, __, ___) =>
                                                    const Icon(
                                                  Icons.show_chart_rounded,
                                                  color: AppColors.magenta,
                                                  size: 40,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              const Text(
                                                'Your chart appears after 1–2 logs',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppColors.textMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      : Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            SizedBox(
                                              width: 44,
                                              child: Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  for (final y in _yLabels)
                                                    Text(
                                                      y,
                                                      style: const TextStyle(
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color:
                                                            AppColors.skipGrey,
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                            Expanded(
                                              child: Column(
                                                children: [
                                                  Expanded(
                                                    child: CustomPaint(
                                                      painter:
                                                          _GrowthLinePainter(
                                                        points: points,
                                                      ),
                                                      child:
                                                          const SizedBox.expand(),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 8),
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .spaceBetween,
                                                    children: [
                                                      for (final x in xLabels)
                                                        Flexible(
                                                          child: Text(
                                                            x,
                                                            textAlign:
                                                                TextAlign
                                                                    .center,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style:
                                                                const TextStyle(
                                                              fontSize: 9,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              color: AppColors
                                                                  .skipGrey,
                                                            ),
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    for (var i = 0;
                                        i < _ranges.length;
                                        i++) ...[
                                      if (i > 0) const SizedBox(width: 6),
                                      Expanded(
                                        child: Material(
                                          color: _range == i
                                              ? AppColors.magenta
                                                  .withValues(alpha: 0.12)
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(18),
                                          child: InkWell(
                                            onTap: () =>
                                                setState(() => _range = i),
                                            borderRadius:
                                                BorderRadius.circular(18),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                vertical: 8,
                                              ),
                                              child: Text(
                                                _ranges[i],
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: _range == i
                                                      ? AppColors.magenta
                                                      : AppColors.textMuted,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppColors.mistPink),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Latest summary',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _SummaryCol(
                                        asset: _assetWeight,
                                        label: 'Weight',
                                        value: _summaryValue('weight'),
                                      ),
                                    ),
                                    const _VDivider(),
                                    Expanded(
                                      child: _SummaryCol(
                                        asset: _assetHeight,
                                        label: 'Height',
                                        value: _summaryValue('height'),
                                      ),
                                    ),
                                    const _VDivider(),
                                    Expanded(
                                      child: _SummaryCol(
                                        asset: _assetHead,
                                        label: 'Head',
                                        value: _summaryValue('head'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppColors.mistPink),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'For moms',
                                        style: TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        _statusMessage,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          height: 1.35,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _GrowthAsset(
                                  asset: _assetChart,
                                  size: 56,
                                  bg: AppColors.iconMedicine
                                      .withValues(alpha: 0.14),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            '3. Measurement log',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Long-press or tap delete if you logged by mistake',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (_entries.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: AppColors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: AppColors.mistPink),
                              ),
                              child: const Text(
                                'Your measurements will show here after you save one.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  height: 1.4,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            )
                          else
                            for (final e in _entries.take(20))
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: _HistoryRow(
                                  asset: _assetFor(
                                    e['metric']?.toString() ?? 'weight',
                                  ),
                                  color: _colorFor(
                                    e['metric']?.toString() ?? 'weight',
                                  ),
                                  title: _labelFor(
                                    e['metric']?.toString() ?? 'weight',
                                  ),
                                  subtitle: DoctorShare.date(
                                    DateTime.fromMillisecondsSinceEpoch(
                                      (e['createdAtMs'] as num?)?.toInt() ?? 0,
                                    ),
                                  ),
                                  note: (e['note'] ?? '').toString().trim(),
                                  value: _valueText(e),
                                  onDelete: () => _confirmDelete(e),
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
                        onPressed: _saving ? null : () => _openAddSheet(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.magenta,
                          foregroundColor: AppColors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        child: const Text(
                          '+ Add Measurement',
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

class _GrowthAsset extends StatelessWidget {
  const _GrowthAsset({
    required this.asset,
    required this.size,
    required this.bg,
  });

  final String asset;
  final double size;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Image.asset(
        asset,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const Icon(
          Icons.show_chart_rounded,
          color: AppColors.magenta,
        ),
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.asset,
    required this.label,
    required this.hint,
    required this.bg,
    required this.onTap,
  });

  final String asset;
  final String label;
  final String hint;
  final Color bg;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.mistPink),
          ),
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Image.asset(
                  asset,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.show_chart_rounded,
                    color: AppColors.magenta,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              Text(
                hint,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCol extends StatelessWidget {
  const _SummaryCol({
    required this.asset,
    required this.label,
    required this.value,
  });

  final String asset;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Image.asset(
          asset,
          width: 36,
          height: 36,
          errorBuilder: (_, __, ___) => const Icon(
            Icons.show_chart_rounded,
            color: AppColors.magenta,
            size: 28,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
      ],
    );
  }
}

class _VDivider extends StatelessWidget {
  const _VDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 64,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: AppColors.mistPink.withValues(alpha: 0.9),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.asset,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.note,
    required this.value,
    required this.onDelete,
  });

  final String asset;
  final Color color;
  final String title;
  final String subtitle;
  final String note;
  final String value;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.mistPink),
      ),
      child: Row(
        children: [
          _GrowthAsset(
            asset: asset,
            size: 46,
            bg: color.withValues(alpha: 0.12),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                Text(
                  note.isEmpty ? subtitle : '$subtitle · $note',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          IconButton(
            tooltip: 'Delete',
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded),
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}

class _GrowthLinePainter extends CustomPainter {
  const _GrowthLinePainter({required this.points});

  final List<double> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final grid = Paint()
      ..color = AppColors.mistPink.withValues(alpha: 0.7)
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final dx = points.length == 1 ? 0.0 : size.width / (points.length - 1);
    Offset at(int i) {
      final x = dx * i;
      final y = size.height * (1 - points[i].clamp(0.0, 1.0));
      return Offset(x, y);
    }

    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(at(i).dx, at(i).dy);
    }

    final fill = Path.from(path)
      ..lineTo(at(points.length - 1).dx, size.height)
      ..lineTo(at(0).dx, size.height)
      ..close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.magenta.withValues(alpha: 0.28),
            AppColors.magenta.withValues(alpha: 0.02),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.magenta,
    );

    for (var i = 0; i < points.length; i++) {
      final p = at(i);
      canvas.drawCircle(p, 5, Paint()..color = AppColors.white);
      canvas.drawCircle(
        p,
        5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = AppColors.magenta,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GrowthLinePainter oldDelegate) {
    return oldDelegate.points != points;
  }
}

class _AddGrowthSheet extends StatefulWidget {
  const _AddGrowthSheet({
    required this.initialMetric,
    required this.babyName,
  });

  final String initialMetric;
  final String babyName;

  @override
  State<_AddGrowthSheet> createState() => _AddGrowthSheetState();
}

class _AddGrowthSheetState extends State<_AddGrowthSheet> {
  late String _metric = widget.initialMetric;
  late DateTime _date = DateTime.now();
  final _valueController = TextEditingController();
  final _noteController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _valueController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String get _unit => _metric == 'weight' ? 'kg' : 'cm';

  String get _hint => switch (_metric) {
        'height' => 'e.g. 62.0',
        'head' => 'e.g. 40.5',
        _ => 'e.g. 6.20',
      };

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 365 * 2)),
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
    if (picked != null) {
      setState(() => _date = DateTime(picked.year, picked.month, picked.day));
    }
  }

  void _save() {
    final raw = _valueController.text.trim().replaceAll(',', '.');
    final value = double.tryParse(raw);
    if (value == null || value <= 0) {
      setState(() => _error = 'Enter a valid $_unit value');
      return;
    }
    if (_metric == 'weight' && (value < 1 || value > 30)) {
      setState(() => _error = 'Weight should be between 1–30 kg');
      return;
    }
    if (_metric != 'weight' && (value < 20 || value > 120)) {
      setState(() => _error = 'Value should be between 20–120 cm');
      return;
    }

    final when = DateTime(
      _date.year,
      _date.month,
      _date.day,
      DateTime.now().hour,
      DateTime.now().minute,
    );
    Navigator.pop(context, <String, dynamic>{
      'metric': _metric,
      'value': value,
      'note': _noteController.text.trim(),
      'createdAtMs': when.millisecondsSinceEpoch,
      'dateKey': UserRepository.dailyTaskDateKey(when),
    });
  }

  Widget _metricChip(String id, String label, String asset) {
    final selected = _metric == id;
    return Expanded(
      child: Material(
        color: selected
            ? AppColors.magenta.withValues(alpha: 0.14)
            : AppColors.softPink,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () => setState(() {
            _metric = id;
            _error = null;
          }),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? AppColors.magenta : Colors.transparent,
                width: 1.8,
              ),
            ),
            child: Column(
              children: [
                Image.asset(
                  asset,
                  width: 28,
                  height: 28,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.show_chart_rounded,
                    color: AppColors.magenta,
                    size: 22,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: selected ? AppColors.magenta : AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final name =
        widget.babyName.trim().isEmpty ? 'baby' : widget.babyName.trim();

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
                  Image.asset(
                    'assets/images/growth_icon_chart.png',
                    width: 44,
                    height: 44,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.show_chart_rounded,
                      color: AppColors.magenta,
                      size: 36,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Add Measurement',
                          style: TextStyle(
                            fontSize: 18.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        Text(
                          'Quick log for $name',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                    color: AppColors.skipGrey,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Metric',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _metricChip(
                    'weight',
                    'Weight',
                    'assets/images/growth_icon_weight.png',
                  ),
                  const SizedBox(width: 8),
                  _metricChip(
                    'height',
                    'Height',
                    'assets/images/growth_icon_height.png',
                  ),
                  const SizedBox(width: 8),
                  _metricChip(
                    'head',
                    'Head',
                    'assets/images/growth_icon_head.png',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Value ($_unit)',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _valueController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                autofocus: true,
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                decoration: InputDecoration(
                  hintText: _hint,
                  suffixText: _unit,
                  suffixStyle: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.magenta,
                  ),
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
                  errorText: _error,
                ),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 14),
              Material(
                color: AppColors.softPink,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Image.asset(
                          'assets/images/feed_icon_clock.png',
                          width: 36,
                          height: 36,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.calendar_today_outlined,
                            color: AppColors.magenta,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            DoctorShare.date(_date),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        const Text(
                          'Change',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.magenta,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _noteController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Note (optional)',
                  hintText: 'after checkup, morning reading…',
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
                    'Save Measurement',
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
