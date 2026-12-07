import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'pregnant_breathing_screen.dart';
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

class PregnantSleepRecoveryScreen extends StatefulWidget {
  const PregnantSleepRecoveryScreen({super.key});

  @override
  State<PregnantSleepRecoveryScreen> createState() =>
      _PregnantSleepRecoveryScreenState();
}

class _PregnantSleepRecoveryScreenState
    extends State<PregnantSleepRecoveryScreen> {
  final Set<String> _done = {};

  static const _today = [
    (
      id: 'lighter',
      emoji: 'ðŸ¤',
      title: 'Keep today lighter',
      body: 'Skip non-urgent tasks. One priority is enough after poor sleep.',
    ),
    (
      id: 'caffeine',
      emoji: 'ðŸµ',
      title: 'Go easy on late caffeine',
      body: 'If you have tea or coffee, keep it earlier so tonight has a better chance.',
    ),
    (
      id: 'nap',
      emoji: 'ðŸ˜´',
      title: 'Short rest if you can',
      body: '10â€“20 minutes side-lying can help. Set an alarm so you donâ€™t feel groggy.',
    ),
  ];

  static const _tonight = [
    (
      id: 'dim',
      emoji: 'ðŸŒ™',
      title: 'Dim lights 30 minutes before bed',
      body: 'Lower stimulation helps your body start winding down.',
    ),
    (
      id: 'phone',
      emoji: 'ðŸ“µ',
      title: 'Park your phone away',
      body: 'Charge it outside armâ€™s reach if you can.',
    ),
    (
      id: 'breathe',
      emoji: 'ðŸŒ¬ï¸',
      title: '2 minutes of slow breathing',
      body: 'Longer exhales can settle a wired, tired brain.',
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
                        'After a rough night',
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
                          colors: [Color(0xFFE8C4B8), _Peach.bgDeep],
                        ),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('ðŸŒ™', style: TextStyle(fontSize: 34)),
                          SizedBox(height: 8),
                          Text(
                            'Recover gently today',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: _Peach.ink,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Broken sleep is common in pregnancy. Soften the day, then set up a kinder night.',
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.4,
                              color: _Peach.inkSoft,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'For today',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: _Peach.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final step in _today) ...[
                      _CheckRow(
                        emoji: step.emoji,
                        title: step.title,
                        body: step.body,
                        done: _done.contains(step.id),
                        onTap: () => _toggle(step.id),
                      ),
                      const SizedBox(height: 9),
                    ],
                    const SizedBox(height: 12),
                    const Text(
                      'Tonightâ€™s wind-down',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: _Peach.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final step in _tonight) ...[
                      _CheckRow(
                        emoji: step.emoji,
                        title: step.title,
                        body: step.body,
                        done: _done.contains(step.id),
                        onTap: () => _toggle(step.id),
                      ),
                      const SizedBox(height: 9),
                    ],
                    const SizedBox(height: 12),
                    _ActionButton(
                      label: 'Start calm breathing',
                      icon: Icons.air_rounded,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const PregnantBreathingScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    _ActionButton(
                      label: 'Sip water',
                      icon: Icons.water_drop_outlined,
                      filled: false,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const PregnantWaterTrackerScreen(
                            journeyId: 'pregnant',
                          ),
                        ),
                      ),
                    ),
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

class PregnantGentleCareScreen extends StatefulWidget {
  const PregnantGentleCareScreen({
    super.key,
    this.focusTip,
  });

  final String? focusTip;

  @override
  State<PregnantGentleCareScreen> createState() =>
      _PregnantGentleCareScreenState();
}

class _PregnantGentleCareScreenState extends State<PregnantGentleCareScreen> {
  final Set<String> _done = {};

  static const _wins = [
    (
      id: 'water',
      emoji: 'ðŸ’§',
      title: 'Drink one glass of water',
      body: 'A small, doable win for you and baby.',
    ),
    (
      id: 'rest',
      emoji: 'ðŸ›‹ï¸',
      title: 'Pause for 5 quiet minutes',
      body: 'Sit, breathe, or close your eyes â€” no productivity required.',
    ),
    (
      id: 'kind',
      emoji: 'ðŸ’—',
      title: 'Say one kind thing to yourself',
      body: 'Youâ€™re growing a human. Softness is strength today.',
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
    final tip = widget.focusTip?.trim();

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
                        'Gentle care',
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
                          const Text('âœ¨', style: TextStyle(fontSize: 34)),
                          const SizedBox(height: 8),
                          const Text(
                            'Todayâ€™s gentle care',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: _Peach.ink,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            (tip != null && tip.isNotEmpty)
                                ? tip
                                : 'Rest when you need it, drink water steadily, and celebrate small wins.',
                            style: const TextStyle(
                              fontSize: 13.5,
                              height: 1.4,
                              color: _Peach.inkSoft,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Three soft wins',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: _Peach.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final step in _wins) ...[
                      _CheckRow(
                        emoji: step.emoji,
                        title: step.title,
                        body: step.body,
                        done: _done.contains(step.id),
                        onTap: () => _toggle(step.id),
                      ),
                      const SizedBox(height: 9),
                    ],
                    const SizedBox(height: 12),
                    _ActionButton(
                      label: 'Calm breathing',
                      icon: Icons.air_rounded,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const PregnantBreathingScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    _ActionButton(
                      label: 'Water tracker',
                      icon: Icons.water_drop_outlined,
                      filled: false,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const PregnantWaterTrackerScreen(
                            journeyId: 'pregnant',
                          ),
                        ),
                      ),
                    ),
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

class _CheckRow extends StatelessWidget {
  const _CheckRow({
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
              Text(emoji, style: const TextStyle(fontSize: 22)),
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

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.filled = true,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: filled
          ? ElevatedButton.icon(
              onPressed: onTap,
              icon: Icon(icon, size: 20),
              label: Text(label),
              style: ElevatedButton.styleFrom(
                backgroundColor: _Peach.magenta,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
              ),
            )
          : OutlinedButton.icon(
              onPressed: onTap,
              icon: Icon(icon, size: 20),
              label: Text(label),
              style: OutlinedButton.styleFrom(
                foregroundColor: _Peach.ink,
                side: const BorderSide(color: _Peach.bgDeep),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
    );
  }
}
