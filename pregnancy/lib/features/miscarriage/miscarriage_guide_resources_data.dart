import 'package:flutter/material.dart';

/// Educational guide opened from Tools → Guides & Resources.
class MiscarriageGuideResource {
  const MiscarriageGuideResource({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.readTime,
    required this.icon,
    required this.accent,
    required this.intro,
    required this.sections,
    this.takeaway,
    this.relatedActions = const [],
  });

  final String id;
  final String title;
  final String subtitle;
  final String readTime;
  final IconData icon;
  final Color accent;
  final String intro;
  final List<MiscarriageGuideSection> sections;
  final String? takeaway;
  final List<MiscarriageGuideAction> relatedActions;
}

class MiscarriageGuideSection {
  const MiscarriageGuideSection({
    required this.heading,
    this.body,
    this.bullets = const [],
  });

  final String heading;
  final String? body;
  final List<String> bullets;
}

enum MiscarriageGuideActionId {
  recoveryTimeline,
  emotionalSupport,
  medicalGuidance,
  nutrition,
  workout,
  cycle,
  prevention,
  emergency,
  checkup,
}

class MiscarriageGuideAction {
  const MiscarriageGuideAction({
    required this.id,
    required this.label,
    required this.icon,
  });

  final MiscarriageGuideActionId id;
  final String label;
  final IconData icon;
}

abstract final class MiscarriageGuideResources {
  static const careAfter = MiscarriageGuideResource(
    id: 'care_after',
    title: 'Care After Miscarriage',
    subtitle: 'Physical and emotional recovery tips',
    readTime: '6 min read',
    icon: Icons.favorite_outline,
    accent: Color(0xFFD45A8C),
    intro:
        'Healing after pregnancy loss is both physical and emotional. '
        'Go gently — recovery looks different for everyone, and your pace is valid.',
    sections: [
      MiscarriageGuideSection(
        heading: 'What your body may need',
        body:
            'Bleeding, cramping, and tiredness are common while your body recovers. '
            'Rest more than usual in the first days, and follow any medicine or '
            'follow-up plan from your clinician.',
        bullets: [
          'Rest when you can and avoid heavy lifting until you feel stronger',
          'Use pads (not tampons) while bleeding, unless your doctor says otherwise',
          'Take prescribed pain relief and iron/supplements only as directed',
          'Drink water and eat soft, nourishing meals when appetite returns',
        ],
      ),
      MiscarriageGuideSection(
        heading: 'Watch for warning signs',
        body:
            'Most recoveries settle over days to weeks. Contact a doctor promptly if '
            'something feels wrong — trust your instincts.',
        bullets: [
          'Soaking more than one to two pads an hour',
          'Severe pain that does not ease',
          'Fever, chills, or foul-smelling discharge',
          'Fainting, dizziness, or sudden worsening after improvement',
        ],
      ),
      MiscarriageGuideSection(
        heading: 'Emotional care matters too',
        body:
            'Grief, numbness, anger, guilt, or waves of sadness can come and go. '
            'None of these mean you are “doing recovery wrong.”',
        bullets: [
          'Name what you feel without forcing yourself to “move on”',
          'Talk with someone you trust, or use journaling when words are hard',
          'Limit pressure from others about trying again or “staying strong”',
          'Seek counseling if distress feels overwhelming or lasting',
        ],
      ),
      MiscarriageGuideSection(
        heading: 'Follow-up and daily rhythm',
        bullets: [
          'Keep scheduled checkups, blood work, or ultrasound if advised',
          'Rebuild gently: short walks, sleep, hydration, soft movement',
          'Use your recovery timeline as a guide, not a deadline',
          'Ask your doctor before restarting intense exercise or sex',
        ],
      ),
    ],
    takeaway:
        'Care after miscarriage is rest, medical follow-up, and kindness toward '
        'your feelings. Healing is not linear — small steady steps count.',
    relatedActions: [
      MiscarriageGuideAction(
        id: MiscarriageGuideActionId.recoveryTimeline,
        label: 'Recovery timeline',
        icon: Icons.schedule_rounded,
      ),
      MiscarriageGuideAction(
        id: MiscarriageGuideActionId.emotionalSupport,
        label: 'Mental wellbeing',
        icon: Icons.psychology_alt_outlined,
      ),
      MiscarriageGuideAction(
        id: MiscarriageGuideActionId.emergency,
        label: 'Emergency signs',
        icon: Icons.health_and_safety_outlined,
      ),
      MiscarriageGuideAction(
        id: MiscarriageGuideActionId.medicalGuidance,
        label: 'Medical guidance',
        icon: Icons.medical_services_outlined,
      ),
    ],
  );

  static const tryAgain = MiscarriageGuideResource(
    id: 'try_again',
    title: 'When Can I Try Again?',
    subtitle: 'Know when your body is ready',
    readTime: '5 min read',
    icon: Icons.event_available_outlined,
    accent: Color(0xFF7B6CD9),
    intro:
        'There is no single “right” timeline. Physical recovery, medical advice, '
        'and emotional readiness all matter — and they may not line up at once.',
    sections: [
      MiscarriageGuideSection(
        heading: 'Physical readiness',
        body:
            'Many clinicians suggest waiting until bleeding settles and you have had '
            'at least one normal period, but your doctor may recommend a different '
            'window based on how far along you were, treatments used, or test results.',
        bullets: [
          'Ask when intercourse and conception are medically safe for you',
          'Confirm any needed follow-up (hCG, ultrasound, infection checks) is complete',
          'Wait for personal clearance after procedures or heavy bleeding',
          'Start prenatal vitamins only if your clinician advises them',
        ],
      ),
      MiscarriageGuideSection(
        heading: 'Emotional readiness',
        body:
            'Feeling ready in your body does not always mean feeling ready in your heart. '
            'It is okay to wait longer than someone else’s timeline.',
        bullets: [
          'Notice whether hope feels supportive or pressuring right now',
          'Talk openly with your partner about fears and hopes',
          'Grief can return even when you decide to try again — that is normal',
          'Counseling can help if anxiety about another loss feels heavy',
        ],
      ),
      MiscarriageGuideSection(
        heading: 'Preparing for a healthier next chapter',
        bullets: [
          'Track cycles gently once periods return',
          'Focus on sleep, hydration, iron-rich food, and steady movement',
          'Review thyroid, vitamins, or other labs if recommended',
          'Book a preconception / follow-up visit when you want personalized timing',
        ],
      ),
      MiscarriageGuideSection(
        heading: 'What this app cannot decide for you',
        body:
            'These tips are general education, not a diagnosis or prescription. '
            'Only your clinician can advise timing for your specific recovery.',
      ),
    ],
    takeaway:
        'Try again when you have medical clearance and feel emotionally ready — '
        'not on anyone else’s schedule. Support and preparation can happen first.',
    relatedActions: [
      MiscarriageGuideAction(
        id: MiscarriageGuideActionId.cycle,
        label: 'Cycle & ovulation',
        icon: Icons.egg_outlined,
      ),
      MiscarriageGuideAction(
        id: MiscarriageGuideActionId.prevention,
        label: 'Prevention & prep',
        icon: Icons.health_and_safety_outlined,
      ),
      MiscarriageGuideAction(
        id: MiscarriageGuideActionId.checkup,
        label: 'Checkups & reports',
        icon: Icons.assignment_outlined,
      ),
      MiscarriageGuideAction(
        id: MiscarriageGuideActionId.medicalGuidance,
        label: 'Medical guidance',
        icon: Icons.menu_book_rounded,
      ),
    ],
  );

  static MiscarriageGuideResource? byId(String id) {
    switch (id) {
      case 'care_after':
        return careAfter;
      case 'try_again':
        return tryAgain;
      default:
        return null;
    }
  }
}
