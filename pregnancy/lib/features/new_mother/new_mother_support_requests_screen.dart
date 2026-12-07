import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'new_mother_private_chat_screen.dart';
import 'new_mother_support_completed_screen.dart';

enum _StepState { done, current, upcoming }

class _RequestStep {
  const _RequestStep({
    required this.label,
    required this.detail,
    required this.state,
  });

  final String label;
  final String detail;
  final _StepState state;
}

/// New-mother only: track local offer support requests.
class NewMotherSupportRequestsScreen extends StatefulWidget {
  const NewMotherSupportRequestsScreen({
    super.key,
    this.title = 'New Mom Meal Support',
    this.summary = 'Up to 3 days (Free)',
    this.imageAsset = 'assets/images/nm_meal_lunch.png',
    this.providerName = 'Happy Kitchen',
  });

  final String title;
  final String summary;
  final String imageAsset;
  final String providerName;

  @override
  State<NewMotherSupportRequestsScreen> createState() =>
      _NewMotherSupportRequestsScreenState();
}

class _NewMotherSupportRequestsScreenState
    extends State<NewMotherSupportRequestsScreen> {
  int _tab = 0;

  Future<void> _contact() async {
    final name = widget.providerName;
    final initial = name.isEmpty ? 'H' : name[0].toUpperCase();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NewMotherPrivateChatScreen(
          peerName: name,
          peerInitial: initial,
        ),
      ),
    );
  }

  Future<void> _markReceived() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NewMotherSupportCompletedScreen(
          title: widget.title,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8FB),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: SizedBox(
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Text(
                      'My Requests',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 20,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: _SegmentChip(
                      label: 'Ongoing (1)',
                      selected: _tab == 0,
                      onTap: () => setState(() => _tab = 0),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SegmentChip(
                      label: 'Past',
                      selected: _tab == 1,
                      onTap: () => setState(() => _tab = 1),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  if (_tab == 0)
                    _OngoingCard(
                      title: widget.title,
                      summary: widget.summary,
                      imageAsset: widget.imageAsset,
                      providerName: widget.providerName,
                      onContact: _contact,
                      onMarkReceived: _markReceived,
                    )
                  else
                    _PastCard(
                      title: widget.title,
                      imageAsset: widget.imageAsset,
                      onOpenFeedback: _markReceived,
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

class _SegmentChip extends StatelessWidget {
  const _SegmentChip({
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
      color: selected ? AppColors.magenta : AppColors.softPink,
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: selected ? AppColors.magenta : AppColors.ringPink,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: selected ? AppColors.white : AppColors.textDark,
            ),
          ),
        ),
      ),
    );
  }
}

class _OngoingCard extends StatelessWidget {
  const _OngoingCard({
    required this.title,
    required this.summary,
    required this.imageAsset,
    required this.providerName,
    required this.onContact,
    required this.onMarkReceived,
  });

  final String title;
  final String summary;
  final String imageAsset;
  final String providerName;
  final VoidCallback onContact;
  final VoidCallback onMarkReceived;

  @override
  Widget build(BuildContext context) {
    final steps = [
      const _RequestStep(
        label: 'Request submitted',
        detail: '12 Feb, 10:20 AM',
        state: _StepState.done,
      ),
      _RequestStep(
        label: 'Approved by $providerName',
        detail: '12 Feb, 11:05 AM',
        state: _StepState.done,
      ),
      const _RequestStep(
        label: 'Being prepared',
        detail: 'Delivery today (2:00 - 4:00 PM)',
        state: _StepState.current,
      ),
      const _RequestStep(
        label: 'Completed',
        detail: 'Mark as received',
        state: _StepState.upcoming,
      ),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.ringPink),
        boxShadow: [
          BoxShadow(
            color: AppColors.magenta.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  imageAsset,
                  width: 52,
                  height: 52,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 52,
                    height: 52,
                    color: AppColors.softPink,
                    child: const Icon(
                      Icons.local_offer_rounded,
                      color: AppColors.magenta,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      summary,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F8EF),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 14,
                      color: Color(0xFF2F9E6B),
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Approved',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2F9E6B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < steps.length; i++) ...[
            _TimelineRow(
              step: steps[i],
              isLast: i == steps.length - 1,
              onUpcomingTap:
                  steps[i].state == _StepState.upcoming ? onMarkReceived : null,
            ),
          ],
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: onContact,
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
              label: const Text(
                'Contact Supporter',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.magenta,
                side: const BorderSide(color: AppColors.magenta),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PastCard extends StatelessWidget {
  const _PastCard({
    required this.title,
    required this.imageAsset,
    required this.onOpenFeedback,
  });

  final String title;
  final String imageAsset;
  final VoidCallback onOpenFeedback;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onOpenFeedback,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.ringPink),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  imageAsset,
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 48,
                    height: 48,
                    color: AppColors.softPink,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const Text(
                      'Completed · Leave feedback',
                      style: TextStyle(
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
                color: AppColors.magenta,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.step,
    required this.isLast,
    this.onUpcomingTap,
  });

  final _RequestStep step;
  final bool isLast;
  final VoidCallback? onUpcomingTap;

  @override
  Widget build(BuildContext context) {
    final Color mark;
    final Widget glyph;
    switch (step.state) {
      case _StepState.done:
        mark = const Color(0xFF2F9E6B);
        glyph = const Icon(Icons.check_rounded, size: 14, color: Colors.white);
      case _StepState.current:
        mark = AppColors.magenta;
        glyph = Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
        );
      case _StepState.upcoming:
        mark = Colors.grey.shade400;
        glyph = const SizedBox.shrink();
    }

    final highlight = step.state == _StepState.current;

    return InkWell(
      onTap: onUpcomingTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: EdgeInsets.only(bottom: isLast ? 0 : 4),
        padding: highlight
            ? const EdgeInsets.fromLTRB(8, 8, 8, 8)
            : const EdgeInsets.fromLTRB(8, 2, 8, 2),
        decoration: highlight
            ? BoxDecoration(
                color: AppColors.softPink,
                borderRadius: BorderRadius.circular(12),
              )
            : null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 22,
              child: Column(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: step.state == _StepState.upcoming
                          ? AppColors.white
                          : mark,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: mark,
                        width: step.state == _StepState.upcoming ? 1.6 : 2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: glyph,
                  ),
                  if (!isLast)
                    Container(
                      width: 2,
                      height: 28,
                      margin: const EdgeInsets.only(top: 2),
                      color: step.state == _StepState.done
                          ? const Color(0xFF2F9E6B)
                          : Colors.grey.shade300,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 1, bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.label,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: step.state == _StepState.upcoming
                            ? FontWeight.w600
                            : FontWeight.w800,
                        color: step.state == _StepState.upcoming
                            ? AppColors.textMuted
                            : AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      step.detail,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: step.state == _StepState.current
                            ? AppColors.magenta
                            : AppColors.textMuted,
                        decoration: onUpcomingTap != null
                            ? TextDecoration.underline
                            : null,
                        decorationColor: AppColors.magenta,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
