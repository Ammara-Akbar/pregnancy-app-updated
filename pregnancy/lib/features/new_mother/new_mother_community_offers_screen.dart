import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'new_mother_offer_help_screen.dart';
import 'new_mother_private_chat_screen.dart';

class NewMotherCommunityOffersScreen extends StatefulWidget {
  const NewMotherCommunityOffersScreen({
    super.key,
    this.journeyId = 'new_mother',
    this.showBack = true,
    this.embedded = false,
  });

  final String journeyId;
  final bool showBack;
  final bool embedded;

  @override
  State<NewMotherCommunityOffersScreen> createState() => _OffersState();
}

class _OffersState extends State<NewMotherCommunityOffersScreen> {
  int _tab = 0;
  bool _loading = true;
  List<Map<String, dynamic>> _requests = const [];
  List<Map<String, dynamic>> _offers = const [];

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    UserRepository.instance.markCommunityAlertsSeen(
      journeyId: widget.journeyId,
      screen: 'offers',
    );
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final requests = await UserRepository.instance.getOpenHelpRequests();
      final offers = await UserRepository.instance.getCommunityHelpOffers(
        journeyId: widget.journeyId,
      );
      if (!mounted) return;
      setState(() {
        _requests = requests;
        _offers = offers;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _isMine(Map<String, dynamic> offer) =>
      _uid != null && offer['authorId']?.toString() == _uid;

  bool _isForMe(Map<String, dynamic> offer) =>
      _uid != null && offer['toUserId']?.toString() == _uid;

  List<Map<String, dynamic>> get _visibleOffers {
    if (_tab == 2) {
      return [
        for (final offer in _offers)
          if ((offer['status']?.toString() ?? '') == 'accepted' ||
              (offer['status']?.toString() ?? '') == 'completed')
            if (_isMine(offer) || _isForMe(offer)) offer,
      ];
    }
    return [
      for (final offer in _offers)
        if ((offer['status']?.toString() ?? 'new') == 'new')
          if (_isMine(offer) ||
              _isForMe(offer) ||
              (offer['requestId']?.toString() ?? '').isEmpty)
            offer,
    ];
  }

  String _person(Map<String, dynamic> item, {required bool helper}) {
    final key = helper ? 'authorName' : 'toUserName';
    final fallback = helper ? 'authorName' : 'authorName';
    final raw = helper
        ? item['authorName']
        : (item[key]?.toString().trim().isNotEmpty == true
            ? item[key]
            : item[fallback]);
    final name = raw?.toString().trim() ?? '';
    if (name.isNotEmpty) return name;
    return helper ? 'Helper' : 'Mother';
  }

  String _peerName(Map<String, dynamic> offer) {
    if (_isMine(offer)) return _person(offer, helper: false);
    return _person(offer, helper: true);
  }

  String _when(Map<String, dynamic> request) {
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

  Future<void> _chat(Map<String, dynamic> offer) async {
    final name = _peerName(offer);
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NewMotherPrivateChatScreen(
          offerId: offer['id']?.toString(),
          peerName: name,
          peerInitial: name[0].toUpperCase(),
        ),
      ),
    );
  }

  Future<void> _accept(Map<String, dynamic> offer) async {
    try {
      await UserRepository.instance.acceptHelpOffer(
        offerId: offer['id']?.toString() ?? '',
        journeyId: widget.journeyId,
      );
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      setState(() => _tab = 2);
      await _chat(offer);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  bool _alreadyOffered(String requestId) {
    if (requestId.isEmpty || _uid == null) return false;
    for (final offer in _offers) {
      if (offer['requestId']?.toString() != requestId) continue;
      if (offer['authorId']?.toString() != _uid) continue;
      return true;
    }
    return false;
  }

  Future<void> _offerOn(Map<String, dynamic> request) async {
    final posted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => NewMotherOfferHelpScreen(
          journeyId: widget.journeyId,
          requestId: request['id']?.toString(),
          needId: request['needId']?.toString(),
          requesterName: request['authorName']?.toString(),
        ),
      ),
    );
    if (posted == true) await _load();
  }

  Future<void> _publishOffer() async {
    final posted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => NewMotherOfferHelpScreen(journeyId: widget.journeyId),
      ),
    );
    if (posted == true && mounted) {
      setState(() => _tab = 1);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
          child: Row(
            children: [
              if (widget.showBack && !widget.embedded)
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                ),
              const Expanded(
                child: Text(
                  'Help each other',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              TextButton(
                onPressed: _publishOffer,
                child: const Text(
                  'Offer help',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.magenta,
                  ),
                ),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'See who needs help, or accept an offer someone else posted.',
              style: TextStyle(
                fontSize: 13,
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: Text(
                      i == 0
                          ? 'Needs help'
                          : i == 1
                              ? 'Can help'
                              : 'Active',
                      overflow: TextOverflow.ellipsis,
                    ),
                    selected: _tab == i,
                    onSelected: (_) => setState(() => _tab = i),
                    selectedColor: AppColors.magenta,
                    labelStyle: TextStyle(
                      color: _tab == i ? Colors.white : AppColors.textDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.magenta,
            onRefresh: _load,
            child: _loading
                ? ListView(
                    children: const [
                      SizedBox(height: 80),
                      Center(
                        child: CircularProgressIndicator(
                          color: AppColors.magenta,
                        ),
                      ),
                    ],
                  )
                : _tab == 0
                    ? _requestList()
                    : _offerList(),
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

  Widget _requestList() {
    if (_requests.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: const [
          Text(
            'No open requests from other mothers yet',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: AppColors.textDark,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'When someone asks for meals, groceries, or a visit, it shows up here so you can offer help.',
            textAlign: TextAlign.center,
            style: TextStyle(
              height: 1.4,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
        ],
      );
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 0, 16, widget.embedded ? 120 : 24),
      itemCount: _requests.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final request = _requests[i];
        final name = _person(request, helper: true);
        final need = request['needLabel']?.toString().trim().isNotEmpty == true
            ? request['needLabel'].toString()
            : 'Help';
        final details = request['details']?.toString().trim() ?? '';
        final when = _when(request);
        final requestId = request['id']?.toString() ?? '';
        final sent = _alreadyOffered(requestId);
        return _Card(
          title: name,
          subtitle: need,
          body: details.isEmpty ? 'Asked the community for help.' : details,
          meta: when,
          actionLabel: sent ? 'Offer sent' : 'Offer to help',
          onAction: sent ? null : () => _offerOn(request),
        );
      },
    );
  }

  Widget _offerList() {
    final offers = _visibleOffers;
    if (offers.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            _tab == 1
                ? 'No offers to accept yet'
                : 'No active help yet',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _tab == 1
                ? 'Post an offer, or wait until another mother says what she can help with.'
                : 'Accepted help shows here, with a chat for the two of you.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              height: 1.4,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
        ],
      );
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 0, 16, widget.embedded ? 120 : 24),
      itemCount: offers.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final offer = offers[i];
        final mine = _isMine(offer);
        final labels = offer['optionLabels'];
        final kind = labels is List && labels.isNotEmpty
            ? labels.map((e) => e.toString()).join(', ')
            : (offer['needLabel']?.toString() ?? 'Help');
        final note = offer['note']?.toString().trim() ?? '';
        final status = offer['status']?.toString() ?? 'new';
        final directed = (offer['requestId']?.toString() ?? '').isNotEmpty;
        final title = mine ? 'You' : _person(offer, helper: true);
        final sentTo = offer['toUserName']?.toString().trim() ?? '';
        final meta = mine
            ? (directed
                ? 'Sent to ${sentTo.isEmpty ? 'that mother' : sentTo}'
                : 'Waiting for someone to accept')
            : directed
                ? 'Offered on your request'
                : 'Open to anyone who needs this';
        return _Card(
          title: title,
          subtitle: kind,
          body: note.isEmpty ? 'Happy to help.' : note,
          meta: status == 'completed' ? 'Completed' : meta,
          actionLabel: status == 'new' && !mine
              ? 'Accept'
              : status == 'accepted'
                  ? 'Message'
                  : null,
          onAction: status == 'new' && !mine
              ? () => _accept(offer)
              : status == 'accepted'
                  ? () => _chat(offer)
                  : null,
        );
      },
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.subtitle,
    required this.body,
    required this.meta,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String subtitle;
  final String body;
  final String meta;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.ringPink),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.magenta,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: const TextStyle(color: AppColors.textDark, height: 1.35),
          ),
          if (meta.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              meta,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ],
          if (actionLabel != null) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.magenta,
                  disabledBackgroundColor: AppColors.softPink,
                  disabledForegroundColor: AppColors.magenta,
                ),
                child: Text(actionLabel!),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
