import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

class _ChatMessage {
  const _ChatMessage({
    required this.text,
    required this.time,
    required this.isMine,
  });

  final String text;
  final String time;
  final bool isMine;
}

/// New-mother only: 1:1 chat for community help offers/requests.
class NewMotherPrivateChatScreen extends StatefulWidget {
  const NewMotherPrivateChatScreen({
    super.key,
    this.offerId,
    this.supportRequestId,
    this.peerName = 'Helper',
    this.peerInitial = 'H',
    this.peerAvatarAsset = 'assets/images/bride_community_avatar1.png',
    this.peerAvatarColor = const Color(0xFFE8A0B8),
    this.online = true,
  });

  final String? offerId;
  final String? supportRequestId;
  final String peerName;
  final String peerInitial;
  final String peerAvatarAsset;
  final Color peerAvatarColor;
  final bool online;

  @override
  State<NewMotherPrivateChatScreen> createState() =>
      _NewMotherPrivateChatScreenState();
}

class _NewMotherPrivateChatScreenState
    extends State<NewMotherPrivateChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _favorited = false;
  bool _sending = false;
  StreamSubscription<List<Map<String, dynamic>>>? _sub;
  List<_ChatMessage> _messages = const [];

  String? get _offerId {
    final id = widget.offerId?.trim();
    if (id == null || id.isEmpty) return null;
    return id;
  }

  String? get _supportRequestId {
    final id = widget.supportRequestId?.trim();
    if (id == null || id.isEmpty) return null;
    return id;
  }

  void _applyRows(List<Map<String, dynamic>> rows) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (!mounted) return;
    setState(() {
      _messages = [
        for (final row in rows)
          _ChatMessage(
            text: row['text']?.toString() ?? '',
            time: _formatMs((row['createdAtMs'] as num?)?.toInt() ?? 0),
            isMine: row['authorId']?.toString() == uid,
          ),
      ];
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  void initState() {
    super.initState();
    final supportRequestId = _supportRequestId;
    final offerId = _offerId;
    if (supportRequestId != null) {
      _sub = UserRepository.instance
          .watchLocalSupportMessages(requestId: supportRequestId)
          .listen(_applyRows);
      return;
    }
    if (offerId == null) return;
    _sub = UserRepository.instance
        .watchHelpChatMessages(offerId: offerId)
        .listen(_applyRows);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String _formatMs(int ms) {
    if (ms <= 0) return _nowLabel();
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    final period = d.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    final supportRequestId = _supportRequestId;
    final offerId = _offerId;
    if (supportRequestId == null && offerId == null) {
      setState(() {
        _messages = [
          ..._messages,
          _ChatMessage(text: text, time: _nowLabel(), isMine: true),
        ];
        _input.clear();
      });
      return;
    }
    setState(() => _sending = true);
    try {
      if (supportRequestId != null) {
        await UserRepository.instance.sendLocalSupportMessage(
          requestId: supportRequestId,
          text: text,
        );
      } else {
        await UserRepository.instance.sendHelpChatMessage(
          offerId: offerId!,
          text: text,
        );
      }
      if (!mounted) return;
      _input.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String _nowLabel() {
    final now = TimeOfDay.now();
    final hour = now.hourOfPeriod == 0 ? 12 : now.hourOfPeriod;
    final minute = now.minute.toString().padLeft(2, '0');
    final period = now.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 8, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 20,
                      color: AppColors.textDark,
                    ),
                  ),
                  _PeerAvatar(
                    asset: widget.peerAvatarAsset,
                    initial: widget.peerInitial,
                    color: widget.peerAvatarColor,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.peerName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        if (widget.online)
                          const Text(
                            'Online',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF2F9E6B),
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _favorited = !_favorited),
                    icon: Icon(
                      _favorited
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: _favorited
                          ? AppColors.magenta
                          : AppColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFECECEE)),
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
                itemCount: _messages.length,
                itemBuilder: (context, i) {
                  final msg = _messages[i];
                  return _Bubble(message: msg);
                },
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                12,
                8,
                12,
                10 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(
                      Icons.mic_none_rounded,
                      color: AppColors.textMuted,
                    ),
                  ),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F3F5),
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _input,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => _send(),
                              decoration: const InputDecoration(
                                hintText: 'Type a message...',
                                hintStyle: TextStyle(
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w500,
                                ),
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                              ),
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () {},
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.emoji_emotions_outlined,
                              color: AppColors.textMuted,
                              size: 22,
                            ),
                          ),
                          IconButton(
                            onPressed: () {},
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.image_outlined,
                              color: AppColors.textMuted,
                              size: 22,
                            ),
                          ),
                        ],
                      ),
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

class _PeerAvatar extends StatelessWidget {
  const _PeerAvatar({
    required this.asset,
    required this.initial,
    required this.color,
  });

  final String asset;
  final String initial;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Image.asset(
        asset,
        width: 40,
        height: 40,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: 40,
          height: 40,
          color: color,
          alignment: Alignment.center,
          child: Text(
            initial,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final _ChatMessage message;

  static const _bubbleMine = Color(0xFFE8DFF5);
  static const _bubbleMineText = Color(0xFF4A3560);

  @override
  Widget build(BuildContext context) {
    final mine = message.isMine;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment:
            mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.78,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: mine ? _bubbleMine : const Color(0xFFF0F0F2),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(mine ? 18 : 6),
                  bottomRight: Radius.circular(mine ? 6 : 18),
                ),
              ),
              child: Text(
                message.text,
                style: TextStyle(
                  fontSize: 14.5,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                  color: mine ? _bubbleMineText : AppColors.textDark,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message.time,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
