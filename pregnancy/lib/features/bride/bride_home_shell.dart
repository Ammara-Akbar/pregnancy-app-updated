import 'package:flutter/material.dart';

import '../../core/community/community_attention.dart';
import '../../core/navigation/scroll_to_top.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/insta_bottom_bar.dart';
import '../insights/insights_screen.dart';
import 'bride_community_screen.dart';
import 'bride_home_screen.dart';
import 'bride_profile_edit_screen.dart';
import 'bride_profile_screen.dart';
import 'bride_tools_screen.dart';

class BrideHomeShell extends StatefulWidget {
  const BrideHomeShell({
    super.key,
    this.userName = 'Friend',
    this.displayName,
  });

  /// Short greeting name (usually first name).
  final String userName;

  /// Full profile display name for the Profile tab.
  final String? displayName;

  @override
  State<BrideHomeShell> createState() => _BrideHomeShellState();
}

class _BrideHomeShellState extends State<BrideHomeShell> {
  int _index = 0;
  late String _firstName = widget.userName.trim().isEmpty
      ? 'Friend'
      : widget.userName.trim();
  late String _fullName =
      (widget.displayName ?? widget.userName).trim().isEmpty
          ? _firstName
          : (widget.displayName ?? widget.userName).trim();
  bool _loading = true;
  Map<String, dynamic>? _personalize;
  List<Widget> _pages = const [];
  final List<GlobalKey> _tabKeys =
      List<GlobalKey>.generate(5, (_) => GlobalKey());
  final _attention = CommunityAttention();
  bool _communityDot = false;

  @override
  void initState() {
    super.initState();
    _attention.attach(
      journeyId: 'bride',
      onDot: (hasDot) {
        if (!mounted || hasDot == _communityDot) return;
        setState(() => _communityDot = hasDot);
      },
    );
    _hydrateFromFirebase();
  }

  @override
  void dispose() {
    _attention.dispose();
    super.dispose();
  }

  void _buildPages() {
    _pages = [
      BrideHomeScreen(userName: _firstName),
      const InsightsScreen(),
      const BrideToolsScreen(),
      const BrideCommunityScreen(),
      BrideProfileScreen(
        userName: _fullName,
        personalize: _personalize,
        onProfileSaved: _onProfileSaved,
      ),
    ];
  }

  void _onProfileSaved(BrideProfileData data) {
    setState(() {
      _fullName = data.name.trim().isEmpty ? _fullName : data.name.trim();
      final parts = _fullName.split(RegExp(r'\s+'));
      _firstName = parts.isEmpty ? 'Friend' : parts.first;
      _personalize = {
        ...?_personalize,
        'heightCm': data.heightCm,
        'weightKg': data.weightKg,
        'goalWeightKg': data.goalWeightKg,
        'bio': data.bio,
        'age': data.age,
        'weddingDate': data.weddingDate,
      };
      _buildPages();
    });
  }

  Future<void> _hydrateFromFirebase() async {
    try {
      await Future.any([
        _hydrateBody(),
        Future<void>.delayed(const Duration(seconds: 8)),
      ]);
    } catch (_) {
      // Keep constructor names; prefs may already be set from this session.
    }
    if (!mounted) return;
    setState(() {
      _buildPages();
      _loading = false;
    });
  }

  Future<void> _hydrateBody() async {
    final profile = await UserRepository.instance.getProfile();
    if (profile != null) {
      UserRepository.instance.hydrateLocalFromProfile(profile);
      _firstName = profile.firstName;
      _fullName = profile.displayName.trim().isEmpty
          ? profile.firstName
          : profile.displayName.trim();
    }

    final journey =
        await UserRepository.instance.hydrateLocalFromJourney('bride');
    final personalize = journey?['personalize'];
    if (personalize is Map<String, dynamic>) {
      _personalize = personalize;
    } else if (personalize is Map) {
      _personalize = Map<String, dynamic>.from(personalize);
    }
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
        backgroundColor: Color(0xFFFFF5F7),
        body: Center(
          child: CircularProgressIndicator(color: AppColors.magenta),
        ),
      );
    }

    final initial =
        _firstName.isNotEmpty ? _firstName[0].toUpperCase() : 'B';

    return Scaffold(
      backgroundColor: const Color(0xFFFFF5F7),
      extendBody: true,
      body: IndexedStack(
        index: _index,
        children: [
          for (var i = 0; i < _pages.length; i++)
            KeyedSubtree(key: _tabKeys[i], child: _pages[i]),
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
