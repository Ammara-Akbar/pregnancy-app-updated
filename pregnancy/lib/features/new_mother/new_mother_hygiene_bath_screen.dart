import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'new_mother_diaper_tracker_screen.dart';

/// Hygiene & Bath hub + Add Bath form for baby care.
class NewMotherHygieneBathScreen extends StatefulWidget {
  const NewMotherHygieneBathScreen({
    super.key,
    this.babyName = 'Baby',
    this.daysPostpartum = 14,
  });

  final String babyName;
  final int daysPostpartum;

  @override
  State<NewMotherHygieneBathScreen> createState() =>
      _NewMotherHygieneBathScreenState();
}

class _NewMotherHygieneBathScreenState
    extends State<NewMotherHygieneBathScreen> {
  static const _journeyId = 'new_mother';
  static const _toolType = 'baby_baths';

  bool _loading = true;
  List<Map<String, dynamic>> _baths = const [];
  int _diaperToday = 0;

  String get _todayKey => UserRepository.dailyTaskDateKey();

  Map<String, dynamic>? get _lastBath {
    if (_baths.isEmpty) return null;
    final sorted = [..._baths]..sort((a, b) {
        final aMs = (a['dateMs'] as num?)?.toInt() ?? 0;
        final bMs = (b['dateMs'] as num?)?.toInt() ?? 0;
        return bMs.compareTo(aMs);
      });
    return sorted.first;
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
      final results = await Future.wait([
        UserRepository.instance.getProfileToolItems(
          journeyId: _journeyId,
          toolType: _toolType,
        ),
        UserRepository.instance.getDiaperLogs(journeyId: _journeyId),
      ]);
      final baths = results[0] as List<Map<String, dynamic>>;
      final diaperData = results[1] as Map<String, dynamic>;
      final diaperEntries = ((diaperData['entries'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .where((e) => e['dateKey']?.toString() == _todayKey)
          .toList();

      if (!mounted) return;
      setState(() {
        _baths = baths;
        _diaperToday = diaperEntries.length;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String _formatWhen(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    final period = d.hour >= 12 ? 'PM' : 'AM';
    final dayLabel = day == today
        ? 'Today'
        : day == today.subtract(const Duration(days: 1))
            ? 'Yesterday'
            : '${d.day}/${d.month}/${d.year}';
    return '$dayLabel, $h:$m $period';
  }

  String get _lastBathLabel {
    final bath = _lastBath;
    if (bath == null) return 'Not logged yet';
    final ms = (bath['dateMs'] as num?)?.toInt();
    if (ms == null || ms <= 0) return 'Not logged yet';
    var at = DateTime.fromMillisecondsSinceEpoch(ms);
    final hour = (bath['hour'] as num?)?.toInt();
    final minute = (bath['minute'] as num?)?.toInt();
    if (hour != null && minute != null && at.hour == 0 && at.minute == 0) {
      at = DateTime(at.year, at.month, at.day, hour, minute);
    }
    return _formatWhen(at);
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
    if (mounted) await _load();
  }

  Future<void> _openAddBath() async {
    final saved = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(builder: (_) => const _AddBathScreen()),
    );
    if (saved == null || !mounted) return;
    final next = [saved, ..._baths];
    setState(() => _baths = next);
    try {
      await UserRepository.instance.saveProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
        items: next.take(60).toList(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bath saved'),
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
                      'Hygiene & Bath',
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
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.magenta),
                    )
                  : RefreshIndicator(
                      color: AppColors.magenta,
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(22),
                            child: AspectRatio(
                              aspectRatio: 16 / 10,
                              child: Image.asset(
                                'assets/images/new_mother_bath_hero.jpg',
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  color: AppColors.blush,
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.bathtub_outlined,
                                    size: 56,
                                    color: AppColors.magenta,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          GridView.count(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisCount: 2,
                            mainAxisSpacing: 14,
                            crossAxisSpacing: 14,
                            childAspectRatio: 1.12,
                            children: [
                              _ActionCard(
                                label: 'Bath Tracker',
                                painter: const _BathIconPainter(),
                                onTap: _openAddBath,
                              ),
                              _ActionCard(
                                label: 'Diaper Tracker',
                                painter: const _DiaperIconPainter(),
                                onTap: () => _open(
                                  const NewMotherDiaperTrackerScreen(),
                                ),
                              ),
                              _ActionCard(
                                label: 'Skin Care',
                                painter: const _SkinCareIconPainter(),
                                onTap: () => _open(
                                  _SkinCareScreen(babyName: widget.babyName),
                                ),
                              ),
                              _ActionCard(
                                label: 'Oral Care',
                                painter: const _OralCareIconPainter(),
                                onTap: () => _open(
                                  _OralCareScreen(babyName: widget.babyName),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          const Text(
                            "Today's Hygiene",
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _HygieneTile(
                            title: 'Last Bath',
                            subtitle: _lastBathLabel,
                            icon: Icons.bathtub_outlined,
                            tint: AppColors.blush,
                            iconColor: AppColors.magenta,
                            onTap: _openAddBath,
                          ),
                          const SizedBox(height: 12),
                          _HygieneTile(
                            title: 'Diaper Changes',
                            subtitle: _diaperToday <= 0
                                ? 'None today'
                                : '$_diaperToday ${_diaperToday == 1 ? 'time' : 'times'} today',
                            icon: Icons.baby_changing_station_rounded,
                            tint: const Color(0xFFEDE7F8),
                            iconColor: const Color(0xFF6B5BC4),
                            onTap: () => _open(
                              const NewMotherDiaperTrackerScreen(),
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

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.label,
    required this.painter,
    required this.onTap,
  });

  final String label;
  final CustomPainter painter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.ringPink, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF6B5BC4).withValues(alpha: 0.10),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: CustomPaint(painter: painter),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BathIconPainter extends CustomPainter {
  const _BathIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF6B5BC4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.35
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final w = size.width;
    final h = size.height;

    // Tub body
    final tub = Path()
      ..moveTo(w * 0.14, h * 0.50)
      ..lineTo(w * 0.86, h * 0.50)
      ..quadraticBezierTo(w * 0.94, h * 0.50, w * 0.92, h * 0.62)
      ..lineTo(w * 0.86, h * 0.78)
      ..quadraticBezierTo(w * 0.84, h * 0.88, w * 0.72, h * 0.88)
      ..lineTo(w * 0.28, h * 0.88)
      ..quadraticBezierTo(w * 0.16, h * 0.88, w * 0.14, h * 0.78)
      ..lineTo(w * 0.08, h * 0.62)
      ..quadraticBezierTo(w * 0.06, h * 0.50, w * 0.14, h * 0.50);
    canvas.drawPath(tub, p);

    // Feet
    canvas.drawLine(Offset(w * 0.30, h * 0.88), Offset(w * 0.30, h * 0.96), p);
    canvas.drawLine(Offset(w * 0.70, h * 0.88), Offset(w * 0.70, h * 0.96), p);

    // Shower stem + head
    canvas.drawLine(Offset(w * 0.72, h * 0.50), Offset(w * 0.72, h * 0.26), p);
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.72, h * 0.22),
        width: w * 0.22,
        height: h * 0.16,
      ),
      3.6,
      2.2,
      false,
      p,
    );

    // Water drops / bubbles
    canvas.drawCircle(Offset(w * 0.34, h * 0.38), 2.0, p);
    canvas.drawCircle(Offset(w * 0.46, h * 0.34), 2.6, p);
    canvas.drawCircle(Offset(w * 0.58, h * 0.40), 1.8, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DiaperIconPainter extends CustomPainter {
  const _DiaperIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF4EB6E0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.35
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final w = size.width;
    final h = size.height;

    final path = Path()
      ..moveTo(w * 0.16, h * 0.26)
      ..lineTo(w * 0.84, h * 0.26)
      ..quadraticBezierTo(w * 0.94, h * 0.26, w * 0.90, h * 0.42)
      ..lineTo(w * 0.78, h * 0.78)
      ..quadraticBezierTo(w * 0.74, h * 0.90, w * 0.60, h * 0.88)
      ..lineTo(w * 0.40, h * 0.88)
      ..quadraticBezierTo(w * 0.26, h * 0.90, w * 0.22, h * 0.78)
      ..lineTo(w * 0.10, h * 0.42)
      ..quadraticBezierTo(w * 0.06, h * 0.26, w * 0.16, h * 0.26)
      ..close();
    canvas.drawPath(path, p);

    // Waistband + tapes
    canvas.drawLine(Offset(w * 0.22, h * 0.40), Offset(w * 0.78, h * 0.40), p);
    canvas.drawLine(Offset(w * 0.18, h * 0.34), Offset(w * 0.10, h * 0.34), p);
    canvas.drawLine(Offset(w * 0.82, h * 0.34), Offset(w * 0.90, h * 0.34), p);
    canvas.drawLine(Offset(w * 0.34, h * 0.58), Offset(w * 0.66, h * 0.58), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SkinCareIconPainter extends CustomPainter {
  const _SkinCareIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppColors.magenta
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.35
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final w = size.width;
    final h = size.height;

    // Cap
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.38, h * 0.12, w * 0.24, h * 0.14),
        const Radius.circular(5),
      ),
      p,
    );
    // Neck
    canvas.drawLine(Offset(w * 0.40, h * 0.26), Offset(w * 0.40, h * 0.32), p);
    canvas.drawLine(Offset(w * 0.60, h * 0.26), Offset(w * 0.60, h * 0.32), p);
    // Tube body
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.30, h * 0.32, w * 0.40, h * 0.56),
        const Radius.circular(10),
      ),
      p,
    );
    // Label line
    canvas.drawLine(Offset(w * 0.38, h * 0.52), Offset(w * 0.62, h * 0.52), p);
    canvas.drawLine(Offset(w * 0.42, h * 0.60), Offset(w * 0.58, h * 0.60), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _OralCareIconPainter extends CustomPainter {
  const _OralCareIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF8B6BC4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.35
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final w = size.width;
    final h = size.height;

    final tooth = Path()
      ..moveTo(w * 0.26, h * 0.32)
      ..quadraticBezierTo(w * 0.26, h * 0.14, w * 0.42, h * 0.14)
      ..lineTo(w * 0.58, h * 0.14)
      ..quadraticBezierTo(w * 0.74, h * 0.14, w * 0.74, h * 0.32)
      ..lineTo(w * 0.74, h * 0.56)
      ..quadraticBezierTo(w * 0.74, h * 0.78, w * 0.60, h * 0.90)
      ..quadraticBezierTo(w * 0.50, h * 0.74, w * 0.40, h * 0.90)
      ..quadraticBezierTo(w * 0.26, h * 0.78, w * 0.26, h * 0.56)
      ..close();
    canvas.drawPath(tooth, p);

    // Shine
    canvas.drawArc(
      Rect.fromLTWH(w * 0.34, h * 0.28, w * 0.16, h * 0.16),
      3.6,
      1.4,
      false,
      p,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HygieneTile extends StatelessWidget {
  const _HygieneTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tint,
    required this.iconColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color tint;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF6B5BC4).withValues(alpha: 0.08),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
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

// ─── Add Bath ───────────────────────────────────────────────────────────────

class _AddBathScreen extends StatefulWidget {
  const _AddBathScreen();

  @override
  State<_AddBathScreen> createState() => _AddBathScreenState();
}

class _AddBathScreenState extends State<_AddBathScreen> {
  late DateTime _at;
  String _bathType = 'regular'; // regular | sponge
  final Set<String> _skinCare = {'moisturizer'};
  final _notesCtrl = TextEditingController();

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

  String _whenLabel() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(_at.year, _at.month, _at.day);
    final h = _at.hour % 12 == 0 ? 12 : _at.hour % 12;
    final m = _at.minute.toString().padLeft(2, '0');
    final period = _at.hour >= 12 ? 'PM' : 'AM';
    final dayLabel = day == today
        ? 'Today'
        : day == today.subtract(const Duration(days: 1))
            ? 'Yesterday'
            : '${_at.day}/${_at.month}';
    return '$dayLabel, $h:$m $period';
  }

  Future<void> _pickWhen() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _at,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.magenta,
              onPrimary: Colors.white,
              surface: Colors.white,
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
      initialTime: TimeOfDay.fromDateTime(_at),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.magenta,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (time == null || !mounted) return;
    setState(() {
      _at = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  void _toggleSkin(String id) {
    setState(() {
      if (_skinCare.contains(id)) {
        _skinCare.remove(id);
      } else {
        _skinCare.add(id);
      }
    });
  }

  void _save() {
    Navigator.of(context).pop(<String, dynamic>{
      'id': 'bath_${_at.millisecondsSinceEpoch}',
      'title': _bathType == 'sponge' ? 'Sponge Bath' : 'Regular Bath',
      'note': _notesCtrl.text.trim(),
      'done': true,
      'dateMs': _at.millisecondsSinceEpoch,
      'hour': _at.hour,
      'minute': _at.minute,
      'bathType': _bathType,
      'skinCare': _skinCare.toList(),
      'dateKey': UserRepository.dailyTaskDateKey(_at),
      'kind': 'baby_bath',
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
                      'Add Bath',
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
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.ringPink),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.bathtub_outlined,
                          color: AppColors.magenta,
                          size: 28,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Log a bath',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textDark,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Track type, skin care, and notes in one place.',
                                style: TextStyle(
                                  fontSize: 12.5,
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
                  const SizedBox(height: 18),
                  const _FieldLabel('Date & Time'),
                  const SizedBox(height: 8),
                  Material(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      onTap: _pickWhen,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.ringPink),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.blush,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.calendar_month_rounded,
                                color: AppColors.magenta,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _whenLabel(),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: AppColors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const _FieldLabel('Bath Type'),
                  const SizedBox(height: 8),
                  _RadioCard(
                    label: 'Regular Bath',
                    subtitle: 'Full tub bath with warm water',
                    icon: Icons.bathtub_outlined,
                    selected: _bathType == 'regular',
                    onTap: () => setState(() => _bathType = 'regular'),
                  ),
                  const SizedBox(height: 10),
                  _RadioCard(
                    label: 'Sponge Bath',
                    subtitle: 'Gentle wipe-down with a soft cloth',
                    icon: Icons.water_drop_outlined,
                    selected: _bathType == 'sponge',
                    onTap: () => setState(() => _bathType = 'sponge'),
                  ),
                  const SizedBox(height: 18),
                  const _FieldLabel('Skin Care (optional)'),
                  const SizedBox(height: 8),
                  _CheckCard(
                    label: 'Moisturizer / Oil',
                    checked: _skinCare.contains('moisturizer'),
                    onTap: () => _toggleSkin('moisturizer'),
                  ),
                  const SizedBox(height: 10),
                  _CheckCard(
                    label: 'Rash Cream',
                    checked: _skinCare.contains('rash'),
                    onTap: () => _toggleSkin('rash'),
                  ),
                  const SizedBox(height: 10),
                  _CheckCard(
                    label: 'Other',
                    checked: _skinCare.contains('other'),
                    onTap: () => _toggleSkin('other'),
                  ),
                  const SizedBox(height: 18),
                  const _FieldLabel('Notes (optional)'),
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
                        hintText: 'e.g., skin looks good',
                        hintStyle: TextStyle(
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textDark,
                        height: 1.35,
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

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w800,
        color: AppColors.textDark,
      ),
    );
  }
}

class _RadioCard extends StatelessWidget {
  const _RadioCard({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.blush : AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.magenta : AppColors.ringPink,
              width: selected ? 1.6 : 1.1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: selected ? AppColors.white : AppColors.blush,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: selected ? AppColors.magenta : AppColors.textMuted,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? AppColors.magenta : AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckCard extends StatelessWidget {
  const _CheckCard({
    required this.label,
    required this.checked,
    required this.onTap,
  });

  final String label;
  final bool checked;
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.ringPink),
          ),
          child: Row(
            children: [
              Icon(
                checked
                    ? Icons.check_box_rounded
                    : Icons.check_box_outline_blank_rounded,
                color: checked ? AppColors.magenta : AppColors.textMuted,
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Skin / Oral care ───────────────────────────────────────────────────────

class _SkinCareScreen extends StatelessWidget {
  const _SkinCareScreen({required this.babyName});

  final String babyName;

  @override
  Widget build(BuildContext context) {
    final tips = [
      'Pat dry gently after baths — especially skin folds.',
      'Use a thin layer of fragrance-free moisturizer if skin looks dry.',
      'For diaper rash, clean, air-dry, and apply barrier cream.',
      'Call your doctor if redness spreads, blisters, or fever appear.',
    ];
    return _CareTipsScaffold(
      title: 'Skin Care',
      babyName: babyName,
      icon: Icons.spa_outlined,
      tips: tips,
    );
  }
}

class _OralCareScreen extends StatelessWidget {
  const _OralCareScreen({required this.babyName});

  final String babyName;

  @override
  Widget build(BuildContext context) {
    final tips = [
      'Wipe gums gently with a clean soft cloth after feeds.',
      'Once teeth appear, use a soft infant brush with a rice-grain of toothpaste (fluoride as advised).',
      'Avoid putting baby to bed with a bottle of milk or juice.',
      'Ask your pediatrician about the first dental visit around the first birthday.',
    ];
    return _CareTipsScaffold(
      title: 'Oral Care',
      babyName: babyName,
      icon: Icons.sentiment_satisfied_alt_outlined,
      tips: tips,
    );
  }
}

class _CareTipsScaffold extends StatelessWidget {
  const _CareTipsScaffold({
    required this.title,
    required this.babyName,
    required this.icon,
    required this.tips,
  });

  final String title;
  final String babyName;
  final IconData icon;
  final List<String> tips;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      appBar: AppBar(
        backgroundColor: AppColors.softPink,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: AppColors.textDark,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Text(
            'Gentle tips for $babyName',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 12),
          for (final tip in tips)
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
                  Icon(icon, color: AppColors.magenta),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      tip,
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
      ),
    );
  }
}
