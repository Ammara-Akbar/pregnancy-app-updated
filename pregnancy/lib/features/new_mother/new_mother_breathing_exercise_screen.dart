import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';

/// Calm breathing for new mothers — same flow as pregnancy breathing, pink theme.
abstract final class _BreathPink {
  static const bgTop = AppColors.softPink;
  static const bgMid = Color(0xFFFFD6E4);
  static const bgDeep = Color(0xFFF5B8CB);
  static const magenta = AppColors.magenta;
  static const coral = AppColors.magentaBright;
  static const ink = AppColors.textDark;
  static const inkSoft = Color(0xFF6B4A58);
  static const cream = Color(0xFFFFF9FB);
  static const accent = AppColors.burgundy;
}

enum _Phase { inhale, hold, exhale }

class _Technique {
  const _Technique({
    required this.name,
    required this.emoji,
    required this.description,
    required this.inhale,
    required this.hold,
    required this.exhale,
    required this.bestFor,
  });

  final String name;
  final String emoji;
  final String description;
  final int inhale;
  final int hold;
  final int exhale;
  final String bestFor;
}

const _techniquesMother = [
  _Technique(
    name: 'Calm wave',
    emoji: '🌊',
    description: 'Longer exhale to settle your nervous system.',
    inhale: 4,
    hold: 2,
    exhale: 6,
    bestFor: 'Anxiety, restlessness, bedtime wind-down',
  ),
  _Technique(
    name: 'Steady soft',
    emoji: '🍃',
    description: 'Even rhythm for gentle daily calm.',
    inhale: 4,
    hold: 0,
    exhale: 4,
    bestFor: 'Feeding breaks, daily stress, quiet resets',
  ),
  _Technique(
    name: 'Light pulse',
    emoji: '💫',
    description: 'Short, light breaths when intensity rises.',
    inhale: 2,
    hold: 0,
    exhale: 2,
    bestFor: 'Overwhelm, racing thoughts, hard moments',
  ),
];

const _techniquesMiscarriage = [
  _Technique(
    name: 'Calm wave',
    emoji: '🌊',
    description: 'Longer exhale to settle your nervous system.',
    inhale: 4,
    hold: 2,
    exhale: 6,
    bestFor: 'Anxiety, grief waves, bedtime wind-down',
  ),
  _Technique(
    name: 'Steady soft',
    emoji: '🍃',
    description: 'Even rhythm for gentle daily calm.',
    inhale: 4,
    hold: 0,
    exhale: 4,
    bestFor: 'Daily stress, quiet resets, soft recovery days',
  ),
  _Technique(
    name: 'Light pulse',
    emoji: '💫',
    description: 'Short, light breaths when intensity rises.',
    inhale: 2,
    hold: 0,
    exhale: 2,
    bestFor: 'Overwhelm, racing thoughts, hard moments',
  ),
];

const _sessionMinuteOptions = [1, 2, 5];

class NewMotherBreathingExerciseScreen extends StatefulWidget {
  const NewMotherBreathingExerciseScreen({
    super.key,
    this.journeyId = 'new_mother',
  });

  final String journeyId;

  @override
  State<NewMotherBreathingExerciseScreen> createState() =>
      _NewMotherBreathingExerciseScreenState();
}

class _NewMotherBreathingExerciseScreenState
    extends State<NewMotherBreathingExerciseScreen>
    with TickerProviderStateMixin {
  int _selectedTechnique = 0;
  int _sessionMinutes = 2;
  bool _running = false;
  bool _completed = false;
  _Phase _phase = _Phase.inhale;
  int _secondsLeft = 0;
  int _cycles = 0;
  int _elapsedSeconds = 0;
  Timer? _timer;

  late final AnimationController _orbCtrl;
  late final AnimationController _glowCtrl;

  bool get _isMiscarriage => widget.journeyId == 'miscarriage_support';

  List<_Technique> get _techniques =>
      _isMiscarriage ? _techniquesMiscarriage : _techniquesMother;

  _Technique get _technique => _techniques[_selectedTechnique];

  int get _sessionTotalSeconds => _sessionMinutes * 60;

  double get _sessionProgress =>
      (_elapsedSeconds / _sessionTotalSeconds).clamp(0.0, 1.0);

  @override
  void initState() {
    super.initState();
    _orbCtrl = AnimationController(
      vsync: this,
      duration: Duration(seconds: _technique.inhale),
    );
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _orbCtrl.dispose();
    _glowCtrl.dispose();
    super.dispose();
  }

  void _selectTechnique(int index) {
    if (_running) return;
    setState(() {
      _selectedTechnique = index;
      _completed = false;
    });
  }

  void _selectMinutes(int minutes) {
    if (_running) return;
    setState(() {
      _sessionMinutes = minutes;
      _completed = false;
    });
  }

  Future<void> _animatePhase(_Phase phase) async {
    final seconds = switch (phase) {
      _Phase.inhale => _technique.inhale,
      _Phase.hold => math.max(_technique.hold, 1),
      _Phase.exhale => _technique.exhale,
    };
    _orbCtrl.duration = Duration(seconds: seconds);
    switch (phase) {
      case _Phase.inhale:
        await _orbCtrl.forward(from: 0);
      case _Phase.hold:
        _orbCtrl.value = 1;
      case _Phase.exhale:
        await _orbCtrl.reverse(from: 1);
    }
  }

  void _start() {
    HapticFeedback.mediumImpact();
    _timer?.cancel();
    setState(() {
      _running = true;
      _completed = false;
      _cycles = 0;
      _elapsedSeconds = 0;
      _phase = _Phase.inhale;
      _secondsLeft = _technique.inhale;
    });
    unawaited(_animatePhase(_Phase.inhale));
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _stop({bool completed = false}) {
    _timer?.cancel();
    _orbCtrl.stop();
    setState(() {
      _running = false;
      _completed = completed;
      if (!completed) {
        _orbCtrl.value = 0.35;
      }
    });
    if (completed) HapticFeedback.heavyImpact();
  }

  void _tick() {
    final nextElapsed = _elapsedSeconds + 1;
    if (nextElapsed >= _sessionTotalSeconds) {
      setState(() => _elapsedSeconds = _sessionTotalSeconds);
      _stop(completed: true);
      return;
    }

    if (_secondsLeft > 1) {
      setState(() {
        _elapsedSeconds = nextElapsed;
        _secondsLeft--;
      });
      return;
    }

    setState(() {
      _elapsedSeconds = nextElapsed;
      switch (_phase) {
        case _Phase.inhale:
          HapticFeedback.selectionClick();
          if (_technique.hold > 0) {
            _phase = _Phase.hold;
            _secondsLeft = _technique.hold;
            unawaited(_animatePhase(_Phase.hold));
          } else {
            _phase = _Phase.exhale;
            _secondsLeft = _technique.exhale;
            unawaited(_animatePhase(_Phase.exhale));
          }
        case _Phase.hold:
          HapticFeedback.selectionClick();
          _phase = _Phase.exhale;
          _secondsLeft = _technique.exhale;
          unawaited(_animatePhase(_Phase.exhale));
        case _Phase.exhale:
          HapticFeedback.lightImpact();
          _cycles++;
          _phase = _Phase.inhale;
          _secondsLeft = _technique.inhale;
          unawaited(_animatePhase(_Phase.inhale));
      }
    });
  }

  String get _phaseLabel => switch (_phase) {
        _Phase.inhale => 'Breathe in',
        _Phase.hold => 'Hold softly',
        _Phase.exhale => 'Breathe out',
      };

  String get _phaseHint => switch (_phase) {
        _Phase.inhale => 'Fill your belly gently — no force',
        _Phase.hold => 'Stay soft in your jaw and shoulders',
        _Phase.exhale => 'Let the air leave slowly through your mouth',
      };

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
            colors: [
              _BreathPink.bgTop,
              Color(0xFFFFF5F8),
              _BreathPink.bgMid,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 12, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () {
                        if (_running) _stop();
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: _BreathPink.ink,
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'Calm breathing',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: _BreathPink.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 44),
                  ],
                ),
              ),
              Expanded(
                child: _completed
                    ? _CompletionView(
                        cycles: _cycles,
                        minutes: _sessionMinutes,
                        onAgain: () {
                          setState(() => _completed = false);
                          _start();
                        },
                        onDone: () => Navigator.of(context).pop(),
                      )
                    : _running
                        ? _SessionView(
                            technique: _technique,
                            phaseLabel: _phaseLabel,
                            phaseHint: _phaseHint,
                            secondsLeft: _secondsLeft,
                            cycles: _cycles,
                            progress: _sessionProgress,
                            orb: _orbCtrl,
                            glow: _glowCtrl,
                            onStop: () => _stop(),
                          )
                        : _SetupView(
                            techniques: _techniques,
                            selectedTechnique: _selectedTechnique,
                            sessionMinutes: _sessionMinutes,
                            onSelectTechnique: _selectTechnique,
                            onSelectMinutes: _selectMinutes,
                            onStart: _start,
                            orb: _orbCtrl,
                            glow: _glowCtrl,
                            introBody: _isMiscarriage
                                ? 'Gentle paced breathing for recovery days. Sit comfortably, unclench your jaw, and follow the soft circle.'
                                : 'Gentle paced breathing for new moms. Sit comfortably, unclench your jaw, and follow the soft circle.',
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SetupView extends StatelessWidget {
  const _SetupView({
    required this.techniques,
    required this.selectedTechnique,
    required this.sessionMinutes,
    required this.onSelectTechnique,
    required this.onSelectMinutes,
    required this.onStart,
    required this.orb,
    required this.glow,
    required this.introBody,
  });

  final List<_Technique> techniques;
  final int selectedTechnique;
  final int sessionMinutes;
  final ValueChanged<int> onSelectTechnique;
  final ValueChanged<int> onSelectMinutes;
  final VoidCallback onStart;
  final AnimationController orb;
  final AnimationController glow;
  final String introBody;

  @override
  Widget build(BuildContext context) {
    final tech = techniques[selectedTechnique];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        const Text(
          'Just for you',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
            color: _BreathPink.magenta,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'A quiet minute to soften your body',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            height: 1.25,
            color: _BreathPink.ink,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          introBody,
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.45,
            fontWeight: FontWeight.w500,
            color: _BreathPink.inkSoft,
          ),
        ),
        const SizedBox(height: 22),
        SizedBox(
          height: 180,
          child: AnimatedBuilder(
            animation: Listenable.merge([orb, glow]),
            builder: (context, _) {
              final g = 0.55 + (glow.value * 0.45);
              return Center(
                child: Container(
                  width: 150 + g * 18,
                  height: 150 + g * 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.95),
                        _BreathPink.bgMid.withValues(alpha: 0.9),
                        _BreathPink.magenta.withValues(alpha: 0.35),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _BreathPink.magenta.withValues(alpha: 0.22 * g),
                        blurRadius: 36,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      tech.emoji,
                      style: const TextStyle(fontSize: 42),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Choose a technique',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: _BreathPink.ink,
          ),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < techniques.length; i++) ...[
          _TechniqueTile(
            technique: techniques[i],
            selected: i == selectedTechnique,
            onTap: () => onSelectTechnique(i),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 14),
        const Text(
          'Session length',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: _BreathPink.ink,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final m in _sessionMinuteOptions) ...[
              Expanded(
                child: _MinuteChip(
                  minutes: m,
                  selected: sessionMinutes == m,
                  onTap: () => onSelectMinutes(m),
                ),
              ),
              if (m != _sessionMinuteOptions.last) const SizedBox(width: 8),
            ],
          ],
        ),
        const SizedBox(height: 22),
        SizedBox(
          height: 54,
          child: FilledButton(
            onPressed: onStart,
            style: FilledButton.styleFrom(
              backgroundColor: _BreathPink.magenta,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: const Text(
              'Start breathing',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _BreathPink.bgDeep.withValues(alpha: 0.5),
            ),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.spa_outlined, color: _BreathPink.accent, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Stop if you feel dizzy, short of breath, or unwell. This is a calm tool — not medical treatment.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    color: _BreathPink.inkSoft,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TechniqueTile extends StatelessWidget {
  const _TechniqueTile({
    required this.technique,
    required this.selected,
    required this.onTap,
  });

  final _Technique technique;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pattern = technique.hold > 0
        ? 'In ${technique.inhale} · Hold ${technique.hold} · Out ${technique.exhale}'
        : 'In ${technique.inhale} · Out ${technique.exhale}';
    return Material(
      color: selected
          ? Colors.white.withValues(alpha: 0.95)
          : Colors.white.withValues(alpha: 0.65),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? _BreathPink.magenta
                  : _BreathPink.bgDeep.withValues(alpha: 0.55),
              width: selected ? 1.6 : 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: _BreathPink.magenta.withValues(alpha: 0.12),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Text(technique.emoji, style: const TextStyle(fontSize: 26)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      technique.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _BreathPink.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      technique.bestFor,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: _BreathPink.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: selected
                      ? _BreathPink.magenta.withValues(alpha: 0.12)
                      : _BreathPink.bgTop,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  pattern,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: selected
                        ? _BreathPink.magenta
                        : _BreathPink.inkSoft,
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

class _MinuteChip extends StatelessWidget {
  const _MinuteChip({
    required this.minutes,
    required this.selected,
    required this.onTap,
  });

  final int minutes;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? _BreathPink.magenta
              : Colors.white.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? _BreathPink.magenta
                : _BreathPink.bgDeep.withValues(alpha: 0.6),
          ),
        ),
        child: Text(
          '$minutes min',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : _BreathPink.ink,
          ),
        ),
      ),
    );
  }
}

class _SessionView extends StatelessWidget {
  const _SessionView({
    required this.technique,
    required this.phaseLabel,
    required this.phaseHint,
    required this.secondsLeft,
    required this.cycles,
    required this.progress,
    required this.orb,
    required this.glow,
    required this.onStop,
  });

  final _Technique technique;
  final String phaseLabel;
  final String phaseHint;
  final int secondsLeft;
  final int cycles;
  final double progress;
  final AnimationController orb;
  final AnimationController glow;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
      child: Column(
        children: [
          Text(
            technique.name,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _BreathPink.inkSoft,
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: 0.55),
              color: _BreathPink.magenta,
            ),
          ),
          const Spacer(),
          AnimatedBuilder(
            animation: Listenable.merge([orb, glow]),
            builder: (context, _) {
              final scale = 0.72 + (orb.value * 0.38);
              final glowAmt = 0.4 + glow.value * 0.35;
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.white,
                        const Color(0xFFFFE4EC),
                        _BreathPink.magenta.withValues(alpha: 0.45),
                        _BreathPink.bgDeep.withValues(alpha: 0.8),
                      ],
                      stops: const [0.0, 0.35, 0.7, 1.0],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _BreathPink.magenta
                            .withValues(alpha: 0.28 * glowAmt),
                        blurRadius: 48,
                        spreadRadius: 8,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        phaseLabel,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: _BreathPink.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$secondsLeft',
                        style: const TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.w800,
                          height: 1,
                          color: _BreathPink.magenta,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 28),
          Text(
            phaseHint,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14.5,
              height: 1.4,
              fontWeight: FontWeight.w600,
              color: _BreathPink.inkSoft,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Cycle ${cycles + 1}',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: _BreathPink.coral,
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton(
              onPressed: onStop,
              style: OutlinedButton.styleFrom(
                foregroundColor: _BreathPink.ink,
                side: const BorderSide(color: _BreathPink.bgDeep, width: 1.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'End session',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompletionView extends StatelessWidget {
  const _CompletionView({
    required this.cycles,
    required this.minutes,
    required this.onAgain,
    required this.onDone,
  });

  final int cycles;
  final int minutes;
  final VoidCallback onAgain;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
      child: Column(
        children: [
          const Spacer(),
          Container(
            width: 110,
            height: 110,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.9),
              boxShadow: [
                BoxShadow(
                  color: _BreathPink.magenta.withValues(alpha: 0.18),
                  blurRadius: 24,
                ),
              ],
            ),
            child: const Text('🤍', style: TextStyle(fontSize: 48)),
          ),
          const SizedBox(height: 22),
          const Text(
            'Beautiful work',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: _BreathPink.ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You completed $minutes minute${minutes == 1 ? '' : 's'} · $cycles calm cycle${cycles == 1 ? '' : 's'}.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14.5,
              height: 1.4,
              fontWeight: FontWeight.w600,
              color: _BreathPink.inkSoft,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Carry this softness into the next part of your day.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: _BreathPink.inkSoft,
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: onAgain,
              style: FilledButton.styleFrom(
                backgroundColor: _BreathPink.magenta,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Breathe again',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: TextButton(
              onPressed: onDone,
              child: const Text(
                'Done',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: _BreathPink.inkSoft,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
