import 'package:flutter/material.dart';

import '../../core/community/community_attention.dart';
import '../../core/navigation/scroll_to_top.dart';
import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/insta_bottom_bar.dart';
import '../insights/insights_screen.dart';
import 'pregnant_community_screen.dart';
import 'pregnant_home_screen.dart';
import 'pregnant_profile_screen.dart';
import 'pregnant_tools_screen.dart';

class PregnantHomeShell extends StatefulWidget {
  const PregnantHomeShell({
    super.key,
    this.userName = 'Ayesha',
    this.weeksPregnant = 12,
  });

  final String userName;
  final int weeksPregnant;

  @override
  State<PregnantHomeShell> createState() => _PregnantHomeShellState();
}

class _PregnantHomeShellState extends State<PregnantHomeShell> {
  int _index = 0;
  bool _loading = true;
  late String _userName =
      widget.userName.trim().isEmpty ? 'Friend' : widget.userName.trim();

  /// Keep tabs alive; keys let us scroll the visible tab to top without reload.
  final List<GlobalKey> _tabKeys =
      List<GlobalKey>.generate(5, (_) => GlobalKey());
  final _attention = CommunityAttention();
  bool _communityDot = false;

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId('pregnant');
    _attention.attach(
      journeyId: 'pregnant',
      onDot: (hasDot) {
        if (!mounted || hasDot == _communityDot) return;
        setState(() => _communityDot = hasDot);
      },
    );
    if (UserPreferences.instance.hasPregnancyDates) {
      UserPreferences.instance.ensureWeeksPregnant(widget.weeksPregnant);
    }
    _hydrateFromFirebase();
  }

  @override
  void dispose() {
    _attention.dispose();
    super.dispose();
  }

  Future<void> _hydrateFromFirebase() async {
    try {
      await Future.any([
        _hydrateBody(),
        Future<void>.delayed(const Duration(seconds: 8)),
      ]);
    } catch (_) {
      // Keep constructor values; prefs may already be set this session.
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _hydrateBody() async {
    final profile = await UserRepository.instance.getProfile();
    if (profile != null) {
      UserRepository.instance.hydrateLocalFromProfile(profile);
      final name = profile.displayName.trim().isEmpty
          ? profile.firstName
          : profile.displayName.trim();
      if (name.isNotEmpty) _userName = name;
    }
    await UserRepository.instance.hydrateLocalFromJourney('pregnant');
  }

  void _selectTab(int i) {
    if (i == _index) {
      jumpVerticalScrollablesToTop(_tabKeys[i].currentContext);
      return;
    }
    setState(() => _index = i);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      jumpVerticalScrollablesToTop(_tabKeys[i].currentContext);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.softPink,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.magenta),
        ),
      );
    }

    final firstName = _userName.split(RegExp(r'\s+')).first;
    final fullName = _userName.contains(' ') ? _userName : '$_userName Khan';
    final initial = firstName.isNotEmpty ? firstName[0].toUpperCase() : 'P';

    return ListenableBuilder(
      listenable: UserPreferences.instance,
      builder: (context, _) {
        final weeks = UserPreferences.instance.weeksPregnant;
        final pages = [
          PregnantHomeScreen(userName: firstName, weeksPregnant: weeks),
          InsightsScreen(weeksPregnant: weeks),
          PregnantToolsScreen(weeksPregnant: weeks),
          const PregnantCommunityScreen(
            journeyId: 'pregnant',
            journeyType: 'pregnant',
          ),
          PregnantProfileScreen(userName: fullName, weeksPregnant: weeks),
        ];

        return Scaffold(
          backgroundColor: AppColors.softPink,
          extendBody: true,
          // Keep all tabs mounted once — no reload on switch. Scroll resets
          // separately when returning to a tab (or after popping a tool).
          body: IndexedStack(
            index: _index,
            children: [
              for (var i = 0; i < pages.length; i++)
                KeyedSubtree(key: _tabKeys[i], child: pages[i]),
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
      },
    );
  }
}
