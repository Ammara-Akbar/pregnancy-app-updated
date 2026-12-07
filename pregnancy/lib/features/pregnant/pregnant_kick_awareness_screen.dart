import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import 'pregnant_kick_counter_screen.dart';

abstract final class _Aw {
  static const bg = Color(0xFFFFF9F5);
  static const peach = Color(0xFFFFE8DC);
  static const line = Color(0xFFFFD2C2);
  static const ink = Color(0xFF4A2A24);
  static const muted = Color(0xFF8A6A62);
  static const magenta = Color(0xFFC24D7F);
  static const coral = Color(0xFFE06A45);
  static const teal = Color(0xFF2F8F8A);
  static const white = Colors.white;
}

class _Stage {
  const _Stage({
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.whatToExpect,
    required this.whatHelps,
    required this.showCounter,
  });

  final String badge;
  final String title;
  final String subtitle;
  final String whatToExpect;
  final List<(IconData, String, String)> whatHelps;
  final bool showCounter;
}

_Stage _stageFor(int weeks) {
  final w = weeks.clamp(1, 42);
  if (w < 16) {
    return const _Stage(
      badge: 'Weeks 1–15',
      title: 'Too early for clear kicks',
      subtitle: 'Be gentle with yourself — feeling nothing yet is normal.',
      whatToExpect:
          'Most women do not feel definite movements this early. Your baby is '
          'still small, and the uterus has lots of space. Focus on rest, '
          'hydration, and prenatal care — not counting.',
      whatHelps: [
        (
          Icons.spa_outlined,
          'Notice comfort, not kicks',
          'Soft flutters can wait. Track energy, nausea, and how you feel overall.',
        ),
        (
          Icons.restaurant_outlined,
          'Eat regularly',
          'Small meals help you feel steadier while baby grows.',
        ),
        (
          Icons.phone_in_talk_outlined,
          'When to call',
          'Call for bleeding, severe pain, fever, or dizziness — not for “no kicks” yet.',
        ),
      ],
      showCounter: false,
    );
  }
  if (w < 24) {
    return const _Stage(
      badge: 'Weeks 16–23',
      title: 'First flutters may begin',
      subtitle: 'Gentle pops, bubbles, or soft taps — not strong kicks yet.',
      whatToExpect:
          'Many women feel early movements between weeks 16 and 24. First-time '
          'moms often notice later than second-time moms. Movements can come '
          'and go. Learning the feeling matters more than counting right now.',
      whatHelps: [
        (
          Icons.nightlight_outlined,
          'Try a quiet evening',
          'After a snack, sit or lie on your left side and place a hand on your belly.',
        ),
        (
          Icons.touch_app_outlined,
          'What it may feel like',
          'Gas-like bubbles, a soft flutter, a tiny poke, or a rolling swirl.',
        ),
        (
          Icons.calendar_month_outlined,
          'Patterns come later',
          'Some days feel quieter. That is common while the pattern is still forming.',
        ),
      ],
      showCounter: false,
    );
  }
  if (w < 28) {
    return const _Stage(
      badge: 'Weeks 24–27',
      title: 'Movements get clearer',
      subtitle: 'A good time to learn when baby is usually active.',
      whatToExpect:
          'Kicks, rolls, and jabs often feel stronger now. Notice whether baby '
          'is livelier after meals or in the evening. That personal rhythm '
          'will help you spot changes later.',
      whatHelps: [
        (
          Icons.schedule_rounded,
          "Note your baby's busy hours",
          'Many babies are most active at night. Write down what feels usual for you.',
        ),
        (
          Icons.accessibility_new_rounded,
          'All movement counts',
          'Rolls, stretches, swishes, and jabs matter — not only sharp kicks.',
        ),
        (
          Icons.chat_bubble_outline_rounded,
          'Ask your clinician',
          'Ask when they want you to start daily kick checks for your pregnancy.',
        ),
      ],
      showCounter: true,
    );
  }
  return const _Stage(
    badge: 'Week 28+',
    title: 'Know today’s pattern',
    subtitle: 'Daily awareness helps you notice changes quickly.',
    whatToExpect:
        'From around week 28, check movements every day when baby is usually '
        'active. Aim for about 10 movements. Most babies reach that well '
        'within 2 hours. Trust your sense of “usual” — you know your baby best.',
    whatHelps: [
      (
        Icons.restaurant_rounded,
        'Count after a snack or meal',
        'A quiet room, left side, and a little food often help baby wake up.',
      ),
      (
        Icons.timer_outlined,
        'Use the kick counter',
        'Tap once for each movement. Save sessions so you can share history with your doctor.',
      ),
      (
        Icons.health_and_safety_outlined,
        'Same-day care if worried',
        'If movements feel fewer than usual, call your care team the same day — do not wait.',
      ),
    ],
    showCounter: true,
  );
}

class PregnantKickAwarenessScreen extends StatelessWidget {
  const PregnantKickAwarenessScreen({
    super.key,
    this.weeksPregnant,
  });

  final int? weeksPregnant;

  int get _weeks {
    if (weeksPregnant != null) return weeksPregnant!.clamp(1, 42);
    try {
      return UserPreferences.instance.weeksPregnant.clamp(1, 42);
    } catch (_) {
      return 20;
    }
  }

  @override
  Widget build(BuildContext context) {
    final weeks = _weeks;
    final stage = _stageFor(weeks);

    return Scaffold(
      backgroundColor: _Aw.bg,
      appBar: AppBar(
        backgroundColor: _Aw.bg,
        elevation: 0,
        foregroundColor: _Aw.ink,
        title: const Text(
          'Baby movements',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        centerTitle: true,
      ),
      bottomNavigationBar: stage.showCounter
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const PregnantKickCounterScreen(),
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                    backgroundColor: _Aw.magenta,
                    foregroundColor: _Aw.white,
                    minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                  icon: const Icon(Icons.touch_app_rounded),
                label: const Text(
                    'Start kick counter',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
              ),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          _Hero(
            weeks: weeks,
            badge: stage.badge,
            title: stage.title,
            subtitle: stage.subtitle,
          ),
          const SizedBox(height: 18),
          const _Heading('What to expect now'),
          const SizedBox(height: 8),
          _SoftCard(child: Text(stage.whatToExpect, style: _bodyStyle)),
          const SizedBox(height: 18),
          const _Heading('What helps'),
          const SizedBox(height: 8),
          for (final item in stage.whatHelps) ...[
            _HelpTile(
              icon: item.$1,
              title: item.$2,
              body: item.$3,
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 10),
          const _Heading('What counts as a movement'),
          const SizedBox(height: 8),
          const _ChipWrap(
            items: [
              'Kick',
              'Roll',
              'Jab',
              'Flutter',
              'Stretch',
              'Swish',
            ],
          ),
          const SizedBox(height: 8),
          const _SoftCard(
            child: Text(
              'Hiccups can feel rhythmic but usually do not count toward '
              'kick checks. Strong rolls and jabs do.',
              style: _bodyStyle,
            ),
          ),
          if (stage.showCounter) ...[
            const SizedBox(height: 18),
            const _Heading('Simple way to check'),
            const SizedBox(height: 8),
            const _StepRow(
              steps: [
                ('1', 'Quiet time', 'After food or in the evening'),
                ('2', 'Get comfy', 'Left side or feet up'),
                ('3', 'Count to 10', 'Tap each real movement'),
              ],
            ),
          ],
          const SizedBox(height: 18),
          const _Heading('Call your doctor same day if'),
          const SizedBox(height: 8),
          const _AlertCard(
            lines: [
              'Baby feels much quieter than your usual pattern',
              'You cannot feel 10 movements in about 2 hours after resting and a snack',
              'You feel worried — trust your instincts',
            ],
          ),
          const SizedBox(height: 14),
          const _SoftCard(
            child: Text(
              'This guide supports awareness. It does not replace advice from '
              'your midwife, nurse, or doctor.',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                fontWeight: FontWeight.w500,
                color: _Aw.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const _bodyStyle = TextStyle(
  fontSize: 14,
  height: 1.45,
  fontWeight: FontWeight.w500,
  color: _Aw.ink,
);

class _Hero extends StatelessWidget {
  const _Hero({
    required this.weeks,
    required this.badge,
    required this.title,
    required this.subtitle,
  });

  final int weeks;
  final String badge;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_Aw.peach, Color(0xFFFFD2C2)],
        ),
        border: Border.all(color: _Aw.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Image.asset(
              'assets/images/kick_awareness_hero.png',
              fit: BoxFit.cover,
              width: double.infinity,
              errorBuilder: (_, _, _) => Image.asset(
                'assets/images/home_kick_awareness.png',
              fit: BoxFit.cover,
                width: double.infinity,
                errorBuilder: (_, _, _) => Container(
                  color: _Aw.peach,
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.child_care_rounded,
                    size: 56,
                    color: _Aw.magenta,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _Aw.white.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        'Week $weeks',
                        style: const TextStyle(
                          fontSize: 12,
              fontWeight: FontWeight.w800,
                          color: _Aw.magenta,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        badge,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _Aw.muted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    height: 1.2,
                    color: _Aw.ink,
            ),
          ),
          const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13.5,
              height: 1.4,
                    fontWeight: FontWeight.w500,
                    color: _Aw.muted,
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

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: _Aw.ink,
      ),
    );
  }
}

class _SoftCard extends StatelessWidget {
  const _SoftCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _Aw.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _Aw.line),
      ),
      child: child,
    );
  }
}

class _HelpTile extends StatelessWidget {
  const _HelpTile({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _Aw.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _Aw.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _Aw.peach,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: _Aw.magenta, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _Aw.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                    color: _Aw.muted,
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

class _ChipWrap extends StatelessWidget {
  const _ChipWrap({required this.items});
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final item in items)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: _Aw.peach,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: _Aw.line),
            ),
            child: Text(
              item,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _Aw.ink,
              ),
            ),
          ),
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.steps});
  final List<(String, String, String)> steps;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _Aw.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _Aw.line),
      ),
      child: Row(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: Column(
            children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: _Aw.magenta,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      steps[i].$1,
                      style: const TextStyle(
                        color: _Aw.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
              Text(
                    steps[i].$2,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                      color: _Aw.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    steps[i].$3,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.25,
                      fontWeight: FontWeight.w500,
                      color: _Aw.muted,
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

class _AlertCard extends StatelessWidget {
  const _AlertCard({required this.lines});
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0E8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _Aw.coral.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < lines.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
                const Icon(
                  Icons.priority_high_rounded,
                  size: 18,
                  color: _Aw.coral,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
                    lines[i],
            style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: _Aw.ink,
            ),
          ),
        ),
      ],
            ),
          ],
        ],
      ),
    );
  }
}
