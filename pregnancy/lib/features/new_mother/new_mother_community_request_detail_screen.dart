import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'new_mother_private_chat_screen.dart';

/// Full view of one help request the signed-in mother posted.
class NewMotherCommunityRequestDetailScreen extends StatefulWidget {
  const NewMotherCommunityRequestDetailScreen({
    super.key,
    required this.request,
    required this.journeyId,
  });

  final Map<String, dynamic> request;
  final String journeyId;

  @override
  State<NewMotherCommunityRequestDetailScreen> createState() =>
      _NewMotherCommunityRequestDetailScreenState();
}

class _NewMotherCommunityRequestDetailScreenState
    extends State<NewMotherCommunityRequestDetailScreen> {
  late Map<String, dynamic> _request;
  List<Map<String, dynamic>> _offers = const [];
  bool _loadingOffers = true;
  String? _busyId;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _request = Map<String, dynamic>.from(widget.request);
    _loadOffers();
  }

  String get _id => _request['id']?.toString() ?? '';
  String get _status => _request['status']?.toString() ?? 'open';

  Future<void> _loadOffers() async {
    if (_id.isEmpty) {
      setState(() => _loadingOffers = false);
      return;
    }
    final offers = await UserRepository.instance.getHelpOffersForRequest(_id);
    if (!mounted) return;
    setState(() {
      _offers = offers;
      _loadingOffers = false;
    });
  }

  String _whenLabel() {
    final start = (_request['startMs'] as num?)?.toInt() ?? 0;
    final end = (_request['endMs'] as num?)?.toInt() ?? 0;
    if (start <= 0) return 'No dates set';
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

  String _statusLabel() {
    return switch (_status) {
      'matched' => 'Help accepted',
      'completed' => 'Completed',
      'cancelled' => 'Cancelled',
      _ => 'Open',
    };
  }

  Future<void> _accept(Map<String, dynamic> offer) async {
    final id = offer['id']?.toString() ?? '';
    if (id.isEmpty || _busyId != null) return;
    setState(() => _busyId = id);
    try {
      await UserRepository.instance.acceptHelpOffer(
        offerId: id,
        journeyId: widget.journeyId,
      );
      _changed = true;
      setState(() {
        _request['status'] = 'matched';
        _request['acceptedOfferId'] = id;
        _request['acceptedHelperName'] = offer['authorName']?.toString() ?? '';
        _request['acceptedHelperId'] = offer['authorId']?.toString() ?? '';
      });
      await _loadOffers();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _complete() async {
    if (_id.isEmpty) return;
    try {
      await UserRepository.instance.completeHelpRequest(requestId: _id);
      _changed = true;
      if (!mounted) return;
      setState(() => _request['status'] = 'completed');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _delete() async {
    if (_id.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this request?'),
        content: const Text(
          'It will be removed from your requests and from the community.',
        ),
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
        requestId: _id,
        journeyId: widget.journeyId,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _openChat() async {
    final offerId = _request['acceptedOfferId']?.toString() ?? '';
    final helper = _request['acceptedHelperName']?.toString().trim();
    final name = helper != null && helper.isNotEmpty ? helper : 'Helper';
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NewMotherPrivateChatScreen(
          offerId: offerId.isEmpty ? null : offerId,
          peerName: name,
          peerInitial: name[0].toUpperCase(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = _request['needLabel']?.toString().trim().isNotEmpty == true
        ? _request['needLabel'].toString()
        : 'Help request';
    final details = _request['details']?.toString().trim() ?? '';
    final group = _request['shareWith']?.toString().trim() ?? '';
    final helper = _request['acceptedHelperName']?.toString().trim() ?? '';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        backgroundColor: AppColors.softPink,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(_changed),
                      icon: const Icon(Icons.arrow_back_rounded),
                      color: AppColors.textDark,
                    ),
                    const Expanded(
                      child: Text(
                        'Request details',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _delete,
                      tooltip: 'Delete request',
                      icon: const Icon(Icons.delete_outline_rounded),
                      color: AppColors.textDark,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.ringPink),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.softPink,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  _statusLabel(),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.magenta,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _DetailLine(
                            icon: Icons.calendar_month_rounded,
                            label: _whenLabel(),
                          ),
                          if (group.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            _DetailLine(
                              icon: Icons.groups_outlined,
                              label: group,
                            ),
                          ],
                          if (helper.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            _DetailLine(
                              icon: Icons.person_outline_rounded,
                              label: 'Helping: $helper',
                            ),
                          ],
                          const SizedBox(height: 14),
                          const Text(
                            'Note',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            details.isEmpty
                                ? 'No extra note was added.'
                                : details,
                            style: const TextStyle(
                              fontSize: 14.5,
                              height: 1.4,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Offers',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_loadingOffers)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.magenta,
                            strokeWidth: 2.4,
                          ),
                        ),
                      )
                    else if (_offers.isEmpty)
                      const Text(
                        'No one has offered help yet.',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      )
                    else
                      for (final offer in _offers) ...[
                        _OfferTile(
                          offer: offer,
                          busy: _busyId == offer['id']?.toString(),
                          canAccept: _status == 'open',
                          onAccept: () => _accept(offer),
                        ),
                        const SizedBox(height: 8),
                      ],
                    const SizedBox(height: 16),
                    if (_status == 'matched') ...[
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton.icon(
                          onPressed: _openChat,
                          icon: const Icon(Icons.chat_bubble_outline_rounded),
                          label: Text(
                            helper.isEmpty
                                ? 'Message helper'
                                : 'Message $helper',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.magenta,
                            side: const BorderSide(color: AppColors.magenta),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          onPressed: _complete,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.magenta,
                          ),
                          child: const Text(
                            'Mark as completed',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: _delete,
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: const Text('Delete request'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textDark,
                          side: const BorderSide(color: AppColors.ringPink),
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

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.magenta),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
        ),
      ],
    );
  }
}

class _OfferTile extends StatelessWidget {
  const _OfferTile({
    required this.offer,
    required this.busy,
    required this.canAccept,
    required this.onAccept,
  });

  final Map<String, dynamic> offer;
  final bool busy;
  final bool canAccept;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final name = offer['authorName']?.toString().trim().isNotEmpty == true
        ? offer['authorName'].toString()
        : 'A community member';
    final note = offer['note']?.toString().trim() ?? '';
    final accepted = offer['status']?.toString() == 'accepted';
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.ringPink),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              note,
              style: const TextStyle(
                fontSize: 13,
                height: 1.35,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ],
          if (accepted)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                'Accepted',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.magenta,
                ),
              ),
            )
          else if (canAccept)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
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
            ),
        ],
      ),
    );
  }
}
