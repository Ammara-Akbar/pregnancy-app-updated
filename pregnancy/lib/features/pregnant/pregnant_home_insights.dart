import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_colors.dart';

/// Local daily check-in (mood / energy / sleep / symptoms) for home.
abstract final class PregnantHomeCheckInStore {
  static String _key(String dateKey) => 'pregnant_home_checkin_$dateKey';

  static Future<PregnantDailyCheckIn> load(String dateKey) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(dateKey));
    if (raw == null || raw.isEmpty) return PregnantDailyCheckIn.empty;
    try {
      final map = jsonDecode(raw);
      if (map is Map) {
        return PregnantDailyCheckIn.fromMap(Map<String, dynamic>.from(map));
      }
    } catch (_) {}
    return PregnantDailyCheckIn.empty;
  }

  static Future<void> save(String dateKey, PregnantDailyCheckIn value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(dateKey), jsonEncode(value.toMap()));
  }
}

class PregnantDailyCheckIn {
  const PregnantDailyCheckIn({
    this.mood,
    this.energy,
    this.sleep,
    this.symptomsLogged = false,
  });

  static const empty = PregnantDailyCheckIn();

  /// 0–4 scale (awful → great), null = not logged.
  final int? mood;
  final int? energy;
  final int? sleep;
  final bool symptomsLogged;

  bool get hasAny =>
      mood != null || energy != null || sleep != null || symptomsLogged;

  PregnantDailyCheckIn copyWith({
    int? mood,
    int? energy,
    int? sleep,
    bool? symptomsLogged,
    bool clearMood = false,
    bool clearEnergy = false,
    bool clearSleep = false,
  }) {
    return PregnantDailyCheckIn(
      mood: clearMood ? null : (mood ?? this.mood),
      energy: clearEnergy ? null : (energy ?? this.energy),
      sleep: clearSleep ? null : (sleep ?? this.sleep),
      symptomsLogged: symptomsLogged ?? this.symptomsLogged,
    );
  }

  Map<String, dynamic> toMap() => {
        if (mood != null) 'mood': mood,
        if (energy != null) 'energy': energy,
        if (sleep != null) 'sleep': sleep,
        'symptomsLogged': symptomsLogged,
      };

  factory PregnantDailyCheckIn.fromMap(Map<String, dynamic> map) {
    return PregnantDailyCheckIn(
      mood: (map['mood'] as num?)?.toInt(),
      energy: (map['energy'] as num?)?.toInt(),
      sleep: (map['sleep'] as num?)?.toInt(),
      symptomsLogged: map['symptomsLogged'] == true,
    );
  }
}

/// Baby size + week fact teaser.
class HomeBabyThisWeekCard extends StatelessWidget {
  const HomeBabyThisWeekCard({
    super.key,
    required this.week,
    required this.fruitName,
    required this.sizeLabel,
    required this.imageAsset,
    required this.fact,
    required this.forYou,
    required this.onOpen,
  });

  final int week;
  final String fruitName;
  final String sizeLabel;
  final String imageAsset;
  final String fact;
  final String forYou;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFFF6F0),
                Color(0xFFFFE0EC),
                Color(0xFFFFD2C2),
              ],
            ),
            border: Border.all(color: const Color(0xFFFFC2D9), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: AppColors.magenta.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.85),
                        border: Border.all(color: AppColors.ringPink),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.asset(
                        imageAsset,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.child_care_rounded,
                          color: AppColors.magenta,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Baby this week',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.magenta.withValues(alpha: 0.9),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Week $week · $fruitName',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF4A2A24),
                            ),
                          ),
                          Text(
                            sizeLabel,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF8A5A4A),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            fact,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              height: 1.35,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF6B3A2E),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.magenta,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.ringPink.withValues(alpha: 0.8),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('🫶', style: TextStyle(fontSize: 16)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              const TextSpan(
                                text: 'For you: ',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.magenta,
                                ),
                              ),
                              TextSpan(
                                text: forYou,
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.35,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF6B3A2E),
                                ),
                              ),
                            ],
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Water + vitamins progress rings.
class HomeTodayRings extends StatelessWidget {
  const HomeTodayRings({
    super.key,
    required this.waterGlasses,
    required this.waterGoal,
    required this.vitaminsTaken,
    required this.vitaminsTotal,
    required this.onOpenWater,
    required this.onAddWater,
    required this.onOpenVitamins,
  });

  final int waterGlasses;
  final int waterGoal;
  final int vitaminsTaken;
  final int vitaminsTotal;
  final VoidCallback onOpenWater;
  final VoidCallback onAddWater;
  final VoidCallback onOpenVitamins;

  @override
  Widget build(BuildContext context) {
    final waterPct =
        waterGoal <= 0 ? 0.0 : (waterGlasses / waterGoal).clamp(0.0, 1.0);
    final vitTotal = vitaminsTotal <= 0 ? 1 : vitaminsTotal;
    final vitPct = vitaminsTotal <= 0
        ? 0.0
        : (vitaminsTaken / vitTotal).clamp(0.0, 1.0);

    return Row(
      children: [
        Expanded(
          child: _RingCard(
            title: 'Water',
            subtitle: '$waterGlasses / $waterGoal glasses',
            progress: waterPct,
            color: const Color(0xFF2F8F8A),
            track: const Color(0xFFB8E8E4),
            icon: Icons.water_drop_rounded,
            onTap: onOpenWater,
            action: IconButton(
              onPressed: onAddWater,
              tooltip: 'Add a glass',
              icon: const Icon(Icons.add_circle_rounded),
              color: const Color(0xFF2F8F8A),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _RingCard(
            title: 'Vitamins',
            subtitle: vitaminsTotal == 0
                ? 'Set up prenatals'
                : '$vitaminsTaken / $vitaminsTotal taken',
            progress: vitPct,
            color: AppColors.magenta,
            track: AppColors.mistPink,
            icon: Icons.medication_rounded,
            onTap: onOpenVitamins,
          ),
        ),
      ],
    );
  }
}

class _RingCard extends StatelessWidget {
  const _RingCard({
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.color,
    required this.track,
    required this.icon,
    required this.onTap,
    this.action,
  });

  final String title;
  final String subtitle;
  final double progress;
  final Color color;
  final Color track;
  final IconData icon;
  final VoidCallback onTap;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFFD2C2)),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 52,
                height: 52,
                child: CustomPaint(
                  painter: _RingPainter(
                    progress: progress,
                    color: color,
                    track: track,
                  ),
                  child: Center(
                    child: Icon(icon, size: 20, color: color),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF4A2A24),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF8A5A4A),
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              if (action != null) action!,
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.color,
    required this.track,
  });

  final double progress;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 3;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, trackPaint);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.track != track;
}

/// Next checkup / appointment teaser with prep checklist.
class HomeNextCheckupCard extends StatelessWidget {
  const HomeNextCheckupCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.countdown,
    required this.onOpen,
    required this.prepItems,
    required this.prepDone,
    required this.onTogglePrep,
    this.empty = false,
  });

  final String title;
  final String subtitle;
  final String countdown;
  final VoidCallback onOpen;
  final List<String> prepItems;
  final Set<String> prepDone;
  final ValueChanged<String> onTogglePrep;
  final bool empty;

  @override
  Widget build(BuildContext context) {
    final doneCount = prepItems.where(prepDone.contains).length;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withValues(alpha: 0.92),
        border: Border.all(color: const Color(0xFFFFC9B0), width: 1.2),
      ),
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onOpen,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 12, 12),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFC9B0).withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.event_available_rounded,
                        color: Color(0xFFE06A45),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            empty ? 'Next appointment' : countdown,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFE06A45),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF4A2A24),
                            ),
                          ),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF8A5A4A),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFFE06A45),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (prepItems.isNotEmpty) ...[
            const Divider(height: 1, color: Color(0xFFFFE0D4)),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Prep checklist',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF4A2A24),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '$doneCount/${prepItems.length}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFE06A45),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final item in prepItems)
                    InkWell(
                      onTap: () => onTogglePrep(item),
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              prepDone.contains(item)
                                  ? Icons.check_circle_rounded
                                  : Icons.circle_outlined,
                              size: 18,
                              color: prepDone.contains(item)
                                  ? const Color(0xFF2E9E6F)
                                  : const Color(0xFFE06A45),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                item,
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.3,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF6B3A2E),
                                  decoration: prepDone.contains(item)
                                      ? TextDecoration.lineThrough
                                      : null,
                                  decorationColor: const Color(0xFF8A5A4A),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 4),
                  const Text(
                    'Not medical advice — follow your clinician’s guidance.',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF9A7A70),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
