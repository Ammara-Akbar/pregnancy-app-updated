import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'pregnant_fetus_stages.dart';

/// Flo-inspired view: animated womb background + separately animated fetus cutout.
class PregnantFetusView extends StatefulWidget {
  const PregnantFetusView({
    super.key,
    required this.gestationalDay,
    this.imageAsset,
    this.labelOverride,
    this.height = 280,
    this.showLabel = true,
    this.showBlurb = false,
    this.onInfoTap,
    this.infoIcon = Icons.info_outline_rounded,
    this.compact = false,
    this.borderRadius,
    this.topContentInset = 0,
    this.bottomContentInset = 0,
    this.fadeBottom = false,
    this.wombTop,
    this.wombMid,
    this.wombDeep,
  });

  final int gestationalDay;

  /// When set, this cutout floats in the womb instead of a pregnancy stage.
  final String? imageAsset;

  /// When set, replaces the gestational age caption.
  final String? labelOverride;
  final double height;
  final bool showLabel;
  final bool showBlurb;
  final VoidCallback? onInfoTap;
  final IconData infoIcon;
  final bool compact;

  /// Defaults to a soft card radius; use zero / bottom-only for full-bleed heroes.
  final BorderRadius? borderRadius;

  /// Extra top padding so overlays (menu / day strip) don’t cover the fetus.
  final double topContentInset;

  /// Extra bottom padding so overlays (due chips) don’t cover the label.
  final double bottomContentInset;

  /// Soft fade at the bottom edge to blend into the next section.
  final bool fadeBottom;

  /// Optional week-tinted womb atmosphere (defaults to classic peach).
  final Color? wombTop;
  final Color? wombMid;
  final Color? wombDeep;

  @override
  State<PregnantFetusView> createState() => _PregnantFetusViewState();
}

class _PregnantFetusViewState extends State<PregnantFetusView>
    with TickerProviderStateMixin {
  /// Slow ambient motion for the womb background only.
  late final AnimationController _bgCtrl;

  /// Independent float / breathe for the fetus subject only.
  late final AnimationController _fetusCtrl;

  @override
  void initState() {
    super.initState();
    _bgCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 9000),
    )..repeat();
    _fetusCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    _fetusCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stage = widget.imageAsset == null
        ? PregnantFetusStages.forDay(widget.gestationalDay)
        : null;
    final label = widget.labelOverride ??
        PregnantFetusStages.ageLabel(widget.gestationalDay);
    final asset = widget.imageAsset ?? stage!.asset;
    final switchKey = widget.imageAsset ?? stage!.id;
    final imageSize = widget.compact ? 128.0 : 176.0;
    final radius = widget.borderRadius ??
        BorderRadius.circular(widget.compact ? 22 : 28);
    final wombTop = widget.wombTop ?? const Color(0xFFFFE8DC);
    final wombMid = widget.wombMid ?? const Color(0xFFFFD2C2);
    final wombDeep = widget.wombDeep ?? const Color(0xFFF5B8A8);

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Layer 1 — animated background (no image baked in)
            AnimatedBuilder(
              animation: _bgCtrl,
              builder: (context, _) {
                return CustomPaint(
                  painter: _WombBackgroundPainter(
                    t: _bgCtrl.value,
                    top: wombTop,
                    mid: wombMid,
                    deep: wombDeep,
                  ),
                  child: const SizedBox.expand(),
                );
              },
            ),
            // Soft depth haze drifting separately from fetus
            AnimatedBuilder(
              animation: _bgCtrl,
              builder: (context, _) {
                return CustomPaint(
                  painter: _MistParticlesPainter(t: _bgCtrl.value),
                  child: const SizedBox.expand(),
                );
              },
            ),
            // Layer 2 — fetus only (own animation timeline)
            Positioned.fill(
              top: widget.topContentInset,
              bottom: widget.bottomContentInset +
                  (widget.showBlurb
                      ? 56
                      : (widget.showLabel ? 40 : 8)),
              child: Center(
                child: AnimatedBuilder(
                  animation: _fetusCtrl,
                  builder: (context, child) {
                    final float =
                        Curves.easeInOut.transform(_fetusCtrl.value);
                    final dy = (float - 0.5) * (widget.compact ? 10 : 16);
                    final scale = 0.96 + (float * 0.06);
                    final rotate = (float - 0.5) * 0.05;
                    return Transform.translate(
                      offset: Offset(math.sin(float * math.pi) * 3, dy),
                      child: Transform.rotate(
                        angle: rotate,
                        child: Transform.scale(scale: scale, child: child),
                      ),
                    );
                  },
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 560),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, anim) {
                      return FadeTransition(
                        opacity: anim,
                        child: ScaleTransition(
                          scale:
                              Tween<double>(begin: 0.9, end: 1).animate(anim),
                          child: child,
                        ),
                      );
                    },
                    child: _FetusCutoutImage(
                      key: ValueKey(switchKey),
                      asset: asset,
                      size: imageSize,
                    ),
                  ),
                ),
              ),
            ),
            if (widget.showLabel)
              Positioned(
                left: 16,
                right: 16,
                bottom: widget.bottomContentInset +
                    (widget.showBlurb ? 48 : 14),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: widget.onInfoTap,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              label,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: widget.compact ? 16 : 20,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF6B3A2E),
                              ),
                            ),
                          ),
                          if (widget.onInfoTap != null) ...[
                            const SizedBox(width: 6),
                            Icon(
                              widget.infoIcon,
                              size: 18,
                              color: const Color(0xFF8A5A4A),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (widget.showBlurb && stage != null)
              Positioned(
                left: 20,
                right: 20,
                bottom: widget.bottomContentInset + 12,
                child: Text(
                  stage.blurb,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.3,
                    color: Color(0xFF8A5A4A),
                  ),
                ),
              ),
            if (widget.fadeBottom)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 110,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          wombDeep.withValues(alpha: 0),
                          wombDeep.withValues(alpha: 0.4),
                          wombDeep,
                        ],
                        stops: const [0.0, 0.45, 1.0],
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

/// Renders fetus art and softens leftover baked plate edges if present.
class _FetusCutoutImage extends StatelessWidget {
  const _FetusCutoutImage({
    super.key,
    required this.asset,
    required this.size,
  });

  final String asset;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Soft under-glow so cutout reads as floating in fluid
          Container(
            width: size * 0.72,
            height: size * 0.72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFFF6F0).withValues(alpha: 0.55),
                  blurRadius: 36,
                  spreadRadius: 8,
                ),
              ],
            ),
          ),
          Image.asset(
            asset,
            width: size,
            height: size,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
            errorBuilder: (_, __, ___) => Icon(
              Icons.child_care_rounded,
              size: size * 0.45,
              color: AppColors.magenta,
            ),
          ),
        ],
      ),
    );
  }
}

/// Flo-like peach womb atmosphere — animated independently of the fetus.
class _WombBackgroundPainter extends CustomPainter {
  _WombBackgroundPainter({
    required this.t,
    required this.top,
    required this.mid,
    required this.deep,
  });

  final double t;
  final Color top;
  final Color mid;
  final Color deep;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Breathing base gradient
    final shift = math.sin(t * math.pi * 2) * 0.08;
    final base = Paint()
      ..shader = ui.Gradient.linear(
        Offset(size.width * (0.15 + shift), 0),
        Offset(size.width * (0.85 - shift), size.height),
        [
          top,
          mid,
          deep,
          // Match home body top so the hero→content join doesn’t hard-cut.
          deep,
        ],
        const [0.0, 0.35, 0.7, 1.0],
      );
    canvas.drawRect(rect, base);

    // Slow drifting light pool (center)
    final pulse = 0.55 + math.sin(t * math.pi * 2) * 0.08;
    final light = Paint()
      ..shader = ui.Gradient.radial(
        Offset(
          size.width * (0.5 + math.sin(t * math.pi * 2) * 0.04),
          size.height * (0.42 + math.cos(t * math.pi * 2) * 0.03),
        ),
        size.shortestSide * pulse,
        [
          Colors.white.withValues(alpha: 0.55),
          Color.lerp(top, Colors.white, 0.35)!.withValues(alpha: 0.22),
          Colors.transparent,
        ],
        const [0.0, 0.45, 1.0],
      );
    canvas.drawRect(rect, light);

    // Secondary warm bloom (bottom-right drift)
    final bloom = Paint()
      ..shader = ui.Gradient.radial(
        Offset(
          size.width * (0.78 + math.cos(t * math.pi * 2) * 0.05),
          size.height * (0.78 + math.sin(t * math.pi * 2) * 0.04),
        ),
        size.shortestSide * 0.55,
        [
          Color.lerp(deep, const Color(0xFFFFB39A), 0.45)!
              .withValues(alpha: 0.35),
          Colors.transparent,
        ],
      );
    canvas.drawRect(rect, bloom);

    // Soft vignette for depth (kept off the bottom edge to avoid a hard band)
    final vignette = Paint()
      ..shader = ui.Gradient.radial(
        Offset(size.width / 2, size.height * 0.38),
        size.longestSide * 0.68,
        [
          Colors.transparent,
          Color.lerp(deep, const Color(0xFFC47868), 0.5)!
              .withValues(alpha: 0.12),
        ],
        const [0.5, 1.0],
      );
    canvas.drawRect(rect, vignette);

    // Bottom wash → same peach as the scroll body under the hero
    final bottomWash = Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, size.height * 0.72),
        Offset(0, size.height),
        [
          deep.withValues(alpha: 0),
          deep.withValues(alpha: 0.65),
          deep,
        ],
        const [0.0, 0.55, 1.0],
      );
    canvas.drawRect(rect, bottomWash);
  }

  @override
  bool shouldRepaint(covariant _WombBackgroundPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.top != top ||
      oldDelegate.mid != mid ||
      oldDelegate.deep != deep;
}

/// Floating mist / particle haze — separate from fetus float.
class _MistParticlesPainter extends CustomPainter {
  _MistParticlesPainter({required this.t});

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(7);
    for (var i = 0; i < 18; i++) {
      final seedX = rnd.nextDouble();
      final seedY = rnd.nextDouble();
      final speed = 0.15 + rnd.nextDouble() * 0.35;
      final x = size.width * ((seedX + t * speed) % 1.0);
      final y = size.height *
          ((seedY + math.sin((t + seedX) * math.pi * 2) * 0.04) % 1.0);
      final r = 2.0 + rnd.nextDouble() * 5.5;
      final alpha = 0.08 + rnd.nextDouble() * 0.16;
      final paint = Paint()
        ..color = Colors.white.withValues(alpha: alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
      canvas.drawCircle(Offset(x, y), r, paint);
    }

    // Larger soft orbs
    for (var i = 0; i < 4; i++) {
      final phase = t * math.pi * 2 + i * 1.4;
      final x = size.width * (0.2 + i * 0.2) + math.cos(phase) * 18;
      final y = size.height * (0.3 + (i % 2) * 0.25) + math.sin(phase) * 14;
      final paint = Paint()
        ..color = Colors.white.withValues(alpha: 0.07)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
      canvas.drawCircle(Offset(x, y), 22 + i * 4.0, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _MistParticlesPainter oldDelegate) =>
      oldDelegate.t != t;
}

/// Horizontal day scrubber (Flo calendar strip vibe) for browsing growth days.
class PregnantDayStrip extends StatelessWidget {
  const PregnantDayStrip({
    super.key,
    required this.selectedDay,
    required this.onSelect,
    this.anchorDay,
    this.span = 7,
    this.minDay = PregnantFetusStages.minDay,
    this.maxDay = PregnantFetusStages.maxDay,
  });

  final int selectedDay;
  final ValueChanged<int> onSelect;
  final int? anchorDay;
  final int span;
  final int minDay;
  final int maxDay;

  @override
  Widget build(BuildContext context) {
    // Keep the strip centered on the selected day so tapping edges walks growth.
    final center = selectedDay.clamp(minDay, maxDay);
    final today = (anchorDay ?? selectedDay).clamp(minDay, maxDay);
    final half = span ~/ 2;
    final start = (center - half).clamp(minDay, maxDay);

    return SizedBox(
      height: 72,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: span,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final day = (start + index).clamp(minDay, maxDay);
          final selected = day == selectedDay;
          final isToday = day == today;
          final weeks = day ~/ 7;
          final dow = day % 7;
          return GestureDetector(
            onTap: () => onSelect(day),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: selected ? 56 : 48,
              decoration: BoxDecoration(
                color: selected ? AppColors.white : Colors.transparent,
                shape: BoxShape.circle,
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    isToday ? 'TODAY' : 'W$weeks',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: selected
                          ? AppColors.textDark
                          : AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '+$dow',
                    style: TextStyle(
                      fontSize: selected ? 16 : 14,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF6B3A2E),
                    ),
                  ),
                  if (selected)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      width: 5,
                      height: 5,
                      decoration: const BoxDecoration(
                        color: AppColors.magenta,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Full-bleed animated preview used when swiping growth days.
class PregnantFetusPager extends StatelessWidget {
  const PregnantFetusPager({
    super.key,
    required this.day,
    required this.onDayChanged,
    this.height = 320,
  });

  final int day;
  final ValueChanged<int> onDayChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onHorizontalDragEnd: (details) {
        final v = details.primaryVelocity ?? 0;
        if (v < -200) {
          onDayChanged(
            (day + 1).clamp(
              PregnantFetusStages.minDay,
              PregnantFetusStages.maxDay,
            ),
          );
        } else if (v > 200) {
          onDayChanged(
            (day - 1).clamp(
              PregnantFetusStages.minDay,
              PregnantFetusStages.maxDay,
            ),
          );
        }
      },
      child: PregnantFetusView(
        gestationalDay: day,
        height: height,
        showLabel: true,
        showBlurb: true,
      ),
    );
  }
}
