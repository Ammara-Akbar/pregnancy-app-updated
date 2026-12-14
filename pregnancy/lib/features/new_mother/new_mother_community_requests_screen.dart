import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'new_mother_community_help_request_screen.dart';
import 'new_mother_community_request_detail_screen.dart';
import 'new_mother_private_chat_screen.dart';

class _RequestStep {
  const _RequestStep({
    required this.label,
    required this.state,
  });

  final String label;
  final _StepState state;
}

enum _StepState { done, current, upcoming }

/// New-mother only: track my community help requests.
class NewMotherCommunityRequestsScreen extends StatefulWidget {
  const NewMotherCommunityRequestsScreen({
    super.key,
    this.journeyId = 'new_mother',
    this.showBack = true,
    this.embedded = false,
    this.groupNames = const ['My Local Moms Group'],
  });

  final String journeyId;
  final bool showBack;
  final bool embedded;
  final List<String> groupNames;

  @override
  State<NewMotherCommunityRequestsScreen> createState() =>
      _NewMotherCommunityRequestsScreenState();
}

class _NewMotherCommunityRequestsScreenState
    extends State<NewMotherCommunityRequestsScreen> {
  int _tab = 0;
  bool _loading = true;
  List<Map<String, dynamic>> _requests = const [];
  Map<String, List<Map<String, dynamic>>> _offers = const {};
  String? _busyId;

  @override
  void initState() {
    super.initState();
    UserRepository.instance.markCommunityAlertsSeen(
      journeyId: widget.journeyId,
      screen: 'requests',
    );
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final items = await UserRepository.instance.getMyHelpRequests(
        journeyId: widget.journeyId,
      );
      final offers = <String, List<Map<String, dynamic>>>{};
      for (final request in items) {
        if ((request['status']?.toString() ?? 'open') != 'open') continue;
        final id = request['id']?.toString() ?? '';
        if (id.isEmpty) continue;
        offers[id] =
            await UserRepository.instance.getHelpOffersForRequest(id);
      }
      if (!mounted) return;
      setState(() {
        _requests = items;
        _offers = offers;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  bool _isPast(Map<String, dynamic> request) {
    final status = request['status']?.toString() ?? 'open';
    return status == 'completed' || status == 'cancelled';
  }

  List<Map<String, dynamic>> get _ongoing => [
        for (final r in _requests)
          if (!_isPast(r)) r,
      ];

  List<Map<String, dynamic>> get _past => [
        for (final r in _requests)
          if (_isPast(r)) r,
      ];

  String _whenLabel(Map<String, dynamic> request) {
    final start = (request['startMs'] as num?)?.toInt() ?? 0;
    final end = (request['endMs'] as num?)?.toInt() ?? 0;
    if (start <= 0) return '';
    String day(int ms) {
      final d = DateTime.fromMillisecondsSinceEpoch(ms);
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      return '${d.day} ${months[d.month - 1]}';
    }
    if (end <= start) return day(start);
    return '${day(start)} – ${day(end)}';
  }

  IconData _iconForNeed(String needId) {
    return switch (needId) {
      'meals' => Icons.dinner_dining_rounded,
      'groceries' => Icons.shopping_cart_outlined,
      'baby' => Icons.child_care_outlined,
      'errands' => Icons.directions_car_outlined,
      'emotional' => Icons.favorite_border_rounded,
      _ => Icons.volunteer_activism_rounded,
    };
  }

  String _formatWhen(int ms) {
    if (ms <= 0) return '';
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    final period = d.hour >= 12 ? 'PM' : 'AM';
    return '${d.day} ${months[d.month - 1]}, $hour:$minute $period';
  }

  List<_RequestStep> _stepsFor(Map<String, dynamic> request) {
    final status = request['status']?.toString() ?? 'open';
    final created = _formatWhen((request['createdAtMs'] as num?)?.toInt() ?? 0);
    final helper = request['acceptedHelperName']?.toString().trim() ?? '';
    final endMs = (request['endMs'] as num?)?.toInt() ?? 0;

    if (status == 'open') {
      return [
        _RequestStep(
          label: created.isEmpty
              ? 'Request posted'
              : 'Request posted\n$created',
          state: _StepState.done,
        ),
        const _RequestStep(
          label: 'Waiting for offers',
          state: _StepState.current,
        ),
        const _RequestStep(
          label: 'Mark as completed',
          state: _StepState.upcoming,
        ),
      ];
    }

    if (status == 'matched') {
      return [
        _RequestStep(
          label: created.isEmpty
              ? 'Request posted'
              : 'Request posted\n$created',
          state: _StepState.done,
        ),
        _RequestStep(
          label: helper.isEmpty
              ? 'Offer accepted'
              : 'Offer accepted by $helper',
          state: _StepState.done,
        ),
        _RequestStep(
          label: endMs > 0
              ? 'Help window\n${_formatWhen(endMs)}'
              : 'Help in progress',
          state: _StepState.current,
        ),
        const _RequestStep(
          label: 'Mark as completed',
          state: _StepState.upcoming,
        ),
      ];
    }

    return [
      _RequestStep(
        label: created.isEmpty
            ? 'Request posted'
            : 'Request posted\n$created',
        state: _StepState.done,
      ),
      _RequestStep(
        label: helper.isEmpty ? 'Help received' : 'Helped by $helper',
        state: _StepState.done,
      ),
      const _RequestStep(
        label: 'Completed',
        state: _StepState.done,
      ),
    ];
  }

  Future<void> _openChat(Map<String, dynamic> request) async {
    final offerId = request['acceptedOfferId']?.toString() ?? '';
    final helper = request['acceptedHelperName']?.toString().trim().isNotEmpty ==
            true
        ? request['acceptedHelperName'].toString().trim()
        : 'Helper';
    final initial =
        helper.isNotEmpty ? helper[0].toUpperCase() : 'H';
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NewMotherPrivateChatScreen(
          offerId: offerId.isEmpty ? null : offerId,
          peerName: helper,
          peerInitial: initial,
        ),
      ),
    );
  }

  Future<void> _acceptOffer(Map<String, dynamic> offer) async {
    final id = offer['id']?.toString() ?? '';
    if (id.isEmpty || _busyId != null) return;
    setState(() => _busyId = id);
    try {
      await UserRepository.instance.acceptHelpOffer(
        offerId: id,
        journeyId: widget.journeyId,
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _cancel(Map<String, dynamic> request) async {
    final id = request['id']?.toString() ?? '';
    if (id.isEmpty) return;
    try {
      await UserRepository.instance.cancelHelpRequest(requestId: id);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _complete(Map<String, dynamic> request) async {
    final id = request['id']?.toString() ?? '';
    if (id.isEmpty) return;
    try {
      await UserRepository.instance.completeHelpRequest(requestId: id);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _openDetail(Map<String, dynamic> request) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => NewMotherCommunityRequestDetailScreen(
          request: request,
          journeyId: widget.journeyId,
        ),
      ),
    );
    if (changed == true) await _load();
  }

  Future<void> _delete(Map<String, dynamic> request) async {
    final id = request['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final title = request['needLabel']?.toString().trim().isNotEmpty == true
        ? request['needLabel'].toString()
        : 'this request';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this request?'),
        content: Text('$title will be removed from your requests.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.magenta),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await UserRepository.instance.deleteHelpRequest(
        requestId: id,
        journeyId: widget.journeyId,
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _createRequest() async {
    final posted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => NewMotherCommunityHelpRequestScreen(
          journeyId: widget.journeyId,
          groupNames: widget.groupNames,
        ),
      ),
    );
    if (posted == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = _tab == 0 ? _ongoing : _past;
    final body = Column(
      children: [
        if (!widget.embedded)
          _ScreenHeader(
            title: 'My Requests',
            showBack: widget.showBack,
            onBack: () => Navigator.of(context).maybePop(),
          ),
        if (widget.embedded)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'My Requests',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _createRequest,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text(
                    'New request',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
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
            child: _loading
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: 80),
                      Center(
                        child: CircularProgressIndicator(
                          color: AppColors.magenta,
                          strokeWidth: 2.5,
                        ),
                      ),
                    ],
                  )
                : items.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          24,
                          40,
                          24,
                          widget.embedded ? 120 : 24,
                        ),
                        children: [
                          const Icon(
                            Icons.volunteer_activism_outlined,
                            size: 40,
                            color: AppColors.magenta,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _tab == 0
                                ? 'No open requests yet'
                                : 'No past requests yet',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Ask your community for meals, errands, or a kind check-in.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.4,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Center(
                            child: FilledButton(
                              onPressed: _createRequest,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.magenta,
                              ),
                              child: const Text('Request help'),
                            ),
                          ),
                        ],
                      )
                    : ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          widget.embedded ? 120 : 24,
                        ),
                        children: [
                          for (final request in items) ...[
                            if ((request['status']?.toString() ?? '') ==
                                    'matched' ||
                                (request['status']?.toString() ?? '') ==
                                    'completed')
                              _TrackingCard(
                                title: request['needLabel']?.toString() ??
                                    'Help request',
                                icon: _iconForNeed(
                                  request['needId']?.toString() ?? '',
                                ),
                                steps: _stepsFor(request),
                                helperName:
                                    request['acceptedHelperName']?.toString() ??
                                        'Helper',
                                onOpen: () => _openDetail(request),
                                onDelete: () => _delete(request),
                                onMessage: () => _openChat(request),
                                onComplete:
                                    (request['status']?.toString() ?? '') ==
                                            'matched'
                                        ? () => _complete(request)
                                        : null,
                              )
                            else
                              _AwaitingCard(
                                title: request['needLabel']?.toString() ??
                                    'Help request',
                                subtitle: (request['status']?.toString() ?? '') ==
                                        'cancelled'
                                    ? 'You cancelled this request.'
                                    : request['details']
                                                ?.toString()
                                                .trim()
                                                .isNotEmpty ==
                                            true
                                        ? request['details'].toString()
                                        : 'Waiting for someone nearby to offer help.',
                                when: _whenLabel(request),
                                group: request['shareWith']?.toString() ?? '',
                                offers: (request['status']?.toString() ?? 'open') ==
                                        'open'
                                    ? _offers[request['id']?.toString() ?? ''] ??
                                        const []
                                    : const [],
                                busyId: _busyId,
                                icon: _iconForNeed(
                                  request['needId']?.toString() ?? '',
                                ),
                                onAccept: (request['status']?.toString() ?? 'open') ==
                                        'open'
                                    ? _acceptOffer
                                    : null,
                                onCancel: (request['status']?.toString() ?? 'open') ==
                                        'open'
                                    ? () => _cancel(request)
                                    : null,
                                onOpen: () => _openDetail(request),
                                onDelete: () => _delete(request),
                              ),
                            const SizedBox(height: 12),
                          ],
                        ],
                      ),
          ),
        ),
      ],
    );

    if (widget.embedded) return body;
    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(child: body),
    );
  }
}

class _TrackingCard extends StatelessWidget {
  const _TrackingCard({
    required this.title,
    required this.icon,
    required this.steps,
    required this.helperName,
    required this.onMessage,
    required this.onOpen,
    required this.onDelete,
    this.onComplete,
  });

  final String title;
  final IconData icon;
  final List<_RequestStep> steps;
  final String helperName;
  final VoidCallback onMessage;
  final VoidCallback onOpen;
  final VoidCallback onDelete;
  final VoidCallback? onComplete;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(20),
        child: Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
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
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.softPink,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.magenta, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              _RequestMenu(onOpen: onOpen, onDelete: onDelete),
            ],
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < steps.length; i++) ...[
            _TimelineRow(
              step: steps[i],
              isLast: i == steps.length - 1,
            ),
          ],
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: onMessage,
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
              label: Text(
                'Message $helperName',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.iconFamily,
                side: const BorderSide(color: AppColors.iconFamily),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          if (onComplete != null) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: FilledButton(
                onPressed: onComplete,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.magenta,
                ),
                child: const Text(
                  'Mark as completed',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ],
      ),
        ),
      ),
    );
  }
}

class _RequestMenu extends StatelessWidget {
  const _RequestMenu({required this.onOpen, required this.onDelete});

  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Request options',
      onSelected: (value) {
        if (value == 'details') onOpen();
        if (value == 'delete') onDelete();
      },
      itemBuilder: (context) => const [
        PopupMenuItem(value: 'details', child: Text('View details')),
        PopupMenuItem(value: 'delete', child: Text('Delete')),
      ],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.step, required this.isLast});

  final _RequestStep step;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final Color mark;
    final Widget glyph;
    switch (step.state) {
      case _StepState.done:
        mark = const Color(0xFF2E9E6F);
        glyph = const Icon(Icons.check_rounded, size: 14, color: Colors.white);
      case _StepState.current:
        mark = AppColors.iconFamily;
        glyph = Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: AppColors.iconFamily,
            shape: BoxShape.circle,
          ),
        );
      case _StepState.upcoming:
        mark = AppColors.ringPink;
        glyph = const SizedBox.shrink();
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: step.state == _StepState.done
                        ? mark
                        : Colors.transparent,
                    border: Border.all(
                      color: mark,
                      width: step.state == _StepState.upcoming ? 1.6 : 2,
                    ),
                  ),
                  child: glyph,
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: step.state == _StepState.done
                          ? const Color(0xFF2E9E6F).withValues(alpha: 0.35)
                          : AppColors.ringPink,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: Text(
                step.label,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.35,
                  fontWeight: step.state == _StepState.upcoming
                      ? FontWeight.w600
                      : FontWeight.w700,
                  color: step.state == _StepState.upcoming
                      ? AppColors.textMuted
                      : AppColors.textDark,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AwaitingCard extends StatelessWidget {
  const _AwaitingCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.when,
    required this.group,
    required this.offers,
    required this.busyId,
    required this.onOpen,
    required this.onDelete,
    this.onAccept,
    this.onCancel,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String when;
  final String group;
  final List<Map<String, dynamic>> offers;
  final String? busyId;
  final VoidCallback onOpen;
  final VoidCallback onDelete;
  final void Function(Map<String, dynamic> offer)? onAccept;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final meta = [
      if (when.isNotEmpty) when,
      if (group.trim().isNotEmpty) group.trim(),
    ].join(' · ');
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(18),
        child: Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 4, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.ringPink),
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
                  color: AppColors.softPink,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.iconFamily, size: 22),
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
                    if (meta.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        meta,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.magenta,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              _RequestMenu(onOpen: onOpen, onDelete: onDelete),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 13,
              height: 1.35,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          if (offers.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'Offers',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            for (final offer in offers) ...[
              _OfferRow(
                offer: offer,
                busy: busyId == offer['id']?.toString(),
                onAccept: onAccept == null ? null : () => onAccept!(offer),
              ),
              const SizedBox(height: 8),
            ],
          ],
          if (onCancel != null) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: onCancel,
                child: const Text(
                  'Cancel request',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
        ),
      ),
    );
  }
}

class _OfferRow extends StatelessWidget {
  const _OfferRow({
    required this.offer,
    required this.busy,
    this.onAccept,
  });

  final Map<String, dynamic> offer;
  final bool busy;
  final VoidCallback? onAccept;

  @override
  Widget build(BuildContext context) {
    final name = offer['authorName']?.toString().trim().isNotEmpty == true
        ? offer['authorName'].toString()
        : 'A community member';
    final note = offer['note']?.toString().trim() ?? '';
    final accepted = offer['status']?.toString() == 'accepted';
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppColors.softPink,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                if (note.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    note,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (accepted)
            const Text(
              'Accepted',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.magenta,
              ),
            )
          else if (onAccept != null)
            TextButton(
              onPressed: busy ? null : onAccept,
              child: busy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text(
                      'Accept',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
            ),
        ],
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

class _ScreenHeader extends StatelessWidget {
  const _ScreenHeader({
    required this.title,
    required this.showBack,
    required this.onBack,
  });

  final String title;
  final bool showBack;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
      child: SizedBox(
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            if (showBack)
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: onBack,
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
    );
  }
}
