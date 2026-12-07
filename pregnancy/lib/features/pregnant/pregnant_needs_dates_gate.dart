import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import 'pregnant_update_pregnancy_date_sheet.dart';

/// Flo-style empty state used when a pregnancy tool needs last period / due date.
class PregnantNeedsDatesBody extends StatefulWidget {
  const PregnantNeedsDatesBody({
    super.key,
    required this.onAddDates,
    this.title = 'Log your last period',
    this.message =
        'This tool uses your pregnancy week. Add your date to unlock it.',
  });

  final VoidCallback onAddDates;
  final String title;
  final String message;

  static const magenta = Color(0xFFC24D7F);
  static const coral = Color(0xFFE06A45);
  static const ink = Color(0xFF4A2A24);
  static const muted = Color(0xFF8A6A62);
  static const white = Colors.white;
  static const soft = Color(0xFFFFF0E8);
  static const peach = Color(0xFFFFE8DC);

  @override
  State<PregnantNeedsDatesBody> createState() => _PregnantNeedsDatesBodyState();
}

class _PregnantNeedsDatesBodyState extends State<PregnantNeedsDatesBody>
    with TickerProviderStateMixin {
  late final AnimationController _pulse;
  late final AnimationController _orbit;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _orbit = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _pulse.dispose();
    _orbit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFE8DC),
            Color(0xFFFFF5F0),
            Color(0xFFFFF9F5),
          ],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 12, 28, 28),
          child: Column(
            children: [
              const Spacer(flex: 2),
              AnimatedBuilder(
                animation: Listenable.merge([_pulse, _orbit]),
                builder: (context, _) {
                  final breathe = Curves.easeInOut.transform(_pulse.value);
                  final scale = 0.94 + (breathe * 0.06);
                  return SizedBox(
                    width: 220,
                    height: 220,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Transform.scale(
                          scale: 1.05 + breathe * 0.08,
                          child: Container(
                            width: 220,
                            height: 220,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: PregnantNeedsDatesBody.coral
                                  .withValues(alpha: 0.06 + breathe * 0.04),
                            ),
                          ),
                        ),
                        Transform.rotate(
                          angle: _orbit.value * math.pi * 2,
                          child: CustomPaint(
                            size: const Size(200, 200),
                            painter: _OrbitRingPainter(
                              progress: breathe,
                            ),
                          ),
                        ),
                        Transform.scale(
                          scale: scale,
                          child: Container(
                            width: 132,
                            height: 132,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFFFFF8F4),
                                  Color(0xFFFFE0EC),
                                  Color(0xFFFFD2C2),
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: PregnantNeedsDatesBody.magenta
                                      .withValues(alpha: 0.18),
                                  blurRadius: 28,
                                  offset: const Offset(0, 12),
                                ),
                              ],
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.9),
                                width: 3,
                              ),
                            ),
                            child: const Icon(
                              Icons.calendar_month_rounded,
                              size: 46,
                              color: PregnantNeedsDatesBody.coral,
                            ),
                          ),
                        ),
                        Positioned(
                          right: 28,
                          top: 34,
                          child: Transform.translate(
                            offset: Offset(0, -4 + breathe * 8),
                            child: Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: PregnantNeedsDatesBody.magenta
                                    .withValues(alpha: 0.85),
                                boxShadow: [
                                  BoxShadow(
                                    color: PregnantNeedsDatesBody.magenta
                                        .withValues(alpha: 0.35),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 36,
                          bottom: 42,
                          child: Transform.translate(
                            offset: Offset(0, 3 - breathe * 6),
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: PregnantNeedsDatesBody.coral
                                    .withValues(alpha: 0.75),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 28),
              Text(
                widget.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: PregnantNeedsDatesBody.ink,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                  color: PregnantNeedsDatesBody.muted,
                ),
              ),
              const Spacer(flex: 3),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: widget.onAddDates,
                  style: FilledButton.styleFrom(
                    backgroundColor: PregnantNeedsDatesBody.magenta,
                    foregroundColor: PregnantNeedsDatesBody.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Add date',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrbitRingPainter extends CustomPainter {
  _OrbitRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;

    final track = Paint()
      ..color = const Color(0xFFFFD2C2).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    canvas.drawCircle(center, radius, track);

    final arc = Paint()
      ..shader = SweepGradient(
        colors: [
          const Color(0xFFC24D7F).withValues(alpha: 0.05),
          const Color(0xFFC24D7F),
          const Color(0xFFE06A45),
          const Color(0xFFE06A45).withValues(alpha: 0.05),
        ],
        stops: const [0.0, 0.35, 0.55, 1.0],
        transform: GradientRotation(-math.pi / 2 + progress * math.pi),
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 1.35,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _OrbitRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Wraps a tool screen body: shows [child] only after pregnancy dates exist.
class PregnantDatesGate extends StatelessWidget {
  const PregnantDatesGate({
    super.key,
    required this.child,
    this.message =
        'This tool uses your pregnancy week. Add your date to unlock it.',
    this.onDatesAdded,
  });

  final Widget child;
  final String message;
  final VoidCallback? onDatesAdded;

  bool get _hasDates => UserPreferences.instance.hasPregnancyDates;

  Future<void> _addDates(BuildContext context) async {
    await showUpdatePregnancyDateSheet(context);
    onDatesAdded?.call();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: UserPreferences.instance,
      builder: (context, _) {
        if (!_hasDates) {
          return PregnantNeedsDatesBody(
            onAddDates: () => _addDates(context),
            message: message,
          );
        }
        return child;
      },
    );
  }
}
