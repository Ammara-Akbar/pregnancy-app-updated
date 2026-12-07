import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'bride_ai_assistant_screen.dart';
import 'bride_group_chat_screen.dart';
import 'bride_groups_screen.dart';

class BrideCommunityGroup {
  const BrideCommunityGroup({
    required this.id,
    required this.title,
    required this.membersLabel,
    required this.memberCount,
    required this.description,
    required this.imageAsset,
    required this.accent,
    this.lastMessageAtMs = 0,
    this.lastMessageAuthorId = '',
  });

  final String id;
  final String title;
  final String membersLabel;
  final int memberCount;
  final String description;
  final String imageAsset;
  final Color accent;
  final int lastMessageAtMs;
  final String lastMessageAuthorId;

  factory BrideCommunityGroup.fromMap(Map<String, dynamic> map) {
    final count = (map['memberCount'] as num?)?.toInt() ?? 0;
    return BrideCommunityGroup(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? 'Group',
      membersLabel: formatMemberCount(count),
      memberCount: count,
      description: map['description']?.toString() ?? '',
      imageAsset: map['imageAsset']?.toString() ?? '',
      accent: _parseAccent(map['accentHex']?.toString()),
      lastMessageAtMs: (map['lastMessageAtMs'] as num?)?.toInt() ?? 0,
      lastMessageAuthorId: map['lastMessageAuthorId']?.toString() ?? '',
    );
  }

  BrideCommunityGroup copyWith({
    int? memberCount,
    int? lastMessageAtMs,
    String? lastMessageAuthorId,
  }) {
    final nextCount = memberCount ?? this.memberCount;
    return BrideCommunityGroup(
      id: id,
      title: title,
      membersLabel: formatMemberCount(nextCount),
      memberCount: nextCount,
      description: description,
      imageAsset: imageAsset,
      accent: accent,
      lastMessageAtMs: lastMessageAtMs ?? this.lastMessageAtMs,
      lastMessageAuthorId: lastMessageAuthorId ?? this.lastMessageAuthorId,
    );
  }

  static String formatMemberCount(int count) {
    if (count <= 0) return '0 members';
    if (count == 1) return '1 member';
    return '$count members';
  }

  static Color _parseAccent(String? hex) {
    if (hex == null || hex.isEmpty) return AppColors.magenta;
    var cleaned = hex.replaceFirst('#', '');
    if (cleaned.length == 6) cleaned = 'FF$cleaned';
    final value = int.tryParse(cleaned, radix: 16);
    if (value == null) return AppColors.magenta;
    return Color(value);
  }
}

/// Community home focused on bridal groups + AI assistant.
class BrideCommunityScreen extends StatefulWidget {
  const BrideCommunityScreen({
    super.key,
    this.journeyId,
  });

  final String? journeyId;

  @override
  State<BrideCommunityScreen> createState() => _BrideCommunityScreenState();
}

class _BrideCommunityScreenState extends State<BrideCommunityScreen> {
  bool _loading = true;
  final Set<String> _joinedGroups = {};
  final Set<String> _busyGroups = {};
  final Set<String> _unreadGroups = {};
  List<BrideCommunityGroup> _groups = const [];
  StreamSubscription<List<Map<String, dynamic>>>? _groupsSub;

  String get _journeyId =>
      widget.journeyId ??
      UserPreferences.instance.journeyId ??
      'bride';

  @override
  void initState() {
    super.initState();
    _load();
    _groupsSub = UserRepository.instance
        .watchPublicCommunityGroups(journeyType: 'bride')
        .listen(_onGroupsSnapshot);
  }

  @override
  void dispose() {
    _groupsSub?.cancel();
    super.dispose();
  }

  Future<void> _refreshUnread(List<BrideCommunityGroup> groups) async {
    final joined = groups.where((g) => _joinedGroups.contains(g.id));
    final opened = await UserRepository.instance.getCommunityGroupsLastOpenedMs(
      joined.map((g) => g.id),
    );
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final unread = <String>{};
    for (final g in joined) {
      if (UserRepository.instance.communityGroupHasUnread(
        lastMessageAtMs: g.lastMessageAtMs,
        lastMessageAuthorId: g.lastMessageAuthorId,
        lastOpenedMs: opened[g.id] ?? 0,
        currentUid: uid,
      )) {
        unread.add(g.id);
      }
    }
    if (!mounted) return;
    setState(() {
      _unreadGroups
        ..clear()
        ..addAll(unread);
    });
  }

  Future<void> _onGroupsSnapshot(List<Map<String, dynamic>> remote) async {
    if (_loading || !mounted) return;
    final next = [
      for (final g in remote)
        if ((g['id']?.toString() ?? '').isNotEmpty)
          BrideCommunityGroup.fromMap(g),
    ];
    setState(() => _groups = next);
    await _refreshUnread(next);
  }

  Future<void> _load() async {
    try {
      final groups = await UserRepository.instance.getPublicCommunityGroups(
        journeyType: 'bride',
      );
      final joined = await UserRepository.instance.getJoinedCommunityGroups(
        journeyId: _journeyId,
      );
      if (!mounted) return;
      final parsed = [
        for (final g in groups)
          if ((g['id']?.toString() ?? '').isNotEmpty)
            BrideCommunityGroup.fromMap(g),
      ];
      setState(() {
        _groups = parsed;
        _joinedGroups
          ..clear()
          ..addAll(joined);
        _loading = false;
      });
      await _refreshUnread(parsed);
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _openAi() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const BrideAiAssistantScreen()),
    );
  }

  Future<void> _openChat(BrideCommunityGroup group) async {
    if (!_joinedGroups.contains(group.id)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Join this group to start chatting')),
      );
      return;
    }
    setState(() => _unreadGroups.remove(group.id));
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BrideGroupChatScreen(
          journeyId: _journeyId,
          groupId: group.id,
          title: group.title,
          imageAsset: group.imageAsset,
          membersLabel: group.membersLabel,
        ),
      ),
    );
    if (mounted) await _refreshUnread(_groups);
  }

  Future<void> _openAllGroups() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BrideGroupsScreen(
          journeyId: _journeyId,
          groups: _groups
              .map(
                (g) => BrideGroupItem(
                  id: g.id,
                  title: g.title,
                  members: g.membersLabel,
                  description: g.description,
                  imageAsset: g.imageAsset,
                  memberCount: g.memberCount,
                  accent: g.accent,
                  lastMessageAtMs: g.lastMessageAtMs,
                  lastMessageAuthorId: g.lastMessageAuthorId,
                  hasUnread: _unreadGroups.contains(g.id),
                ),
              )
              .toList(),
          joinedIds: Set.of(_joinedGroups),
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _toggleJoin(String id) async {
    if (_busyGroups.contains(id)) return;
    final joining = !_joinedGroups.contains(id);
    final index = _groups.indexWhere((g) => g.id == id);
    final previousJoined = Set<String>.of(_joinedGroups);
    final previousGroups = List<BrideCommunityGroup>.of(_groups);

    setState(() {
      _busyGroups.add(id);
      if (joining) {
        _joinedGroups.add(id);
        _unreadGroups.remove(id);
        if (index >= 0) {
          _groups[index] = _groups[index].copyWith(
            memberCount: _groups[index].memberCount + 1,
          );
        }
      } else {
        _joinedGroups.remove(id);
        _unreadGroups.remove(id);
        if (index >= 0) {
          _groups[index] = _groups[index].copyWith(
            memberCount: (_groups[index].memberCount - 1).clamp(0, 1 << 30),
          );
        }
      }
    });

    try {
      await UserRepository.instance.setCommunityGroupJoined(
        journeyId: _journeyId,
        groupId: id,
        joined: joining,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _joinedGroups
          ..clear()
          ..addAll(previousJoined);
        _groups = previousGroups;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) {
        setState(() => _busyGroups.remove(id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : RefreshIndicator(
                color: AppColors.magenta,
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  children: [
                    const Text(
                      'Community',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Join public groups or chat with your bridal AI guide',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 18),
                    _AiAssistantCard(onTap: _openAi),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Public groups',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _groups.isEmpty ? null : _openAllGroups,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.magenta,
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'See all',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Join a public group, then open it to chat with members',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_groups.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.mistPink),
                        ),
                        child: const Text(
                          'No public groups yet. Pull to refresh.',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      )
                    else
                      for (final group in _groups) ...[
                        _GroupTile(
                          group: group,
                          joined: _joinedGroups.contains(group.id),
                          busy: _busyGroups.contains(group.id),
                          hasUnread: _unreadGroups.contains(group.id),
                          onJoin: () => _toggleJoin(group.id),
                          onOpen: () => _openChat(group),
                        ),
                        const SizedBox(height: 10),
                      ],
                  ],
                ),
              ),
      ),
    );
  }
}

class _AiAssistantCard extends StatelessWidget {
  const _AiAssistantCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.mistPink),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFF8FA), Color(0xFFFCE8EF)],
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: AppColors.softPink,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.mistPink),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  'assets/images/sehat_ai_robot.png',
                  fit: BoxFit.cover,
                  errorBuilder: (_, error, stack) => const Icon(
                    Icons.auto_awesome,
                    color: AppColors.magenta,
                    size: 28,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI Assistant',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Ask about skincare, diet, sleep, stress, and bridal wellness.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.magenta,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.chat_bubble_rounded,
                  color: AppColors.white,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({
    required this.group,
    required this.joined,
    required this.busy,
    required this.hasUnread,
    required this.onJoin,
    required this.onOpen,
  });

  final BrideCommunityGroup group;
  final bool joined;
  final bool busy;
  final bool hasUnread;
  final VoidCallback onJoin;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.mistPink),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: group.accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.mistPink),
                ),
                clipBehavior: Clip.antiAlias,
                child: group.imageAsset.isEmpty
                    ? Icon(Icons.groups_rounded, color: group.accent, size: 28)
                    : Image.asset(
                        group.imageAsset,
                        fit: BoxFit.cover,
                        errorBuilder: (_, error, stack) => Icon(
                          Icons.groups_rounded,
                          color: group.accent,
                          size: 28,
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                group.title,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                group.membersLabel,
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
                            OutlinedButton(
                              onPressed: busy ? null : onJoin,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: joined
                                    ? AppColors.iconHealth
                                    : AppColors.magenta,
                                backgroundColor: joined
                                    ? AppColors.iconHealth.withValues(
                                        alpha: 0.08,
                                      )
                                    : AppColors.softPink,
                                side: BorderSide(
                                  color: joined
                                      ? AppColors.iconHealth
                                      : AppColors.magenta,
                                ),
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
                              child: Text(
                                joined ? 'Joined' : 'Join',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                            if (joined && hasUnread)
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
                    const SizedBox(height: 6),
                    Text(
                      group.description,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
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
      ),
    );
  }
}
