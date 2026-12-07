import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'miscarriage_emergency_signs_screen.dart';
import 'miscarriage_medications_screen.dart';

class _GuidanceTopic {
  const _GuidanceTopic({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.bg,
    required this.points,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color bg;
  final List<String> points;
}

class MiscarriageMedicalGuidanceScreen extends StatelessWidget {
  const MiscarriageMedicalGuidanceScreen({super.key});

  static const _topics = [
    _GuidanceTopic(
      title: 'Understanding Miscarriage',
      subtitle: 'Causes, types and risk factors',
      icon: Icons.psychology_alt_outlined,
      color: Color(0xFF5B8FB8),
      bg: Color(0xFFE4F0F8),
      points: [
        'Miscarriage can happen for many medical reasons.',
        'Common factors include chromosomal changes, infection, or health conditions.',
        'It is not usually caused by everyday stress or light activity.',
        'Understanding the type and timing helps guide recovery care.',
      ],
    ),
    _GuidanceTopic(
      title: 'Recovery Timeline',
      subtitle: 'What to expect week by week',
      icon: Icons.schedule_rounded,
      color: Color(0xFF8B6BA8),
      bg: Color(0xFFEDE6F8),
      points: [
        'Bleeding and cramping often settle over days to weeks.',
        'Hormones can take several weeks to return toward baseline.',
        'Energy and mood may fluctuate during recovery.',
        'Your doctor may schedule follow-up based on your situation.',
      ],
    ),
    _GuidanceTopic(
      title: 'Important Tests & Reports',
      subtitle: 'Which tests you may need and when',
      icon: Icons.shield_outlined,
      color: Color(0xFF5BA88A),
      bg: Color(0xFFE4F5EC),
      points: [
        'Ultrasound or blood work may be used to confirm recovery.',
        'hCG levels may be checked until they return to normal.',
        'Infection screening may be needed if symptoms appear.',
        'Ask your doctor which reports are essential for you.',
      ],
    ),
    _GuidanceTopic(
      title: 'Treatment & Procedures',
      subtitle: 'Medical and surgical options',
      icon: Icons.medical_services_outlined,
      color: Color(0xFFE45A7A),
      bg: Color(0xFFFCE8EF),
      points: [
        'Some recoveries are managed expectantly with monitoring.',
        'Medication may be used to help complete the process.',
        'A procedure may be recommended in some cases.',
        'Your clinician will explain the safest option for you.',
      ],
    ),
    _GuidanceTopic(
      title: 'Medications',
      subtitle: 'Safe medications and supplements',
      icon: Icons.medication_rounded,
      color: Color(0xFFD45A8C),
      bg: Color(0xFFFCE8EF),
      points: [
        'Pain relief and prescribed medicines should be taken as directed.',
        'Ask before using herbal products or leftover medicines.',
        'Iron support may help if bleeding has been heavy.',
        'Keep a simple list of what you take and when.',
      ],
    ),
    _GuidanceTopic(
      title: 'When to Call Doctor',
      subtitle: 'Warning signs you should not ignore',
      icon: Icons.phone_in_talk_rounded,
      color: Color(0xFFE07A4A),
      bg: Color(0xFFFFF0E6),
      points: [
        'Heavy bleeding soaking more than one pad an hour.',
        'Severe pain, fever, fainting, or foul-smelling discharge.',
        'Bleeding that suddenly worsens after improving.',
        'Any symptom that feels alarming to you deserves medical advice.',
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      appBar: AppBar(
        backgroundColor: AppColors.softPink,
        elevation: 0,
        foregroundColor: AppColors.textDark,
        centerTitle: true,
        title: const Column(
          children: [
            Text(
              'Medical Guidance',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            SizedBox(height: 4),
            Text(
              'Trusted information about your recovery.',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Saved to bookmarks')),
              );
            },
            icon: const Icon(Icons.bookmark_border_rounded, size: 22),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Center(
              child: Image.asset(
                'assets/images/miscarriage_medical_book.png',
                width: 190,
                height: 170,
                fit: BoxFit.contain,
                errorBuilder: (_, error, stack) => const Icon(
                  Icons.menu_book_rounded,
                  size: 96,
                  color: AppColors.magenta,
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Guidance Topics',
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 12),
            for (final topic in _topics) ...[
              _TopicCard(
                topic: topic,
                onTap: () {
                  if (topic.title == 'When to Call Doctor') {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            const MiscarriageEmergencySignsScreen(),
                      ),
                    );
                    return;
                  }
                  if (topic.title == 'Medications') {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const MiscarriageMedicationsScreen(),
                      ),
                    );
                    return;
                  }
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _GuidanceDetailScreen(topic: topic),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _TopicCard extends StatelessWidget {
  const _TopicCard({required this.topic, required this.onTap});

  final _GuidanceTopic topic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 0.5,
      shadowColor: Colors.black12,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 14, 10, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.mistPink.withValues(alpha: 0.7),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: topic.bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(topic.icon, color: topic.color, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      topic.title,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      topic.subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textDark,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuidanceDetailScreen extends StatelessWidget {
  const _GuidanceDetailScreen({required this.topic});

  final _GuidanceTopic topic;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      appBar: AppBar(
        backgroundColor: AppColors.softPink,
        elevation: 0,
        foregroundColor: AppColors.textDark,
        centerTitle: true,
        title: Text(
          topic.title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.mistPink),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: topic.bg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(topic.icon, color: topic.color, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        topic.subtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                for (final point in topic.points)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 5),
                          child: Icon(
                            Icons.circle,
                            size: 7,
                            color: AppColors.magenta,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            point,
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.45,
                              fontWeight: FontWeight.w500,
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
    );
  }
}
