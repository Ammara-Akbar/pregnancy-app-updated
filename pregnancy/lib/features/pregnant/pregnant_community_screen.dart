import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../bride/bride_group_chat_screen.dart';
import '../bride/bride_groups_screen.dart';
import '../new_mother/new_mother_community_help_request_screen.dart';
import '../new_mother/new_mother_community_offers_screen.dart';
import '../new_mother/new_mother_community_requests_screen.dart';
import '../new_mother/new_mother_create_post_screen.dart';
import '../new_mother/new_mother_offer_help_screen.dart';
import 'community_post_comments_sheet.dart';
import 'pregnant_ai_assistant_screen.dart';
import 'pregnant_create_post_screen.dart';

class PregnantCommunityGroup {
  const PregnantCommunityGroup({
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

  factory PregnantCommunityGroup.fromMap(Map<String, dynamic> map) {
    final count = (map['memberCount'] as num?)?.toInt() ?? 0;
    return PregnantCommunityGroup(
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

  PregnantCommunityGroup copyWith({
    int? memberCount,
    int? lastMessageAtMs,
    String? lastMessageAuthorId,
  }) {
    final nextCount = memberCount ?? this.memberCount;
    return PregnantCommunityGroup(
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

/// Pregnancy / new-mom community: public groups + AI assistant (same flow as bride).
class PregnantCommunityScreen extends StatefulWidget {
  const PregnantCommunityScreen({
    super.key,
    this.journeyId,
    this.journeyType,
    this.showBack = false,
  });

  final String? journeyId;
  final String? journeyType;
  final bool showBack;

  @override
  State<PregnantCommunityScreen> createState() =>
      _PregnantCommunityScreenState();
}

class _PregnantCommunityScreenState extends State<PregnantCommunityScreen> {
  bool _loadInFlight = false;
  bool _postsLoading = true;
  final Set<String> _joinedGroups = {};
  final Set<String> _busyGroups = {};
  final Set<String> _likeBusy = {};
  final Set<String> _unreadGroups = {};
  late List<PregnantCommunityGroup> _groups;
  List<_CommunityPost> _posts = const [];
  StreamSubscription<List<Map<String, dynamic>>>? _groupsSub;
  StreamSubscription<List<Map<String, dynamic>>>? _postsSub;
  StreamSubscription<List<Map<String, dynamic>>>? _alertsSub;
  bool _requestsDot = false;
  bool _offersDot = false;
  bool _groupsAlertDot = false;

  int _tab = 0;
  /// 0 = Recommended, 1 = My Groups (inside Groups tab).
  int _groupsPane = 0;
  final _search = TextEditingController();
  String _query = '';

  String get _journeyId =>
      widget.journeyId ??
      UserPreferences.instance.journeyId ??
      'pregnant';

  String get _journeyType => widget.journeyType ?? _journeyId;

  bool get _isNewMother => _journeyType == 'new_mother';
  bool get _isMiscarriage => _journeyType == 'miscarriage_support';

  /// Requests / Offers help marketplace is new-mother only.
  List<String> get _tabs => _isNewMother
      ? const ['Discover', 'My Groups', 'Requests', 'Offers']
      : const ['Discover', 'My Groups'];

  String get _aiAssistantBlurb {
    if (_isMiscarriage) {
      return 'Ask about recovery, emotions, rest, and healing after loss.';
    }
    if (_isNewMother) {
      return 'Ask about recovery, feeding, sleep, and early postpartum days.';
    }
    return 'Ask about symptoms, nutrition, sleep, kicks, and birth prep.';
  }

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _groups = [
      for (final g in UserRepository.instance.publicCommunityGroupsSeed(
        journeyType: _journeyType,
      ))
        if ((g['id']?.toString() ?? '').isNotEmpty)
          PregnantCommunityGroup.fromMap(g),
    ];
    _search.addListener(() {
      final next = _search.text.trim().toLowerCase();
      if (next == _query) return;
      setState(() => _query = next);
    });
    _load();
    _loadPosts();
    _groupsSub = UserRepository.instance
        .watchPublicCommunityGroups(journeyType: _journeyType)
        .listen(_onGroupsSnapshot);
    _postsSub = UserRepository.instance
        .watchCommunityPosts(
          journeyType: _journeyType,
          journeyId: _journeyId,
        )
        .listen(_onPostsSnapshot);
    _alertsSub = UserRepository.instance
        .watchJourneyNotifications(journeyId: _journeyId)
        .listen(_onAlerts);
  }

  void _onAlerts(List<Map<String, dynamic>> items) {
    var requests = false;
    var offers = false;
    var groups = false;
    for (final item in items) {
      if (!UserRepository.instance.isCommunityAlert(item)) continue;
      final screen = item['screen']?.toString() ?? '';
      final type = item['type']?.toString() ?? '';
      if (screen == 'requests' || type == 'help_message') requests = true;
      if (screen == 'offers' || type == 'help_message') offers = true;
      if (screen == 'groups' || type == 'group_message') groups = true;
    }
    if (!mounted) return;
    if (requests == _requestsDot &&
        offers == _offersDot &&
        groups == _groupsAlertDot) {
      return;
    }
    setState(() {
      _requestsDot = requests;
      _offersDot = offers;
      _groupsAlertDot = groups;
    });
  }

  bool _tabHasNew(int index) {
    if (index == 1) return _unreadGroups.isNotEmpty || _groupsAlertDot;
    if (index == 2) return _requestsDot;
    if (index == 3) return _offersDot;
    return false;
  }

  @override
  void dispose() {
    _groupsSub?.cancel();
    _postsSub?.cancel();
    _alertsSub?.cancel();
    _search.dispose();
    super.dispose();
  }

  Color _parseColorHex(String? hex, {Color fallback = AppColors.magenta}) {
    if (hex == null || hex.isEmpty) return fallback;
    var cleaned = hex.replaceFirst('#', '');
    if (cleaned.length == 6) cleaned = 'FF$cleaned';
    final value = int.tryParse(cleaned, radix: 16);
    if (value == null) return fallback;
    return Color(value);
  }

  String _timeAgo(int createdAtMs) {
    if (createdAtMs <= 0) return 'Just now';
    final diff = DateTime.now().difference(
      DateTime.fromMillisecondsSinceEpoch(createdAtMs),
    );
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    final weeks = (diff.inDays / 7).floor();
    return weeks <= 1 ? '1w ago' : '${weeks}w ago';
  }

  _CommunityPost _postFromMap(Map<String, dynamic> map) {
    final name = map['authorName']?.toString().trim().isNotEmpty == true
        ? map['authorName'].toString().trim()
        : 'Member';
    final initial = map['authorInitials']?.toString().trim().isNotEmpty == true
        ? map['authorInitials'].toString().trim()
        : (name.isNotEmpty ? name[0].toUpperCase() : 'M');
    return _CommunityPost(
      id: map['id']?.toString() ?? '',
      authorId: map['authorId']?.toString() ?? '',
      postType: map['postType']?.toString() ?? 'question',
      groupId: map['groupId']?.toString() ?? '',
      mediaAssets: [
        for (final item in (map['mediaAssets'] as List? ?? const []))
          if (item != null && item.toString().isNotEmpty) item.toString(),
      ],
      name: name,
      timeAgo: _timeAgo((map['createdAtMs'] as num?)?.toInt() ?? 0),
      badge: map['badge']?.toString().isNotEmpty == true
          ? map['badge'].toString()
          : (_isNewMother ? 'New Mom' : 'Pregnant'),
      body: map['body']?.toString() ?? '',
      likes: (map['likesCount'] as num?)?.toInt() ?? 0,
      comments: (map['commentsCount'] as num?)?.toInt() ?? 0,
      tag: map['tag']?.toString().isNotEmpty == true
          ? map['tag'].toString()
          : 'Advice',
      avatarColor: _parseColorHex(map['authorColorHex']?.toString()),
      initial: initial.isNotEmpty ? initial[0].toUpperCase() : 'M',
      liked: map['likedByMe'] == true,
      bookmarked: map['bookmarkedByMe'] == true,
      groupTitle: map['groupTitle']?.toString() ?? '',
    );
  }

  List<_CommunityPost> get _visiblePosts {
    if (_query.isEmpty) return _posts;
    return [
      for (final post in _posts)
        if (post.body.toLowerCase().contains(_query) ||
            post.name.toLowerCase().contains(_query) ||
            post.tag.toLowerCase().contains(_query) ||
            post.badge.toLowerCase().contains(_query) ||
            post.groupTitle.toLowerCase().contains(_query))
          post,
    ];
  }

  List<String> _communityGroupNames() {
    final unique = <String>{};
    final names = <String>[];
    for (final g in _groups) {
      final t = g.title.trim();
      if (t.isEmpty || unique.contains(t)) continue;
      unique.add(t);
      names.add(t);
    }
    return names;
  }

  Map<String, String> _communityGroupIdsByName() {
    final map = <String, String>{};
    for (final g in _groups) {
      final t = g.title.trim();
      if (t.isEmpty || map.containsKey(t)) continue;
      map[t] = g.id;
    }
    return map;
  }

  Future<void> _openHelpRequest() async {
    final names = _communityGroupNames();
    final ids = _communityGroupIdsByName();
    final posted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => NewMotherCommunityHelpRequestScreen(
          journeyId: _journeyId,
          groupNames: names.isEmpty
              ? const ['My Local Moms Group']
              : names,
          groupIdsByName: ids,
        ),
      ),
    );
    if (posted == true && mounted) {
      setState(() => _tab = 2);
    }
  }

  bool _ownsPost(_CommunityPost post) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return uid != null && uid.isNotEmpty && post.authorId == uid;
  }

  Future<void> _openCreatePost() async {
    final groups = _communityGroupNames();
    final ids = _communityGroupIdsByName();
    final posted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _isNewMother
            ? NewMotherCreatePostScreen(
                journeyId: _journeyId,
                groupNames: groups,
                groupIdsByName: ids,
              )
            : PregnantCreatePostScreen(
                journeyId: _journeyId,
                groupNames: groups,
                groupIdsByName: ids,
              ),
      ),
    );
    if (posted == true && mounted) {
      setState(() => _tab = 0);
      await _loadPosts();
    }
  }

  Future<void> _editPost(_CommunityPost post) async {
    if (post.id.isEmpty) return;
    final groups = _communityGroupNames();
    final ids = _communityGroupIdsByName();
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _isNewMother
            ? NewMotherCreatePostScreen(
                journeyId: _journeyId,
                groupNames: groups,
                groupIdsByName: ids,
                initialGroup: post.groupTitle,
                postId: post.id,
                initialBody: post.body,
                initialPostType: post.postType,
                initialMedia: post.mediaAssets,
              )
            : PregnantCreatePostScreen(
                journeyId: _journeyId,
                groupNames: groups,
                groupIdsByName: ids,
                initialGroup: post.groupTitle,
                postId: post.id,
                initialBody: post.body,
                initialPostType: post.postType,
                initialMedia: post.mediaAssets,
              ),
      ),
    );
    if (saved == true && mounted) await _loadPosts();
  }

  Future<void> _deletePost(_CommunityPost post) async {
    if (post.id.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this post?'),
        content: const Text('This removes the post from the community.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.magenta),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final previous = _posts;
    setState(() {
      _posts = [for (final item in _posts) if (item.id != post.id) item];
    });
    try {
      await UserRepository.instance.deleteCommunityPost(
        journeyType: _journeyType,
        postId: post.id,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _posts = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _openOfferHelp() async {
    final offered = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => NewMotherOfferHelpScreen(
          journeyId: _journeyId,
          groupNames: _communityGroupNames(),
          groupIdsByName: _communityGroupIdsByName(),
        ),
      ),
    );
    if (offered == true && mounted) {
      setState(() => _tab = 3);
    }
  }

  Future<void> _loadPosts() async {
    try {
      final maps = await UserRepository.instance.getCommunityPosts(
        journeyType: _journeyType,
        journeyId: _journeyId,
      );
      if (!mounted) return;
      setState(() {
        _posts = [for (final map in maps) _postFromMap(map)];
        _postsLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _postsLoading = false);
    }
  }

  Future<void> _onPostsSnapshot(List<Map<String, dynamic>> remote) async {
    if (!mounted) return;
    // Trust Firebase for counts + reaction flags so refresh keeps likes/comments.
    setState(() {
      _posts = [for (final map in remote) _postFromMap(map)];
      _postsLoading = false;
    });
  }

  Future<void> _toggleLike(_CommunityPost post) async {
    if (post.id.isEmpty || !_likeBusy.add(post.id)) return;
    final nextLiked = !post.liked;
    final previousLikes = post.likes;
    setState(() {
      _posts = [
        for (final p in _posts)
          if (p.id == post.id)
            p.copyWith(
              liked: nextLiked,
              likes: (p.likes + (nextLiked ? 1 : -1)).clamp(0, 1 << 30),
            )
          else
            p,
      ];
    });
    try {
      await UserRepository.instance.toggleCommunityPostLike(
        journeyId: _journeyId,
        postId: post.id,
        liked: nextLiked,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _posts = [
          for (final p in _posts)
            if (p.id == post.id)
              p.copyWith(
                liked: post.liked,
                likes: previousLikes,
              )
            else
              p,
        ];
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      _likeBusy.remove(post.id);
    }
  }

  Future<void> _toggleBookmark(_CommunityPost post) async {
    if (post.id.isEmpty) return;
    final next = !post.bookmarked;
    setState(() {
      _posts = [
        for (final p in _posts)
          if (p.id == post.id) p.copyWith(bookmarked: next) else p,
      ];
    });
    try {
      await UserRepository.instance.toggleCommunityPostBookmark(
        journeyId: _journeyId,
        postId: post.id,
        bookmarked: next,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(next ? 'Post saved' : 'Removed from saved'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(milliseconds: 1200),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _posts = [
          for (final p in _posts)
            if (p.id == post.id) p.copyWith(bookmarked: post.bookmarked) else p,
        ];
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _openComments(_CommunityPost post) async {
    if (post.id.isEmpty) return;
    var liveCount = post.comments;
    var sawLiveCount = false;
    final count = await showCommunityPostCommentsSheet(
      context: context,
      postId: post.id,
      journeyType: _journeyType,
      postBody: post.body,
      authorName: post.name,
      initialCommentsCount: post.comments,
      onLiveCount: (next) {
        liveCount = next;
        sawLiveCount = true;
      },
    );
    if (!mounted) return;
    final nextCount = count ?? (sawLiveCount ? liveCount : null);
    if (nextCount != null) {
      setState(() {
        _posts = [
          for (final p in _posts)
            if (p.id == post.id) p.copyWith(comments: nextCount) else p,
        ];
      });
    }
  }

  Future<void> _refreshUnread(List<PregnantCommunityGroup> groups) async {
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
    if (!mounted) return;
    final next = [
      for (final g in remote)
        if ((g['id']?.toString() ?? '').isNotEmpty)
          PregnantCommunityGroup.fromMap(g),
    ];
    if (next.isEmpty) return;
    setState(() => _groups = next);
    await _refreshUnread(next);
  }

  Future<void> _load() async {
    if (_loadInFlight) return;
    _loadInFlight = true;
    try {
      final results = await Future.wait([
        UserRepository.instance.getPublicCommunityGroups(
          journeyType: _journeyType,
        ),
        UserRepository.instance.getJoinedCommunityGroups(
          journeyId: _journeyId,
        ),
      ]);
      if (!mounted) return;
      final groups = results[0] as List<Map<String, dynamic>>;
      final joined = results[1] as List<String>;
      final parsed = [
        for (final g in groups)
          if ((g['id']?.toString() ?? '').isNotEmpty)
            PregnantCommunityGroup.fromMap(g),
      ];
      setState(() {
        if (parsed.isNotEmpty) _groups = parsed;
        _joinedGroups
          ..clear()
          ..addAll(joined);
      });
      await _refreshUnread(parsed.isNotEmpty ? parsed : _groups);
      await _loadPosts();
    } catch (_) {
      // Keep seeded groups visible.
    } finally {
      _loadInFlight = false;
    }
  }

  void _openAi() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PregnantAiAssistantScreen()),
    );
  }

  Future<void> _openChat(PregnantCommunityGroup group) async {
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
    final previousGroups = List<PregnantCommunityGroup>.of(_groups);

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
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: AppColors.softPink,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: (!_isNewMother && _tab >= 2) ||
              (_isNewMother && _tab == 2)
          ? null
          : Padding(
              padding: EdgeInsets.only(bottom: 72 + bottomInset),
              child: FloatingActionButton(
                onPressed: _isNewMother && _tab == 3
                    ? _openOfferHelp
                    : _openCreatePost,
                backgroundColor: AppColors.magenta,
                foregroundColor: AppColors.white,
                elevation: 3,
                child: Icon(
                  _isNewMother && _tab == 3
                      ? Icons.volunteer_activism_rounded
                      : Icons.add_rounded,
                  size: 28,
                ),
              ),
            ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _CommunityHeader(
              showBack: widget.showBack,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _tabs.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final on = _tab == i;
                  return ChoiceChip(
                    label: _TabLabel(
                      text: _tabs[i],
                      showDot: _tabHasNew(i),
                      selected: on,
                    ),
                    selected: on,
                    onSelected: (_) => setState(() {
                      _tab = i.clamp(0, _tabs.length - 1);
                    }),
                    showCheckmark: false,
                    selectedColor: AppColors.magenta,
                    backgroundColor: AppColors.white,
                    side: BorderSide(
                      color: on ? AppColors.magenta : AppColors.ringPink,
                    ),
                    labelStyle: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: on ? AppColors.white : AppColors.textDark,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(99),
                    ),
                  );
                },
              ),
            ),
            if (_tab <= 1) ...[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _search,
                  decoration: InputDecoration(
                    hintText: 'Search posts, groups or topics...',
                    hintStyle: const TextStyle(
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.textMuted,
                    ),
                    filled: true,
                    fillColor: AppColors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.ringPink),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.ringPink),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: AppColors.magenta,
                        width: 1.4,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Expanded(
              child: _tab == 2 && _isNewMother
                  ? NewMotherCommunityRequestsScreen(
                      journeyId: _journeyId,
                      showBack: false,
                      embedded: true,
                      groupNames: _communityGroupNames(),
                      groupIdsByName: _communityGroupIdsByName(),
                    )
                  : _tab == 3 && _isNewMother
                      ? NewMotherCommunityOffersScreen(
                          journeyId: _journeyId,
                          showBack: false,
                          embedded: true,
                          groupNames: _communityGroupNames(),
                          groupIdsByName: _communityGroupIdsByName(),
                        )
                      : RefreshIndicator(
                          color: AppColors.magenta,
                          onRefresh: _load,
                          child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: EdgeInsets.fromLTRB(
                              0,
                              4,
                              0,
                              120 + bottomInset,
                            ),
                            children: [
                              if (_tab == 0) ...[
                                if (_postsLoading)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 40),
                                    child: Center(
                                      child: CircularProgressIndicator(
                                        color: AppColors.magenta,
                                        strokeWidth: 2.5,
                                      ),
                                    ),
                                  )
                                else if (_visiblePosts.isEmpty)
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      24,
                                      36,
                                      24,
                                      16,
                                    ),
                                    child: Column(
                                      children: [
                                        const Icon(
                                          Icons.forum_outlined,
                                          size: 40,
                                          color: AppColors.magenta,
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          _query.isEmpty
                                              ? 'No posts yet — share the first one.'
                                              : 'No posts match “$_query”.',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textDark,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          _query.isEmpty
                                              ? 'Ask a question or leave a tip for moms in your stage.'
                                              : 'Try another search, or clear the search box.',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            height: 1.4,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                        if (_query.isEmpty) ...[
                                          const SizedBox(height: 16),
                                          FilledButton(
                                            onPressed: _openCreatePost,
                                            style: FilledButton.styleFrom(
                                              backgroundColor:
                                                  AppColors.magenta,
                                            ),
                                            child: const Text('Create a post'),
                                          ),
                                        ],
                                      ],
                                    ),
                                  )
                                else
                                  for (final post in _visiblePosts) ...[
                                    _PostCard(
                                      post: post,
                                      onLike: () => _toggleLike(post),
                                      onComment: () => _openComments(post),
                                      onBookmark: () => _toggleBookmark(post),
                                      onEdit: _ownsPost(post)
                                          ? () => _editPost(post)
                                          : null,
                                      onDelete: _ownsPost(post)
                                          ? () => _deletePost(post)
                                          : null,
                                    ),
                                    const Divider(
                                      height: 1,
                                      thickness: 1,
                                      color: Color(0xFFF0E6EC),
                                    ),
                                  ],
                                if (_isNewMother) ...[
                                  const SizedBox(height: 14),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    child: _HelpBanner(
                                      onCreate: _openHelpRequest,
                                    ),
                                  ),
                                ],
                              ] else if (_tab == 1)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: _buildGroupsTab(),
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

  String _compactMembers(int count) {
    if (count >= 1000) {
      final k = count / 1000.0;
      final label = k >= 10 ? k.toStringAsFixed(0) : k.toStringAsFixed(1);
      return '${label}K members';
    }
    return PregnantCommunityGroup.formatMemberCount(count);
  }

  List<PregnantCommunityGroup> get _visibleGroups {
    if (_groupsPane == 1) {
      return [
        for (final g in _groups)
          if (_joinedGroups.contains(g.id)) g,
      ];
    }
    return _groups;
  }

  Widget _buildGroupsTab() {
    final visible = _visibleGroups;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _AiAssistantCard(onTap: _openAi, blurb: _aiAssistantBlurb),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _GroupsPaneChip(
                label: 'Recommended',
                selected: _groupsPane == 0,
                onTap: () => setState(() => _groupsPane = 0),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _GroupsPaneChip(
                label: 'My Groups',
                selected: _groupsPane == 1,
                showDot: _unreadGroups.isNotEmpty || _groupsAlertDot,
                onTap: () => setState(() => _groupsPane = 1),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFFF7F4F6),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.ringPink.withValues(alpha: 0.7)),
          ),
          clipBehavior: Clip.antiAlias,
          child: visible.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(22),
                  child: Text(
                    _groupsPane == 1
                        ? 'Join a group from Recommended to see it here.'
                        : 'No public groups yet. Pull to refresh.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < visible.length; i++) ...[
                      _GroupTile(
                        group: visible[i],
                        membersLabel: _compactMembers(visible[i].memberCount),
                        joined: _joinedGroups.contains(visible[i].id),
                        busy: _busyGroups.contains(visible[i].id),
                        hasUnread: _unreadGroups.contains(visible[i].id),
                        onJoin: () => _toggleJoin(visible[i].id),
                        onOpen: () => _openChat(visible[i]),
                      ),
                      if (i < visible.length - 1)
                        const Divider(
                          height: 1,
                          thickness: 1,
                          indent: 72,
                          color: Color(0xFFECE4EA),
                        ),
                    ],
                  ],
                ),
        ),
        if (_groups.isNotEmpty) ...[
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _openAllGroups,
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
          ),
        ],
      ],
    );
  }
}

class _TabLabel extends StatelessWidget {
  const _TabLabel({
    required this.text,
    required this.showDot,
    required this.selected,
    this.fontSize = 13.5,
    this.fontWeight = FontWeight.w700,
  });

  final String text;
  final bool showDot;
  final bool selected;
  final double fontSize;
  final FontWeight fontWeight;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: fontWeight,
            color: selected ? AppColors.white : AppColors.textDark,
          ),
        ),
        if (showDot) ...[
          const SizedBox(width: 6),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: selected ? AppColors.white : AppColors.magenta,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ],
    );
  }
}

class _GroupsPaneChip extends StatelessWidget {
  const _GroupsPaneChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.showDot = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.magenta : AppColors.white,
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: selected ? AppColors.magenta : const Color(0xFFE0D6DC),
            ),
          ),
          child: _TabLabel(
            text: label,
            showDot: showDot,
            selected: selected,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _AiAssistantCard extends StatelessWidget {
  const _AiAssistantCard({required this.onTap, required this.blurb});

  final VoidCallback onTap;
  final String blurb;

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
            border: Border.all(color: const Color(0xFFFFD2C2)),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFF9F5), Color(0xFFFFE8DC)],
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE8DC),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFFFD2C2)),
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'AI Assistant',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF4A2A24),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      blurb,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF8A6A62),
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
    required this.membersLabel,
    required this.joined,
    required this.busy,
    required this.hasUnread,
    required this.onJoin,
    required this.onOpen,
  });

  final PregnantCommunityGroup group;
  final String membersLabel;
  final bool joined;
  final bool busy;
  final bool hasUnread;
  final VoidCallback onJoin;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: joined ? onOpen : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: group.accent.withValues(alpha: 0.12),
                ),
                clipBehavior: Clip.antiAlias,
                child: group.imageAsset.isEmpty
                    ? Icon(Icons.groups_rounded, color: group.accent, size: 24)
                    : Image.asset(
                        group.imageAsset,
                        fit: BoxFit.cover,
                        errorBuilder: (_, error, stack) => Icon(
                          Icons.groups_rounded,
                          color: group.accent,
                          size: 24,
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      membersLabel,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  OutlinedButton(
                    onPressed: busy
                        ? null
                        : () {
                            if (joined) {
                              onOpen();
                            } else {
                              onJoin();
                            }
                          },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: joined
                          ? AppColors.iconHealth
                          : AppColors.magenta,
                      backgroundColor: AppColors.white,
                      side: BorderSide(
                        color: joined
                            ? AppColors.iconHealth
                            : AppColors.magenta,
                      ),
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    child: Text(
                      joined ? 'Open' : 'Join',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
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
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CommunityHeader extends StatelessWidget {
  const _CommunityHeader({required this.showBack, required this.onBack});

  final bool showBack;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
      child: SizedBox(
        height: 44,
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Text(
              'Community',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
                letterSpacing: -0.3,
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

class _CommunityPost {
  const _CommunityPost({
    required this.id,
    required this.authorId,
    required this.name,
    required this.timeAgo,
    required this.badge,
    required this.body,
    required this.likes,
    required this.comments,
    required this.tag,
    required this.avatarColor,
    required this.initial,
    this.postType = 'question',
    this.groupId = '',
    this.mediaAssets = const [],
    this.liked = false,
    this.bookmarked = false,
    this.groupTitle = '',
  });

  final String id;
  final String authorId;
  final String postType;
  final String groupId;
  final List<String> mediaAssets;
  final String name;
  final String timeAgo;
  final String badge;
  final String body;
  final int likes;
  final int comments;
  final String tag;
  final Color avatarColor;
  final String initial;
  final bool liked;
  final bool bookmarked;
  final String groupTitle;

  _CommunityPost copyWith({
    int? likes,
    int? comments,
    bool? liked,
    bool? bookmarked,
  }) {
    return _CommunityPost(
      id: id,
      authorId: authorId,
      postType: postType,
      groupId: groupId,
      mediaAssets: mediaAssets,
      name: name,
      timeAgo: timeAgo,
      badge: badge,
      body: body,
      likes: likes ?? this.likes,
      comments: comments ?? this.comments,
      tag: tag,
      avatarColor: avatarColor,
      initial: initial,
      liked: liked ?? this.liked,
      bookmarked: bookmarked ?? this.bookmarked,
      groupTitle: groupTitle,
    );
  }
}

class _PostCard extends StatelessWidget {
  const _PostCard({
    required this.post,
    required this.onLike,
    required this.onComment,
    required this.onBookmark,
    this.onEdit,
    this.onDelete,
  });

  final _CommunityPost post;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onBookmark;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: post.avatarColor,
                child: Text(
                  post.initial,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            post.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.blush,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            post.badge,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.magenta,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      post.groupTitle.isEmpty
                          ? post.timeAgo
                          : '${post.timeAgo} · ${post.groupTitle}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (onEdit != null || onDelete != null)
                PopupMenuButton<String>(
                  icon: const Icon(
                    Icons.more_horiz_rounded,
                    color: AppColors.textMuted,
                  ),
                  onSelected: (value) {
                    if (value == 'edit') onEdit?.call();
                    if (value == 'delete') onDelete?.call();
                  },
                  itemBuilder: (context) => [
                    if (onEdit != null)
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit'),
                      ),
                    if (onDelete != null)
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete'),
                      ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onDoubleTap: onLike,
            child: Text(
              post.body,
              style: const TextStyle(
                fontSize: 14.5,
                height: 1.4,
                fontWeight: FontWeight.w500,
                color: AppColors.textDark,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              InkWell(
                onTap: onLike,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        post.liked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 22,
                        color: post.liked
                            ? AppColors.magenta
                            : AppColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${post.likes}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: post.liked
                              ? AppColors.magenta
                              : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              InkWell(
                onTap: onComment,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 21,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${post.comments}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              InkWell(
                onTap: onBookmark,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 4,
                  ),
                  child: Icon(
                    post.bookmarked
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    size: 22,
                    color: post.bookmarked
                        ? AppColors.magenta
                        : AppColors.textMuted,
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.softPink,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: AppColors.ringPink),
                ),
                child: Text(
                  post.tag,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.magenta,
                  ),
                ),
              ),
            ],
          ),
          if (post.comments > 0) ...[
            const SizedBox(height: 8),
            GestureDetector(
              onTap: onComment,
              child: Text(
                post.comments == 1
                    ? 'View 1 comment'
                    : 'View all ${post.comments} comments',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HelpBanner extends StatelessWidget {
  const _HelpBanner({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.softPink, AppColors.blush],
        ),
        border: Border.all(color: AppColors.ringPink),
      ),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(
                  'assets/images/new_mother_nutrition_hero_bowl.png',
                  width: 64,
                  height: 64,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 64,
                    height: 64,
                    color: AppColors.mistPink,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.ramen_dining_rounded,
                      color: AppColors.magenta,
                      size: 30,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Need Practical Help?',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Request meals, groceries or baby supplies from your community.',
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
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton(
              onPressed: onCreate,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.magenta,
                foregroundColor: AppColors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Create Help Request',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

