import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/community/community_attention.dart';
import '../../core/navigation/scroll_to_top.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/insta_bottom_bar.dart';
import '../insights/insights_screen.dart';
import 'miscarriage_community_screen.dart';
import 'miscarriage_home_screen.dart';
import 'miscarriage_profile_screen.dart';
import 'miscarriage_tools_screen.dart';

class MiscarriageHomeShell extends StatefulWidget {
  const MiscarriageHomeShell({
    super.key,
    this.userName = 'Ayesha',
    this.daysSinceLoss = 18,
  });

  final String userName;
  final int daysSinceLoss;

  @override
  State<MiscarriageHomeShell> createState() => _MiscarriageHomeShellState();
}

class _MiscarriageHomeShellState extends State<MiscarriageHomeShell> {
  static const _journeyId = 'miscarriage_support';

  int _index = 0;
  late String _userName = widget.userName;
  late int _daysSinceLoss = widget.daysSinceLoss;
  final List<GlobalKey> _tabKeys =
      List<GlobalKey>.generate(5, (_) => GlobalKey());

  final Set<int> _visited = {0};
  final List<Widget?> _pages = List<Widget?>.filled(5, null);
  final _attention = CommunityAttention();
  bool _communityDot = false;

  @override
  void initState() {
    super.initState();
    _attention.attach(
      journeyId: _journeyId,
      onDot: (hasDot) {
        if (!mounted || hasDot == _communityDot) return;
        setState(() => _communityDot = hasDot);
      },
    );
    _ensurePage(0);
    _hydrateFromFirebase();
  }

  @override
  void dispose() {
    _attention.dispose();
    super.dispose();
  }

  Widget _createPage(int i) {
    switch (i) {
      case 0:
        return MiscarriageHomeScreen(
          userName: _userName,
          daysSinceLoss: _daysSinceLoss,
          onSelectTab: _selectTab,
          onLossDateChanged: (days, date) {
            setState(() {
              _daysSinceLoss = days;
              _refreshVisitedPages();
            });
          },
        );
      case 1:
        return const InsightsScreen();
      case 2:
        return const MiscarriageToolsScreen();
      case 3:
        return const MiscarriageCommunityScreen();
      case 4:
        return MiscarriageProfileScreen(
          userName: _userName,
          daysSinceLoss: _daysSinceLoss,
          onProfileUpdated: ({userName, daysSinceLoss}) {
            setState(() {
              if (userName != null && userName.trim().isNotEmpty) {
                _userName =
                    userName.trim().split(RegExp(r'\s+')).first;
              }
              if (daysSinceLoss != null) {
                _daysSinceLoss = daysSinceLoss;
              }
              _refreshVisitedPages();
            });
          },
        );
      default:
        return const SizedBox.shrink();
    }
  }

  void _ensurePage(int i) {
    _pages[i] ??= _createPage(i);
  }

  void _refreshVisitedPages() {
    for (final i in _visited) {
      _pages[i] = _createPage(i);
    }
  }

  Future<void> _hydrateFromFirebase() async {
    try {
      await Future.any([
        _hydrateBody(),
        Future<void>.delayed(const Duration(seconds: 8)),
      ]);
    } catch (_) {}
    if (!mounted) return;
    setState(_refreshVisitedPages);
  }

  DateTime? _readDate(dynamic raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }

  int _daysBetween(DateTime date) {
    final today = DateTime.now();
    final a = DateTime(today.year, today.month, today.day);
    final b = DateTime(date.year, date.month, date.day);
    return a.difference(b).inDays.clamp(0, 9999);
  }

  Future<void> _hydrateBody() async {
    final profile = await UserRepository.instance.getProfile();
    if (profile != null) {
      UserRepository.instance.hydrateLocalFromProfile(profile);
      if (profile.displayName.trim().isNotEmpty) {
        _userName = profile.displayName.trim().split(RegExp(r'\s+')).first;
      }
    }

    final journey =
        await UserRepository.instance.hydrateLocalFromJourney(_journeyId);
    if (journey == null) return;

    final dates = journey['dates'];
    if (dates is Map) {
      final d = _readDate(dates['miscarriageDate']);
      if (d != null) _daysSinceLoss = _daysBetween(d);
    }

    final personalize = journey['personalize'];
    if (personalize is Map) {
      final map = Map<String, dynamic>.from(personalize);
      final d = _readDate(map['miscarriageDate']);
      if (d != null) _daysSinceLoss = _daysBetween(d);
    }
  }

  void _selectTab(int index) {
    if (index == _index) {
      jumpVerticalScrollablesToTop(_tabKeys[index].currentContext);
      return;
    }
    setState(() {
      _index = index;
      _visited.add(index);
      _ensurePage(index);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      jumpVerticalScrollablesToTop(_tabKeys[index].currentContext);
    });
  }

  @override
  Widget build(BuildContext context) {
    final first = _userName.trim().isEmpty
        ? 'A'
        : _userName.trim().split(RegExp(r'\s+')).first;
    final initial = first[0].toUpperCase();

    return Scaffold(
      backgroundColor: AppColors.softPink,
      extendBody: true,
      body: IndexedStack(
        index: _index,
        children: [
          for (var i = 0; i < _pages.length; i++)
            KeyedSubtree(
              key: _tabKeys[i],
              child: _visited.contains(i)
                  ? (_pages[i] ?? const SizedBox.shrink())
                  : const SizedBox.shrink(),
            ),
        ],
      ),
      bottomNavigationBar: InstaBottomBar(
        index: _index,
        onSelect: _selectTab,
        items: [
          const InstaBottomBarItem(
            label: 'Home',
            icon: Icons.home_outlined,
            selectedIcon: Icons.home_rounded,
          ),
          const InstaBottomBarItem(
            label: 'Insights',
            icon: Icons.auto_awesome_outlined,
            selectedIcon: Icons.auto_awesome_rounded,
          ),
          const InstaBottomBarItem(
            label: 'Tools',
            icon: Icons.grid_view_outlined,
            selectedIcon: Icons.grid_view_rounded,
          ),
          InstaBottomBarItem(
            label: 'Community',
            icon: Icons.chat_bubble_outline_rounded,
            selectedIcon: Icons.chat_bubble_rounded,
            showDot: _communityDot,
          ),
          InstaBottomBarItem(
            label: 'Profile',
            icon: Icons.person_outline_rounded,
            selectedIcon: Icons.person_rounded,
            profileInitial: initial,
          ),
        ],
      ),
    );
  }
}
