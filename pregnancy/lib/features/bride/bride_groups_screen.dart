import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'bride_group_chat_screen.dart';

String _formatMemberCount(int count) {
  if (count <= 0) return '0 members';
  if (count == 1) return '1 member';
  return '$count members';
}

class BrideGroupItem {
  const BrideGroupItem({
    required this.id,
    required this.title,
    required this.members,
    required this.description,
    this.imageAsset,
    this.memberCount = 0,
    this.accent = AppColors.magenta,
    this.lastMessageAtMs = 0,
    this.lastMessageAuthorId = '',
    this.hasUnread = false,
  });

  final String id;
  final String title;
  final String members;
  final String description;
  final String? imageAsset;
  final int memberCount;
  final Color accent;
  final int lastMessageAtMs;
  final String lastMessageAuthorId;
  final bool hasUnread;
}

class BrideGroupsScreen extends StatefulWidget {
  const BrideGroupsScreen({
    super.key,
    required this.groups,
    required this.joinedIds,
    this.journeyId = 'bride',
  });

  final List<BrideGroupItem> groups;
  final Set<String> joinedIds;
  final String journeyId;

  @override
  State<BrideGroupsScreen> createState() => _BrideGroupsScreenState();
}

class _BrideGroupsScreenState extends State<BrideGroupsScreen> {
  late final Set<String> _joined = {...widget.joinedIds};
  late List<BrideGroupItem> _groups = [...widget.groups];
  final Set<String> _busy = {};
  late final Set<String> _unread = {
    for (final g in widget.groups)
      if (g.hasUnread) g.id,
  };

  Future<void> _refreshUnread() async {
    final opened = await UserRepository.instance.getCommunityGroupsLastOpenedMs(
      _joined,
    );
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final next = <String>{};
    for (final g in _groups) {
      if (!_joined.contains(g.id)) continue;
      if (UserRepository.instance.communityGroupHasUnread(
        lastMessageAtMs: g.lastMessageAtMs,
        lastMessageAuthorId: g.lastMessageAuthorId,
        lastOpenedMs: opened[g.id] ?? 0,
        currentUid: uid,
      )) {
        next.add(g.id);
      }
    }
    if (!mounted) return;
    setState(() {
      _unread
        ..clear()
        ..addAll(next);
    });
  }

  Future<void> _toggleJoin(String id) async {
    if (_busy.contains(id)) return;
    final joining = !_joined.contains(id);
    final index = _groups.indexWhere((g) => g.id == id);
    final previousJoined = Set<String>.of(_joined);
    final previousGroups = List<BrideGroupItem>.of(_groups);

    setState(() {
      _busy.add(id);
      if (joining) {
        _joined.add(id);
        _unread.remove(id);
        if (index >= 0) {
          final g = _groups[index];
          final nextCount = g.memberCount + 1;
          _groups[index] = BrideGroupItem(
            id: g.id,
            title: g.title,
            members: _formatMemberCount(nextCount),
            description: g.description,
            imageAsset: g.imageAsset,
            memberCount: nextCount,
            accent: g.accent,
            lastMessageAtMs: g.lastMessageAtMs,
            lastMessageAuthorId: g.lastMessageAuthorId,
            hasUnread: false,
          );
        }
      } else {
        _joined.remove(id);
        _unread.remove(id);
        if (index >= 0) {
          final g = _groups[index];
          final nextCount = (g.memberCount - 1).clamp(0, 1 << 30);
          _groups[index] = BrideGroupItem(
            id: g.id,
            title: g.title,
            members: _formatMemberCount(nextCount),
            description: g.description,
            imageAsset: g.imageAsset,
            memberCount: nextCount,
            accent: g.accent,
            lastMessageAtMs: g.lastMessageAtMs,
            lastMessageAuthorId: g.lastMessageAuthorId,
            hasUnread: false,
          );
        }
      }
    });

    try {
      await UserRepository.instance.setCommunityGroupJoined(
        journeyId: widget.journeyId,
        groupId: id,
        joined: joining,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _joined
          ..clear()
          ..addAll(previousJoined);
        _groups = previousGroups;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _busy.remove(id));
    }
  }

  Future<void> _openChat(BrideGroupItem group) async {
    if (!_joined.contains(group.id)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Join this group to start chatting')),
      );
      return;
    }
    setState(() => _unread.remove(group.id));
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BrideGroupChatScreen(
          journeyId: widget.journeyId,
          groupId: group.id,
          title: group.title,
          imageAsset: group.imageAsset,
          membersLabel: group.members,
        ),
      ),
    );
    if (mounted) await _refreshUnread();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF5F7),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFF5F7),
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(_joined),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: Color(0xFF2C3A55),
          ),
        ),
        title: const Text(
          'Public Groups',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2C3A55),
          ),
        ),
        centerTitle: true,
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        itemCount: _groups.length,
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final g = _groups[index];
          final joined = _joined.contains(g.id);
          final busy = _busy.contains(g.id);
          final hasUnread = joined && _unread.contains(g.id);
          return Material(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: () => _openChat(g),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.mistPink),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: g.accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.mistPink),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: (g.imageAsset == null || g.imageAsset!.isEmpty)
                              ? Icon(
                                  Icons.groups_rounded,
                                  color: g.accent,
                                  size: 26,
                                )
                              : Image.asset(
                                  g.imageAsset!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, error, stack) => Icon(
                                    Icons.groups_rounded,
                                    color: g.accent,
                                    size: 26,
                                  ),
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                g.title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF2C3A55),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                g.members,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.magenta,
                                ),
                              ),
                              if (joined) ...[
                                const SizedBox(height: 2),
                                const Text(
                                  'Tap to open chat',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            ElevatedButton(
                              onPressed: busy ? null : () => _toggleJoin(g.id),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: joined
                                    ? const Color(0xFF4CAF7A)
                                    : AppColors.magenta,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                minimumSize: const Size(0, 32),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                visualDensity: VisualDensity.compact,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              child: Text(joined ? 'Joined' : 'Join'),
                            ),
                            if (hasUnread)
                              Positioned(
                                right: -1,
                                top: -1,
                                child: Container(
                                  width: 9,
                                  height: 9,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF22C55E),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      g.description,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF4A3A42),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
