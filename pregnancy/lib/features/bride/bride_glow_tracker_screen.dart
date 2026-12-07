import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'bride_log_glow_data_screen.dart';

/// Bridal glow tracker — daily score, weekly chart, factors, Firebase save.
class BrideGlowTrackerScreen extends StatefulWidget {
  const BrideGlowTrackerScreen({
    super.key,
    this.journeyId,
  });

  final String? journeyId;

  @override
  State<BrideGlowTrackerScreen> createState() => _BrideGlowTrackerScreenState();
}

class _BrideGlowTrackerScreenState extends State<BrideGlowTrackerScreen> {
  static const _bg = Color(0xFFFFF5F7);
  static const _weekDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  bool _loading = true;
  bool _saving = false;
  bool _loggedToday = false;
  GlowLogResult? _todayLog;

  int _scorePct = 0;
  int _glasses = 0;
  double _sleepHours = 0;
  String _skinLabel = '—';
  String _stressLabel = '—';
  List<double> _weekPoints = List<double>.filled(7, 0.15);

  String get _journeyId =>
      widget.journeyId ??
      UserPreferences.instance.journeyId ??
      'bride';

  String get _statusLine {
    if (!_loggedToday) return 'Log today to track your glow';
    if (_scorePct >= 80) return "You're glowing!";
    if (_scorePct >= 65) return 'Nice glow building';
    return 'Keep caring gently';
  }

  String get _weekSubtitle {
    final logged = _weekPoints.where((p) => p > 0.15).length;
    if (logged == 0) return 'Log daily to see your week trend.';
    if (logged >= 5) return 'Great job! Keep following your routine.';
    return 'Keep logging to build a clearer week view.';
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final todayKey = UserRepository.dailyTaskDateKey();
      final today = await UserRepository.instance.getGlowLog(
        journeyId: _journeyId,
        dateKey: todayKey,
      );

      final now = DateTime.now();
      final todayDate = DateTime(now.year, now.month, now.day);
      final monday = todayDate.subtract(Duration(days: todayDate.weekday - 1));
      final sunday = monday.add(const Duration(days: 6));
      final weekLogs = await UserRepository.instance.getGlowLogs(
        journeyId: _journeyId,
        days: 7,
        endDate: sunday,
      );

      final byDate = <String, Map<String, dynamic>>{
        for (final log in weekLogs)
          if (log['date'] != null) log['date'].toString(): log,
      };

      final points = <double>[];
      for (var i = 0; i < 7; i++) {
        final key = UserRepository.dailyTaskDateKey(monday.add(Duration(days: i)));
        final log = byDate[key];
        if (log == null) {
          points.add(0.15);
        } else {
          final score = (log['scorePercent'] as num?)?.toInt() ?? 0;
          points.add((score / 100).clamp(0.15, 1.0));
        }
      }

      if (!mounted) return;
      setState(() {
        _weekPoints = points;
        if (today != null) {
          final result = GlowLogResult.fromMap(today);
          _todayLog = result;
          _loggedToday = true;
          _scorePct = (today['scorePercent'] as num?)?.toInt() ??
              result.scorePercent;
          _glasses = result.glasses;
          _sleepHours = result.sleepHours;
          _skinLabel = today['skinLabel']?.toString() ?? result.skinLabel;
          _stressLabel = today['stressLabel']?.toString() ?? result.stressLabel;
        } else {
          _todayLog = null;
          _loggedToday = false;
          _scorePct = 0;
          _glasses = 0;
          _sleepHours = 0;
          _skinLabel = '—';
          _stressLabel = '—';
        }
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _openLog() async {
    final result = await Navigator.of(context).push<GlowLogResult>(
      MaterialPageRoute(
        builder: (_) => BrideLogGlowDataScreen(initial: _todayLog),
      ),
    );
    if (result == null || !mounted) return;

    setState(() {
      _saving = true;
      _todayLog = result;
      _scorePct = result.scorePercent;
      _glasses = result.glasses;
      _sleepHours = result.sleepHours;
      _skinLabel = result.skinLabel;
      _stressLabel = result.stressLabel;
      _loggedToday = true;
    });

    try {
      await UserRepository.instance.saveGlowLog(
        journeyId: _journeyId,
        log: result.toMap(),
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Glow saved — ${result.scorePercent}% today'),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(UserRepository.instance.messageFor(e)),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        centerTitle: true,
        foregroundColor: AppColors.textDark,
        title: const Text(
          'Glow Tracker',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          Stack(
            children: [
              IconButton(
                onPressed: _saving ? null : _openLog,
                icon: const Icon(Icons.calendar_month_outlined),
                color: AppColors.textDark,
              ),
              if (!_loggedToday && !_loading)
                Positioned(
                  right: 10,
                  top: 10,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE53935),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.magenta),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 16, 6, 8),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.mistPink),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.magenta.withValues(alpha: 0.08),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Your Glow Score',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _loggedToday ? '$_scorePct%' : '—',
                                style: const TextStyle(
                                  fontSize: 40,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.magenta,
                                  height: 1,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _statusLine,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.iconHealth,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Image.asset(
                        'assets/images/bride_glow_hero.png',
                        width: 120,
                        height: 130,
                        fit: BoxFit.contain,
                        errorBuilder: (_, error, stack) => Image.asset(
                          'assets/images/bride_skincare_hero.png',
                          width: 120,
                          height: 130,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'This Week Progress',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _weekSubtitle,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.fromLTRB(8, 16, 12, 12),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.mistPink),
                  ),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 160,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(
                              width: 34,
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  _AxisLabel('100%'),
                                  _AxisLabel('75%'),
                                  _AxisLabel('50%'),
                                  _AxisLabel('25%'),
                                  _AxisLabel('0%'),
                                ],
                              ),
                            ),
                            Expanded(
                              child: CustomPaint(
                                painter: _WeekLinePainter(points: _weekPoints),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const SizedBox(width: 34),
                          for (final d in _weekDays)
                            Expanded(
                              child: Text(
                                d,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Key Factors',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Update daily to improve your glow',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _FactorCard(
                        icon: Icons.health_and_safety_outlined,
                        iconColor: AppColors.magenta,
                        title: 'Skin Health',
                        value: _skinLabel,
                        onTap: _openLog,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _FactorCard(
                        icon: Icons.water_drop_rounded,
                        iconColor: const Color(0xFF5BA8D8),
                        title: 'Hydration',
                        value: _loggedToday ? '$_glasses/8 Glasses' : '—',
                        onTap: _openLog,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _FactorCard(
                        icon: Icons.nightlight_round,
                        iconColor: AppColors.iconFamily,
                        title: 'Sleep',
                        value: _loggedToday
                            ? '${_sleepHours % 1 == 0 ? _sleepHours.toInt() : _sleepHours} hrs'
                            : '—',
                        onTap: _openLog,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _FactorCard(
                        icon: Icons.eco_rounded,
                        iconColor: AppColors.iconHealth,
                        title: 'Stress',
                        value: _stressLabel,
                        onTap: _openLog,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _openLog,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.white,
                            ),
                          )
                        : const Icon(Icons.add_rounded),
                    label: Text(
                      _loggedToday ? 'Update Today' : 'Log Today',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.magenta,
                      foregroundColor: AppColors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _FactorCard extends StatelessWidget {
  const _FactorCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.mistPink),
          ),
          child: Column(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: iconColor == AppColors.iconHealth ||
                          iconColor == AppColors.magenta
                      ? AppColors.iconHealth
                      : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AxisLabel extends StatelessWidget {
  const _AxisLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 9.5,
        fontWeight: FontWeight.w600,
        color: AppColors.skipGrey,
      ),
    );
  }
}

class _WeekLinePainter extends CustomPainter {
  _WeekLinePainter({required this.points});

  final List<double> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final grid = Paint()
      ..color = AppColors.mistPink.withValues(alpha: 0.75)
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final dx = points.length == 1 ? 0.0 : size.width / (points.length - 1);
    Offset pointAt(int i) {
      final x = dx * i;
      final y = size.height * (1 - points[i].clamp(0.0, 1.0));
      return Offset(x, y);
    }

    final path = Path()..moveTo(pointAt(0).dx, pointAt(0).dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(pointAt(i).dx, pointAt(i).dy);
    }

    final fill = Path.from(path)
      ..lineTo(pointAt(points.length - 1).dx, size.height)
      ..lineTo(pointAt(0).dx, size.height)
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
      final p = pointAt(i);
      canvas.drawCircle(p, 5, Paint()..color = AppColors.white);
      canvas.drawCircle(p, 3.5, Paint()..color = AppColors.magenta);
    }
  }

  @override
  bool shouldRepaint(covariant _WeekLinePainter oldDelegate) =>
      oldDelegate.points != points;
}
