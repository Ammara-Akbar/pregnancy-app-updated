import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Timeline Details — week/month plan for mother or baby recovery.
class NewMotherRecoveryTimelineDetailsScreen extends StatefulWidget {
  const NewMotherRecoveryTimelineDetailsScreen({
    super.key,
    required this.milestoneId,
    required this.title,
    required this.subtitle,
    this.dayRange,
    this.isBaby = false,
  });

  final String milestoneId;
  final String title;
  final String subtitle;
  final String? dayRange;
  final bool isBaby;

  @override
  State<NewMotherRecoveryTimelineDetailsScreen> createState() =>
      _NewMotherRecoveryTimelineDetailsScreenState();
}

class _NewMotherRecoveryTimelineDetailsScreenState
    extends State<NewMotherRecoveryTimelineDetailsScreen> {
  late bool _isBaby = widget.isBaby;

  String get _heroTitle {
    if (widget.dayRange != null) {
      return '${widget.title} (${widget.dayRange})';
    }
    return widget.title;
  }

  List<String> get _happening {
    if (_isBaby) {
      return const [
        'Feeding may become more regular with clearer hunger cues.',
        'Sleep is still uneven — short naps and night feeds are normal.',
        'Diaper output should stay frequent if feeding is going well.',
        'Baby may stay awake a little longer between feeds.',
      ];
    }
    return const [
      'Bleeding usually continues to reduce this week.',
      'Stitches and sore areas keep healing with rest.',
      'Energy may improve, but tiredness is still common.',
      'Mood can fluctuate — support and rest help a lot.',
    ];
  }

  List<String> get _plan {
    if (_isBaby) {
      return const [
        'Feed on demand and track wet/dirty diapers',
        'Offer skin-to-skin time daily',
        'Keep tummy time short and supervised',
        'Note feeding and sleep patterns',
        'Ask your doctor about any feeding concerns',
      ];
    }
    return const [
      'Eat high protein meals to support healing',
      'Drink 8–10 glasses of water',
      'Walk 15–20 minutes daily if comfortable',
      'Do pelvic floor exercises',
      'Take all prescribed medicines',
    ];
  }

  List<String> get _callDoctor {
    if (_isBaby) {
      return const [
        'Fewer wet diapers than usual',
        'Difficulty feeding or very sleepy at feeds',
        'Fever or unusual fussiness',
        'Yellowing of skin or eyes that worsens',
      ];
    }
    return const [
      'Heavy bleeding',
      'Severe pain',
      'Fever',
      'Redness or foul discharge',
    ];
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
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: AppColors.textDark,
                  ),
                  const Expanded(
                    child: Text(
                      'Timeline Details',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.calendar_month_outlined),
                    color: AppColors.textDark,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.blush,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _DetailToggle(
                        label: 'Mother',
                        selected: !_isBaby,
                        onTap: () => setState(() => _isBaby = false),
                      ),
                    ),
                    Expanded(
                      child: _DetailToggle(
                        label: 'Baby',
                        selected: _isBaby,
                        onTap: () => setState(() => _isBaby = true),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
                    decoration: BoxDecoration(
                      color: AppColors.magenta,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _heroTitle,
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.white,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                widget.subtitle,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.35,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.white.withValues(alpha: 0.92),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Image.asset(
                          _isBaby
                              ? 'assets/images/new_mother_health_baby.png'
                              : 'assets/images/new_mother_recovery_yoga.png',
                          width: 100,
                          height: 110,
                          fit: BoxFit.contain,
                          errorBuilder: (_, error, stack) => Icon(
                            _isBaby
                                ? Icons.child_care_rounded
                                : Icons.self_improvement_rounded,
                            size: 64,
                            color: AppColors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    "What's happening this week?",
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.mistPink.withValues(alpha: 0.85),
                      ),
                    ),
                    child: Column(
                      children: [
                        for (final line in _happening)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  margin: const EdgeInsets.only(top: 6),
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    color: AppColors.iconBlue,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    line,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      height: 1.35,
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
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Your Plan',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.mistPink.withValues(alpha: 0.85),
                      ),
                    ),
                    child: Column(
                      children: [
                        for (final item in _plan)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.check_circle_rounded,
                                  size: 20,
                                  color: AppColors.iconHealth,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    item,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      height: 1.35,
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
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'When to call doctor?',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                    decoration: BoxDecoration(
                      color: AppColors.blush,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.mistPink),
                    ),
                    child: Column(
                      children: [
                        for (final item in _callDoctor)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  size: 20,
                                  color: Color(0xFFE04545),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    item,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      height: 1.35,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailToggle extends StatelessWidget {
  const _DetailToggle({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.magenta : Colors.transparent,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: selected ? AppColors.white : AppColors.textDark,
            ),
          ),
        ),
      ),
    );
  }
}
