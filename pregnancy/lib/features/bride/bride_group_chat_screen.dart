import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../new_mother/community_help_card.dart';
import '../new_mother/new_mother_community_offers_screen.dart';
import '../new_mother/new_mother_community_requests_screen.dart';
import '../new_mother/new_mother_offer_help_screen.dart';
import '../new_mother/new_mother_private_chat_screen.dart';

class BrideGroupChatScreen extends StatefulWidget {
  const BrideGroupChatScreen({
    super.key,
    required this.journeyId,
    required this.groupId,
    required this.title,
    this.imageAsset,
    this.membersLabel,
  });

  final String journeyId;
  final String groupId;
  final String title;
  final String? imageAsset;
  final String? membersLabel;

  @override
  State<BrideGroupChatScreen> createState() => _BrideGroupChatScreenState();
}

class _BrideGroupChatScreenState extends State<BrideGroupChatScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  Map<String, dynamic>? _replyTo;
  int _lastCount = 0;
  int _lastReadMs = 0;
  List<Map<String, dynamic>> _members = const [];
  final List<Map<String, dynamic>> _pending = [];
  final Set<String> _hiddenIds = {};

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    UserRepository.instance.setCommunityGroupJoined(
      journeyId: widget.journeyId,
      groupId: widget.groupId,
      joined: true,
    );
    UserRepository.instance.markCommunityGroupOpened(groupId: widget.groupId);
    UserRepository.instance.markCommunityAlertsSeen(
      journeyId: widget.journeyId,
      screen: 'groups',
      sourceId: widget.groupId,
    );
    _loadMembers();
    _loadHidden();
  }

  Future<void> _loadHidden() async {
    try {
      final ids = await UserRepository.instance.getHiddenCommunityMessageIds(
        journeyId: widget.journeyId,
        groupId: widget.groupId,
      );
      if (!mounted) return;
      setState(() {
        _hiddenIds
          ..clear()
          ..addAll(ids);
      });
    } catch (_) {}
  }

  Future<void> _loadMembers() async {
    try {
      final members = await UserRepository.instance.getCommunityGroupMembers(
        groupId: widget.groupId,
      );
      if (!mounted) return;
      setState(() => _members = members);
    } catch (_) {}
  }

  @override
  void dispose() {
    UserRepository.instance.markCommunityGroupOpened(groupId: widget.groupId);
    UserRepository.instance.markCommunityAlertsSeen(
      journeyId: widget.journeyId,
      screen: 'groups',
      sourceId: widget.groupId,
    );
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
      );
    });
  }

  void _markReadFromMessages(List<Map<String, dynamic>> messages) {
    final lastMs = messages.isEmpty
        ? DateTime.now().millisecondsSinceEpoch
        : ((messages.last['createdAtMs'] as num?)?.toInt() ??
            DateTime.now().millisecondsSinceEpoch);
    if (lastMs <= _lastReadMs) return;
    _lastReadMs = lastMs;
    UserRepository.instance.markCommunityGroupOpened(
      groupId: widget.groupId,
      openedAtMs: lastMs,
    );
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final reply = _replyTo;
    final tempId = 'local_${DateTime.now().microsecondsSinceEpoch}';
    final pending = <String, dynamic>{
      'id': tempId,
      'text': text,
      'authorId': _uid ?? '',
      'authorName': 'You',
      'authorInitials': 'You',
      'authorColorHex': '#C24D7F',
      'createdAtMs': DateTime.now().millisecondsSinceEpoch,
      'pending': true,
      if (reply?['id'] != null) 'replyToId': reply!['id']?.toString(),
      if (reply?['text'] != null) 'replyToText': reply!['text']?.toString(),
      if (reply?['authorName'] != null)
        'replyToAuthorName': reply!['authorName']?.toString(),
    };

    _controller.clear();
    HapticFeedback.lightImpact();
    setState(() {
      _replyTo = null;
      _pending.add(pending);
    });
    _scrollToBottom();

    try {
      await UserRepository.instance.sendCommunityGroupMessage(
        journeyId: widget.journeyId,
        groupId: widget.groupId,
        text: text,
        replyToId: reply?['id']?.toString(),
        replyToText: reply?['text']?.toString(),
        replyToAuthorName: reply?['authorName']?.toString(),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _pending.removeWhere((m) => m['id'] == tempId);
        _replyTo = reply;
      });
      _controller
        ..text = text
        ..selection = TextSelection.collapsed(offset: text.length);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  bool _isPendingConfirmed(
    Map<String, dynamic> local,
    List<Map<String, dynamic>> server,
  ) {
    final localText = local['text']?.toString() ?? '';
    final localMs = (local['createdAtMs'] as num?)?.toInt() ?? 0;
    return server.any((remote) {
      final sameAuthor = remote['authorId']?.toString() == _uid;
      final sameText = remote['text']?.toString() == localText;
      final remoteMs = (remote['createdAtMs'] as num?)?.toInt() ?? 0;
      return sameAuthor &&
          sameText &&
          (remoteMs == 0 || (remoteMs - localMs).abs() < 120000);
    });
  }

  List<Map<String, dynamic>> _mergedMessages(
    List<Map<String, dynamic>> server,
  ) {
    List<Map<String, dynamic>> base;
    if (_pending.isEmpty) {
      base = server;
    } else {
      final pending = _pending
          .where((local) => !_isPendingConfirmed(local, server))
          .toList(growable: false);
      base = pending.isEmpty ? server : [...server, ...pending];
    }
    if (_hiddenIds.isEmpty) return base;
    return [
      for (final m in base)
        if (!_hiddenIds.contains(m['id']?.toString())) m,
    ];
  }

  void _prunePending(List<Map<String, dynamic>> server) {
    if (_pending.isEmpty) return;
    final next = _pending
        .where((local) => !_isPendingConfirmed(local, server))
        .toList();
    if (next.length == _pending.length) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _pending
          ..clear()
          ..addAll(next);
      });
    });
  }

  String _timeLabel(int? ms) {
    if (ms == null) return '';
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }

  String _dayLabel(int? ms) {
    if (ms == null) return '';
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(dt.year, dt.month, dt.day);
    if (day == today) return 'Today';
    if (day == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  bool _sameDay(int? a, int? b) {
    if (a == null || b == null) return false;
    final da = DateTime.fromMillisecondsSinceEpoch(a);
    final db = DateTime.fromMillisecondsSinceEpoch(b);
    return da.year == db.year && da.month == db.month && da.day == db.day;
  }

  bool _isHelpCard(Map<String, dynamic> message) {
    final kind = message['cardKind']?.toString() ?? '';
    return kind == 'help_request' || kind == 'help_offer';
  }

  Future<void> _openPostedCard(Map<String, dynamic> message) async {
    final kind = message['cardKind']?.toString() ?? '';
    final id = message['cardId']?.toString() ?? '';
    if (id.isEmpty) return;
    final mine = message['authorId']?.toString() == _uid;
    final page = kind == 'help_request' && mine
        ? NewMotherCommunityRequestsScreen(
            journeyId: widget.journeyId,
            focusId: id,
          )
        : NewMotherCommunityOffersScreen(
            journeyId: widget.journeyId,
            focusId: id,
            initialTab: kind == 'help_offer' ? 1 : 0,
          );
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => page),
    );
  }

  Future<void> _runPostedCardAction(Map<String, dynamic> message) async {
    final kind = message['cardKind']?.toString() ?? '';
    final id = message['cardId']?.toString() ?? '';
    if (id.isEmpty) return;
    if (kind == 'help_request') {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => NewMotherOfferHelpScreen(
            journeyId: widget.journeyId,
            requestId: id,
            needId: message['cardNeedId']?.toString(),
            requesterName: message['cardPeerName']?.toString(),
          ),
        ),
      );
      return;
    }
    try {
      await UserRepository.instance.acceptHelpOffer(
        offerId: id,
        journeyId: widget.journeyId,
      );
      if (!mounted) return;
      await _messagePostedCard(message);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _messagePostedCard(Map<String, dynamic> message) async {
    final peerId = message['authorId']?.toString() ?? '';
    if (peerId.isEmpty || peerId == _uid) return;
    final name = message['cardPeerName']?.toString().trim().isNotEmpty == true
        ? message['cardPeerName'].toString().trim()
        : (message['authorName']?.toString() ?? 'Mother');
    final kind = message['cardKind']?.toString() ?? '';
    final id = message['cardId']?.toString() ?? '';
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NewMotherPrivateChatScreen(
          offerId: kind == 'help_offer' ? id : null,
          helpRequestId: kind == 'help_request' ? id : null,
          peerId: peerId,
          peerName: name,
          peerInitial: name[0].toUpperCase(),
        ),
      ),
    );
  }

  void _setReply(Map<String, dynamic> message) {
    if (message['deletedForEveryone'] == true) return;
    if (message['pending'] == true) return;
    final id = message['id']?.toString() ?? '';
    if (id.startsWith('local_')) return;
    HapticFeedback.selectionClick();
    setState(() => _replyTo = message);
  }

  Future<void> _deleteForMe(Map<String, dynamic> message) async {
    final id = message['id']?.toString() ?? '';
    if (id.isEmpty) return;

    setState(() => _hiddenIds.add(id));
    if (_replyTo?['id']?.toString() == id) {
      setState(() => _replyTo = null);
    }

    if (message['pending'] == true || id.startsWith('local_')) {
      setState(() => _pending.removeWhere((m) => m['id'] == id));
      return;
    }

    try {
      await UserRepository.instance.hideCommunityMessageForMe(
        journeyId: widget.journeyId,
        groupId: widget.groupId,
        messageId: id,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _hiddenIds.remove(id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _deleteForEveryone(Map<String, dynamic> message) async {
    final id = message['id']?.toString() ?? '';
    if (id.isEmpty || message['pending'] == true || id.startsWith('local_')) {
      return;
    }
    if (message['authorId']?.toString() != _uid) return;

    try {
      await UserRepository.instance.deleteCommunityMessageForEveryone(
        groupId: widget.groupId,
        messageId: id,
      );
      if (_replyTo?['id']?.toString() == id && mounted) {
        setState(() => _replyTo = null);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  void _showMessageActions(Map<String, dynamic> message) {
    final isMe = message['authorId']?.toString() == _uid;
    final deleted = message['deletedForEveryone'] == true;
    final pending = message['pending'] == true ||
        (message['id']?.toString() ?? '').startsWith('local_');
    final canDeleteEveryone = isMe && !deleted && !pending;

    HapticFeedback.mediumImpact();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: AppColors.mistPink,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                if (!deleted && !pending)
                  ListTile(
                    leading: const Icon(
                      Icons.reply_rounded,
                      color: AppColors.magenta,
                    ),
                    title: const Text(
                      'Reply',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      _setReply(message);
                    },
                  ),
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.textDark,
                  ),
                  title: const Text(
                    'Delete for me',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text('Remove this message from your chat'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _deleteForMe(message);
                  },
                ),
                if (canDeleteEveryone)
                  ListTile(
                    leading: const Icon(
                      Icons.delete_forever_rounded,
                      color: Color(0xFFC24D4D),
                    ),
                    title: const Text(
                      'Delete for everyone',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFC24D4D),
                      ),
                    ),
                    subtitle: const Text(
                      'Remove this message for all group members',
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      _deleteForEveryone(message);
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.close_rounded),
                  title: const Text(
                    'Cancel',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onTap: () => Navigator.pop(ctx),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showMembersSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.mistPink,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  '${widget.title} · members',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _members.isEmpty
                      ? (widget.membersLabel ?? 'Public group')
                      : '${_members.length} online in chat',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 14),
                if (_members.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'Members will appear here after joining.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * 0.45,
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _members.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final m = _members[index];
                        final isMe = m['uid']?.toString() == _uid;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: _ProfileAvatar(
                            initials: m['authorInitials']?.toString() ?? '?',
                            colorHex: m['authorColorHex']?.toString(),
                            size: 42,
                          ),
                          title: Text(
                            '${m['displayName']}${isMe ? ' (You)' : ''}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                          subtitle: Text(
                            isMe ? 'You' : 'Group member',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final subtitle = _members.isEmpty
        ? (widget.membersLabel ?? 'Group chat')
        : '${_members.length} ${_members.length == 1 ? 'member' : 'members'} · tap for info';

    return Scaffold(
      backgroundColor: const Color(0xFFF7E9EE),
      appBar: AppBar(
        backgroundColor: AppColors.softPink,
        elevation: 0,
        foregroundColor: AppColors.textDark,
        titleSpacing: 0,
        title: InkWell(
          onTap: _showMembersSheet,
          borderRadius: BorderRadius.circular(12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.mistPink),
                ),
                clipBehavior: Clip.antiAlias,
                child: widget.imageAsset == null || widget.imageAsset!.isEmpty
                    ? const Icon(Icons.groups_rounded, color: AppColors.magenta)
                    : Image.asset(
                        widget.imageAsset!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, error, stack) => const Icon(
                          Icons.groups_rounded,
                          color: AppColors.magenta,
                        ),
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            onPressed: _showMembersSheet,
            icon: const Icon(Icons.groups_rounded),
            tooltip: 'Members',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: UserRepository.instance.watchCommunityGroupMessages(
                groupId: widget.groupId,
              ),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        UserRepository.instance.messageFor(snapshot.error!),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.magenta,
                      ),
                    );
                  }
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No messages yet.\nSay hello to the group!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                    ),
                  );
                }

                final server = snapshot.data!;
                _prunePending(server);
                final messages = _mergedMessages(server);
                _markReadFromMessages(server);
                if (messages.length != _lastCount) {
                  _lastCount = messages.length;
                  _scrollToBottom();
                }

                if (messages.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No messages yet.\nSay hello to the group!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final prev = index > 0 ? messages[index - 1] : null;
                    final authorId = message['authorId']?.toString() ?? '';
                    final isMe = authorId == _uid;
                    final showDayChip = prev == null ||
                        !_sameDay(
                          (prev['createdAtMs'] as num?)?.toInt(),
                          (message['createdAtMs'] as num?)?.toInt(),
                        );
                    final isFirstInStreak = prev == null ||
                        prev['authorId']?.toString() != authorId;

                    if (_isHelpCard(message)) {
                      final mine = authorId == _uid;
                      return Column(
                        children: [
                          if (showDayChip)
                            _DayChip(
                              label: _dayLabel(
                                (message['createdAtMs'] as num?)?.toInt(),
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                            child: message['cardKind']?.toString() ==
                                    'help_request'
                                ? CommunityRequestCard(
                                    title: message['cardSubtitle']
                                                ?.toString()
                                                .trim()
                                                .isNotEmpty ==
                                            true
                                        ? message['cardSubtitle'].toString()
                                        : 'Help request',
                                    subtitle:
                                        message['cardBody']?.toString() ?? '',
                                    icon: helpNeedIcon(
                                      message['cardNeedId']?.toString() ?? '',
                                    ),
                                    meta: message['cardMeta']?.toString() ?? '',
                                    onTap: () => _openPostedCard(message),
                                    children: [
                                      if (!mine) ...[
                                        const SizedBox(height: 10),
                                        Padding(
                                          padding: const EdgeInsets.only(right: 10),
                                          child: SizedBox(
                                            width: double.infinity,
                                            child: OutlinedButton.icon(
                                              onPressed: () =>
                                                  _messagePostedCard(message),
                                              icon: const Icon(
                                                Icons.chat_bubble_outline_rounded,
                                                size: 18,
                                              ),
                                              label: const Text('Message'),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor: AppColors.magenta,
                                                side: const BorderSide(
                                                  color: AppColors.magenta,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        if ((message['cardAction']?.toString() ?? '')
                                            .isNotEmpty) ...[
                                          const SizedBox(height: 8),
                                          Padding(
                                            padding: const EdgeInsets.only(right: 10),
                                            child: SizedBox(
                                              width: double.infinity,
                                              child: FilledButton(
                                                onPressed: () =>
                                                    _runPostedCardAction(message),
                                                style: FilledButton.styleFrom(
                                                  backgroundColor: AppColors.magenta,
                                                ),
                                                child: Text(
                                                  message['cardAction'].toString(),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ],
                                  )
                                : CommunityHelpCard(
                                    title: message['cardTitle']?.toString() ??
                                        'Help',
                                    subtitle: message['cardSubtitle']
                                            ?.toString() ??
                                        'Help',
                                    body: message['cardBody']?.toString() ?? '',
                                    meta: message['cardMeta']?.toString() ?? '',
                                    actionLabel: mine
                                        ? null
                                        : message['cardAction']?.toString(),
                                    onAction: mine
                                        ? null
                                        : () => _runPostedCardAction(message),
                                    onMessage: mine
                                        ? null
                                        : () => _messagePostedCard(message),
                                    onTap: () => _openPostedCard(message),
                                  ),
                          ),
                        ],
                      );
                    }

                    return Column(
                      children: [
                        if (showDayChip)
                          _DayChip(
                            label: _dayLabel(
                              (message['createdAtMs'] as num?)?.toInt(),
                            ),
                          ),
                        _MessageRow(
                          message: message,
                          isMe: isMe,
                          showName: !isMe && isFirstInStreak,
                          showAvatar: true,
                          tightTop: !isFirstInStreak && !showDayChip,
                          timeLabel: _timeLabel(
                            (message['createdAtMs'] as num?)?.toInt(),
                          ),
                          onReply: () => _setReply(message),
                          onLongPress: () => _showMessageActions(message),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
          if (_replyTo != null)
            Container(
              width: double.infinity,
              color: AppColors.white,
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 8),
              child: Row(
                children: [
                  _ProfileAvatar(
                    initials: _replyTo!['authorInitials']?.toString() ?? '?',
                    colorHex: _replyTo!['authorColorHex']?.toString(),
                    size: 28,
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 3,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.magenta,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Replying to ${_replyTo!['authorName'] ?? 'member'}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.magenta,
                          ),
                        ),
                        Text(
                          _replyTo!['text']?.toString() ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _replyTo = null),
                    icon: const Icon(Icons.close_rounded),
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              decoration: const BoxDecoration(
                color: AppColors.white,
                border: Border(top: BorderSide(color: AppColors.mistPink)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Message',
                        filled: true,
                        fillColor: AppColors.softPink,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: AppColors.magenta,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _send,
                      child: const Padding(
                        padding: EdgeInsets.all(12),
                        child: Icon(
                          Icons.send_rounded,
                          color: AppColors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    if (label.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.mistPink),
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.initials,
    this.colorHex,
    this.size = 34,
  });

  final String initials;
  final String? colorHex;
  final double size;

  Color get _color {
    final hex = (colorHex ?? '#C24D7F').replaceFirst('#', '');
    final value = int.tryParse(hex.length == 6 ? 'FF$hex' : hex, radix: 16);
    return value == null ? AppColors.magenta : Color(value);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _color,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Text(
        initials.isEmpty ? '?' : initials,
        style: TextStyle(
          color: AppColors.white,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.34,
        ),
      ),
    );
  }
}

class _SwipeToReply extends StatefulWidget {
  const _SwipeToReply({
    required this.enabled,
    required this.onReply,
    required this.child,
  });

  final bool enabled;
  final VoidCallback onReply;
  final Widget child;

  @override
  State<_SwipeToReply> createState() => _SwipeToReplyState();
}

class _SwipeToReplyState extends State<_SwipeToReply> {
  static const _maxDrag = 72.0;
  static const _trigger = 48.0;

  double _dx = 0;
  bool _triggered = false;

  void _reset() {
    setState(() {
      _dx = 0;
      _triggered = false;
    });
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!widget.enabled) return;
    final next = (_dx + details.delta.dx).clamp(0.0, _maxDrag);
    setState(() => _dx = next);
    if (!_triggered && _dx >= _trigger) {
      _triggered = true;
      HapticFeedback.selectionClick();
    }
  }

  void _onDragEnd(DragEndDetails details) {
    if (!widget.enabled) {
      _reset();
      return;
    }
    if (_dx >= _trigger || _triggered) {
      widget.onReply();
    }
    _reset();
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_dx / _trigger).clamp(0.0, 1.0);
    return GestureDetector(
      onHorizontalDragUpdate: widget.enabled ? _onDragUpdate : null,
      onHorizontalDragEnd: widget.enabled ? _onDragEnd : null,
      onHorizontalDragCancel: _reset,
      behavior: HitTestBehavior.translucent,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          if (widget.enabled)
            Opacity(
              opacity: progress,
              child: Transform.scale(
                scale: 0.7 + (0.3 * progress),
                child: const Padding(
                  padding: EdgeInsets.only(left: 10),
                  child: Icon(
                    Icons.reply_rounded,
                    color: AppColors.magenta,
                    size: 26,
                  ),
                ),
              ),
            ),
          Transform.translate(
            offset: Offset(_dx, 0),
            child: widget.child,
          ),
        ],
      ),
    );
  }
}

class _MessageRow extends StatelessWidget {
  const _MessageRow({
    required this.message,
    required this.isMe,
    required this.showName,
    required this.showAvatar,
    required this.tightTop,
    required this.timeLabel,
    required this.onReply,
    required this.onLongPress,
  });

  final Map<String, dynamic> message;
  final bool isMe;
  final bool showName;
  final bool showAvatar;
  final bool tightTop;
  final String timeLabel;
  final VoidCallback onReply;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final deleted = message['deletedForEveryone'] == true;
    final pending = message['pending'] == true ||
        (message['id']?.toString() ?? '').startsWith('local_');
    final canReply = !deleted && !pending;
    final replyText = message['replyToText']?.toString() ?? '';
    final replyAuthor = message['replyToAuthorName']?.toString() ?? '';
    final hasReply = !deleted && replyText.isNotEmpty;
    final avatar = _ProfileAvatar(
      initials: message['authorInitials']?.toString() ?? '?',
      colorHex: message['authorColorHex']?.toString(),
      size: 34,
    );

    final bubble = Flexible(
      child: GestureDetector(
        onLongPress: onLongPress,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.72,
          ),
          child: Container(
            margin: EdgeInsets.only(top: tightTop ? 2 : 8, bottom: 2),
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
            decoration: BoxDecoration(
              color: isMe ? const Color(0xFFF8D6E4) : AppColors.white,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(14),
                topRight: const Radius.circular(14),
                bottomLeft: Radius.circular(isMe ? 14 : 4),
                bottomRight: Radius.circular(isMe ? 4 : 14),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment:
                  isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (showName)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      message['authorName']?.toString() ?? 'Member',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _parseColor(
                          message['authorColorHex']?.toString(),
                        ),
                      ),
                    ),
                  ),
                if (hasReply) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    margin: const EdgeInsets.only(bottom: 6),
                    decoration: BoxDecoration(
                      color: AppColors.softPink.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(8),
                      border: const Border(
                        left: BorderSide(color: AppColors.magenta, width: 3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          replyAuthor.isEmpty ? 'Reply' : replyAuthor,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.magenta,
                          ),
                        ),
                        Text(
                          replyText,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (deleted)
                  const Text(
                    'This message was deleted',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.35,
                      fontStyle: FontStyle.italic,
                      color: AppColors.textMuted,
                    ),
                  )
                else
                  Text(
                    message['text']?.toString() ?? '',
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.35,
                      color: AppColors.textDark,
                    ),
                  ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (timeLabel.isNotEmpty)
                      Text(
                        timeLabel,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    if (canReply) ...[
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: onReply,
                        borderRadius: BorderRadius.circular(8),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 2,
                            vertical: 1,
                          ),
                          child: Text(
                            'Reply',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.magenta,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isMe) ...[
            SizedBox(
              width: 34,
              child: showAvatar ? avatar : const SizedBox.shrink(),
            ),
            const SizedBox(width: 6),
            bubble,
          ] else ...[
            bubble,
            const SizedBox(width: 6),
            SizedBox(
              width: 34,
              child: showAvatar ? avatar : const SizedBox.shrink(),
            ),
          ],
        ],
      ),
    );

    return _SwipeToReply(
      enabled: canReply,
      onReply: onReply,
      child: row,
    );
  }

  Color _parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return AppColors.magenta;
    final cleaned = hex.replaceFirst('#', '');
    final value =
        int.tryParse(cleaned.length == 6 ? 'FF$cleaned' : cleaned, radix: 16);
    return value == null ? AppColors.magenta : Color(value);
  }
}
