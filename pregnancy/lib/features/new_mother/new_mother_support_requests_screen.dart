import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'local_support_models.dart';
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
  const NewMotherSupportRequestsScreen({super.key});

  @override
  State<NewMotherSupportRequestsScreen> createState() =>
      _NewMotherSupportRequestsScreenState();
}

class _NewMotherSupportRequestsScreenState
    extends State<NewMotherSupportRequestsScreen> with WidgetsBindingObserver {
  int _tab = 0;
  bool _loading = true;
  List<NmSupportRequest> _requests = const [];

  List<NmSupportRequest> get _ongoing =>
      _requests.where((item) => item.isOngoing).toList();

  List<NmSupportRequest> get _past =>
      _requests.where((item) => item.isPast).toList();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    try {
      final rows = await UserRepository.instance.getMyLocalSupportRequests();
      if (!mounted) return;
      setState(() {
        _requests = [for (final row in rows) NmSupportRequest.fromMap(row)];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _contact(NmSupportRequest request) async {
    final name = request.providerName;
    final initial = name.isEmpty ? 'H' : name[0].toUpperCase();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NewMotherPrivateChatScreen(
          supportRequestId: request.id,
          peerName: name,
          peerInitial: initial,
        ),
      ),
    );
  }

  Future<void> _markReceived(NmSupportRequest request) async {
    if (request.status != 'approved' && request.status != 'delivering') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You can mark this received after it is approved'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NewMotherSupportCompletedScreen(
          requestId: request.id,
          title: request.title,
        ),
      ),
    );
    if (!mounted) return;
    await _load();
  }

  Future<void> _openFeedback(NmSupportRequest request) async {
    if (request.status != 'completed') return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NewMotherSupportCompletedScreen(
          requestId: request.id,
          title: request.title,
          initialRating: request.rating == 0 ? 5 : request.rating,
          initialFeedback: request.feedback,
        ),
      ),
    );
    if (!mounted) return;
    await _load();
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
                      label: 'Ongoing (${_ongoing.length})',
                      selected: _tab == 0,
                      onTap: () => setState(() => _tab = 0),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SegmentChip(
                      label: 'Past (${_past.length})',
                      selected: _tab == 1,
                      onTap: () => setState(() => _tab = 1),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.magenta,
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 36),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.magenta,
                          ),
                        ),
                      )
                    else if (_tab == 0 && _ongoing.isEmpty)
                      const _EmptyRequests(
                        message:
                            'No requests yet. Open an offer and tap Request This Support. You can request as many offers as you need.',
                      )
                    else if (_tab == 1 && _past.isEmpty)
                      const _EmptyRequests(
                        message: 'Finished support will show up here.',
                      )
                    else if (_tab == 0) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          _ongoing.length == 1
                              ? '1 offer requested'
                              : '${_ongoing.length} offers requested',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      for (final request in _ongoing) ...[
                        _OngoingCard(
                          request: request,
                          onContact: () => _contact(request),
                          onMarkReceived: () => _markReceived(request),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ]
                    else
                      for (final request in _past) ...[
                        _PastCard(
                          request: request,
                          onOpenFeedback: () => _openFeedback(request),
                        ),
                        const SizedBox(height: 12),
                      ],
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

class _EmptyRequests extends StatelessWidget {
  const _EmptyRequests({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 48, 12, 24),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 14.5,
          height: 1.4,
          fontWeight: FontWeight.w600,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}

class _OngoingCard extends StatelessWidget {
  const _OngoingCard({
    required this.request,
    required this.onContact,
    required this.onMarkReceived,
  });

  final NmSupportRequest request;
  final VoidCallback onContact;
  final VoidCallback onMarkReceived;

  @override
  Widget build(BuildContext context) {
    final approved = request.status == 'approved';
    final delivering = request.status == 'delivering';
    final moving = approved || delivering;
    final submittedAt = formatSupportStamp(request.createdAtMs);
    final needDay = formatSupportDay(request.needDateMs);
    final steps = [
      _RequestStep(
        label: 'Request submitted',
        detail: submittedAt,
        state: _StepState.done,
      ),
      _RequestStep(
        label: moving
            ? 'Approved by ${request.providerName}'
            : 'Waiting for ${request.providerName}',
        detail: moving
            ? 'The offer owner approved this'
            : 'The person who posted this offer will confirm it',
        state: moving ? _StepState.done : _StepState.current,
      ),
      _RequestStep(
        label: 'Being prepared',
        detail:
            'Needed $needDay · ${request.days} day${request.days == 1 ? '' : 's'}',
        state: delivering
            ? _StepState.done
            : approved
                ? _StepState.current
                : _StepState.upcoming,
      ),
      _RequestStep(
        label: 'On the way',
        detail: delivering
            ? '${request.providerName} is bringing this'
            : 'After they start delivery',
        state: delivering ? _StepState.current : _StepState.upcoming,
      ),
      _RequestStep(
        label: 'Completed',
        detail: moving ? 'Tap when you have received it' : 'After it is approved',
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
                  request.imageAsset,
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
                      request.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      request.summary,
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
                  color: moving ? const Color(0xFFE8F8EF) : AppColors.softPink,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      moving
                          ? Icons.check_circle_rounded
                          : Icons.schedule_rounded,
                      size: 14,
                      color: moving
                          ? const Color(0xFF2F9E6B)
                          : AppColors.magenta,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      request.statusLabel,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: moving
                            ? const Color(0xFF2F9E6B)
                            : AppColors.magenta,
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
              onUpcomingTap: moving && steps[i].label == 'Completed'
                  ? onMarkReceived
                  : null,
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
    required this.request,
    required this.onOpenFeedback,
  });

  final NmSupportRequest request;
  final VoidCallback onOpenFeedback;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: request.status == 'completed' ? onOpenFeedback : null,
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
                  request.imageAsset,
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
                      request.title,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      request.status == 'declined'
                          ? 'Declined'
                          : request.rating > 0
                              ? 'Completed · ${request.rating}★'
                              : 'Completed · Leave feedback',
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
