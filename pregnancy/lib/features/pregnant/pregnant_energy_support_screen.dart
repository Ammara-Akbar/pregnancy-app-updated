import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'pregnant_breathing_screen.dart';
import 'pregnant_diet_screen.dart';
import 'pregnant_water_tracker_screen.dart';

abstract final class _Peach {
  static const bgTop = Color(0xFFFFE8DC);
  static const bgMid = Color(0xFFFFD2C2);
  static const bgDeep = Color(0xFFF5B8A8);
  static const magenta = Color(0xFFC24D7F);
  static const coral = Color(0xFFE06A45);
  static const ink = Color(0xFF4A2A24);
  static const inkSoft = Color(0xFF6B3A2E);
  static const cream = Color(0xFFFFF9F5);
  static const white = Colors.white;
  static const teal = Color(0xFF2F8F8A);
}

class PregnantEnergySupportScreen extends StatefulWidget {
  const PregnantEnergySupportScreen({
    super.key,
    this.weeksPregnant = 20,
  });

  final int weeksPregnant;

  @override
  State<PregnantEnergySupportScreen> createState() =>
      _PregnantEnergySupportScreenState();
}

class _PregnantEnergySupportScreenState
    extends State<PregnantEnergySupportScreen> {
  final Set<String> _done = {};

  static const _steps = [
    (
      id: 'snack',
      emoji: 'ðŸª',
      title: 'Have a small snack',
      body: 'Pair protein + carbs: yogurt + fruit, nuts + toast, or eggs + bread.',
    ),
    (
      id: 'water',
      emoji: 'ðŸ’§',
      title: 'Sip water',
      body: 'Dehydration can feel like fatigue. Take a few slow sips now.',
    ),
    (
      id: 'rest',
      emoji: 'ðŸ›‹ï¸',
      title: 'Rest 10 minutes',
      body: 'Lie on your side or sit with feet up. Soften your jaw and shoulders.',
    ),
    (
      id: 'move',
      emoji: 'ðŸš¶',
      title: 'Optional slow stretch',
      body: 'Only if you feel steady â€” a short hallway walk can wake the body gently.',
    ),
  ];

  void _toggle(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_done.contains(id)) {
        _done.remove(id);
      } else {
        _done.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final progress = _done.length / _steps.length;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_Peach.bgTop, Color(0xFFFFF1E8), _Peach.bgMid],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: _Peach.ink,
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'Energy dip support',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: _Peach.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 40),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [_Peach.bgMid, _Peach.bgDeep],
                        ),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('ðŸª', style: TextStyle(fontSize: 34)),
                          const SizedBox(height: 8),
                          const Text(
                            'A soft reset for low energy',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: _Peach.ink,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Pregnancy fatigue is common. These small steps often help more than pushing through.',
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.4,
                              color: _Peach.inkSoft,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 14),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 8,
                              backgroundColor:
                                  _Peach.white.withValues(alpha: 0.55),
                              color: _Peach.magenta,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${_done.length} of ${_steps.length} done',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _Peach.inkSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Do now',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: _Peach.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final step in _steps) ...[
                      _StepCard(
                        emoji: step.emoji,
                        title: step.title,
                        body: step.body,
                        done: _done.contains(step.id),
                        onTap: () => _toggle(step.id),
                      ),
                      const SizedBox(height: 9),
                    ],
                    const SizedBox(height: 10),
                    const Text(
                      'Helpful tools',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: _Peach.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _LinkCard(
                      icon: Icons.restaurant_outlined,
                      title: 'Snack & meal ideas',
                      subtitle: 'Open diet for your trimester',
                      color: _Peach.coral,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => PregnantDietScreen(
                            weeksPregnant: widget.weeksPregnant,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    _LinkCard(
                      icon: Icons.water_drop_outlined,
                      title: 'Log a glass of water',
                      subtitle: 'Hydration often lifts energy',
                      color: _Peach.teal,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const PregnantWaterTrackerScreen(
                            journeyId: 'pregnant',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    _LinkCard(
                      icon: Icons.air_rounded,
                      title: '2-minute calm breathing',
                      subtitle: 'Settle before you keep going',
                      color: _Peach.magenta,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const PregnantBreathingScreen(),
                        ),
                      ),
                    ),
                    if (_done.length == _steps.length) ...[
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _Peach.cream,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _Peach.bgMid),
                        ),
                        child: const Text(
                          'Nice work. Give your body a little credit â€” small care still counts.',
                          style: TextStyle(
                            color: _Peach.ink,
                            fontWeight: FontWeight.w700,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.emoji,
    required this.title,
    required this.body,
    required this.done,
    required this.onTap,
  });

  final String emoji;
  final String title;
  final String body;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _Peach.cream,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: done ? _Peach.magenta.withValues(alpha: 0.35) : _Peach.bgMid,
            ),
          ),
          child: Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: _Peach.ink,
                        decoration: done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      body,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        color: _Peach.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                done ? Icons.check_circle_rounded : Icons.circle_outlined,
                color: done ? _Peach.magenta : _Peach.inkSoft,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LinkCard extends StatelessWidget {
  const _LinkCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _Peach.white.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _Peach.bgMid),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _Peach.ink,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: _Peach.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: _Peach.inkSoft),
            ],
          ),
        ),
      ),
    );
  }
}
