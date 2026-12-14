import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/navigation/scroll_to_top.dart';
import '../../core/preferences/user_preferences.dart';
import '../../core/services/device_location.dart';
import '../../core/services/reminder_notification_service.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/insta_bottom_bar.dart';
import '../insights/insights_screen.dart';
import 'new_mother_baby_profile_screen.dart';
import 'new_mother_community_screen.dart';
import 'new_mother_home_screen.dart';
import 'new_mother_profile_screen.dart';
import 'new_mother_tools_screen.dart';

class NewMotherHomeShell extends StatefulWidget {
  const NewMotherHomeShell({
    super.key,
    this.userName = 'Ayesha',
    this.babyName = 'Aaira',
    this.daysPostpartum = 18,
    this.babyWeightKg = 6.20,
    this.babyHeightCm = 62.0,
    this.feedingType = 'Breastfeeding',
  });

  final String userName;
  final String babyName;
  final int daysPostpartum;
  final double babyWeightKg;
  final double babyHeightCm;
  final String feedingType;

  @override
  State<NewMotherHomeShell> createState() => _NewMotherHomeShellState();
}

class _NewMotherHomeShellState extends State<NewMotherHomeShell> {
  int _index = 0;
  late String _userName = widget.userName;
  late int _daysPostpartum = widget.daysPostpartum;
  late NewMotherBabyProfileData _baby;
  final List<GlobalKey> _tabKeys =
      List<GlobalKey>.generate(5, (_) => GlobalKey());

  /// Only build a tab the first time it is opened; keep it alive after that.
  final Set<int> _visited = {0};
  final List<Widget?> _pages = List<Widget?>.filled(5, null);
  StreamSubscription<List<Map<String, dynamic>>>? _offerAlerts;
  final Set<String> _seenOfferAlerts = {};
  bool _offerAlertsReady = false;
  bool _communityDot = false;

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId('new_mother');
    _watchOfferRequestAlerts();
    _baby = NewMotherBabyProfileData(
      name: widget.babyName,
      weightKg: widget.babyWeightKg,
      heightCm: widget.babyHeightCm,
      feeding: widget.feedingType,
      birthDate: DateTime.now().subtract(Duration(days: widget.daysPostpartum)),
    );
    _ensurePage(0);
    // Keep Community ready so the bottom-bar tab opens it immediately.
    _ensurePage(3);
    // Ask for location once the mother home opens, so nearby offers are ready.
    DeviceLocation.instance.prepare();
    // Hydrate in background — do not block first paint.
    _hydrateFromFirebase();
  }

  @override
  void dispose() {
    _offerAlerts?.cancel();
    super.dispose();
  }

  bool _alertsOnPhone(Map<String, dynamic> item) {
    final type = item['type']?.toString();
    if (type == 'support_message' ||
        type == 'help_message' ||
        type == 'help_offer' ||
        type == 'community_reply' ||
        type == 'group_message') {
      return true;
    }
    if (type != 'offer_request') return false;
    final action = item['actionStatus']?.toString() ?? '';
    return action.isEmpty || action == 'pending';
  }

  void _watchOfferRequestAlerts() {
    _offerAlerts = UserRepository.instance
        .watchJourneyNotifications(journeyId: 'new_mother')
        .listen((items) {
      final dot = items.any(UserRepository.instance.isCommunityAlert);
      if (dot != _communityDot && mounted) {
        setState(() => _communityDot = dot);
      }
      final pending = [
        for (final item in items)
          if (_alertsOnPhone(item) && item['isRead'] != true) item,
      ];
      if (!_offerAlertsReady) {
        _offerAlertsReady = true;
        for (final item in pending) {
          final id = item['id']?.toString() ?? '';
          if (id.isNotEmpty) _seenOfferAlerts.add(id);
        }
        return;
      }
      for (final item in pending) {
        final id = item['id']?.toString() ?? '';
        if (id.isEmpty || !_seenOfferAlerts.add(id)) continue;
        final message = item['type']?.toString() == 'support_message';
        ReminderNotificationService.instance.showInstant(
          id: id.hashCode & 0x7fffffff,
          title: item['title']?.toString() ??
              (message ? 'New support message' : 'New offer request'),
          body: item['body']?.toString() ??
              (message
                  ? 'Open Notifications to read it.'
                  : 'Open Notifications to accept or cancel.'),
        );
      }
    });
  }

  Widget _createPage(int i) {
    switch (i) {
      case 0:
        return NewMotherHomeScreen(
          userName: _userName,
          babyName: _baby.name,
          daysPostpartum: _daysPostpartum,
          onSelectTab: _selectTab,
          onDeliveryDateChanged: (days, date) {
            setState(() {
              _daysPostpartum = days;
              _baby = _baby.copyWith(birthDate: date);
              _refreshVisitedPages();
            });
          },
        );
      case 1:
        return const InsightsScreen();
      case 2:
        return const NewMotherToolsScreen();
      case 3:
        return NewMotherCommunityScreen(
          key: const ValueKey('new_mother_community_tab'),
          showBack: false,
          userName: _userName,
        );
      case 4:
        return NewMotherProfileScreen(
          userName: _userName,
          daysPostpartum: _daysPostpartum,
          babyName: _baby.name,
          feedingType: _baby.feeding,
          onSelectTab: _selectTab,
          onProfileUpdated: _onProfileUpdated,
        );
      default:
        return const SizedBox.shrink();
    }
  }

  void _ensurePage(int i) {
    final existing = _pages[i];
    if (existing == null) {
      _pages[i] = _createPage(i);
      return;
    }
    // If an older tab was cached at Community index, replace it.
    if (i == 3 && existing is! NewMotherCommunityScreen) {
      _pages[i] = _createPage(i);
    }
  }

  void _refreshVisitedPages() {
    for (final i in _visited) {
      _pages[i] = _createPage(i);
    }
    // Always keep Community wired to tab index 3.
    _pages[3] = _createPage(3);
    _visited.add(3);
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

  Future<void> _hydrateBody() async {
    final profile = await UserRepository.instance.getProfile();
    if (profile != null) {
      UserRepository.instance.hydrateLocalFromProfile(profile);
      if (profile.displayName.trim().isNotEmpty) {
        _userName = profile.displayName.trim().split(RegExp(r'\s+')).first;
      }
      if (profile.babyName != null && profile.babyName!.trim().isNotEmpty) {
        _baby = _baby.copyWith(name: profile.babyName!.trim());
      }
      if (profile.daysPostpartum != null && profile.daysPostpartum! >= 0) {
        _daysPostpartum = profile.daysPostpartum!;
      }
    }

    final journey =
        await UserRepository.instance.hydrateLocalFromJourney('new_mother');
    if (journey == null) return;

    final personalize = journey['personalize'];
    if (personalize is Map) {
      final map = Map<String, dynamic>.from(personalize);
      final feeding = map['feedingType']?.toString();
      if (feeding != null && feeding.trim().isNotEmpty) {
        _baby = _baby.copyWith(feeding: feeding.trim());
      }
      final baby = map['babyName']?.toString();
      if (baby != null && baby.trim().isNotEmpty) {
        _baby = _baby.copyWith(name: baby.trim());
      }
      final weight = map['babyWeightKg'];
      if (weight is num) {
        _baby = _baby.copyWith(weightKg: weight.toDouble());
      }
      final height = map['babyHeightCm'];
      if (height is num) {
        _baby = _baby.copyWith(heightCm: height.toDouble());
      }
    }

    final dates = journey['dates'];
    if (dates is Map) {
      final raw = dates['deliveryDate'];
      DateTime? d;
      if (raw is Timestamp) {
        d = raw.toDate();
      } else if (raw is DateTime) {
        d = raw;
      } else if (raw is String) {
        d = DateTime.tryParse(raw);
      }
      if (d != null) {
        final today = DateTime.now();
        final a = DateTime(today.year, today.month, today.day);
        final b = DateTime(d.year, d.month, d.day);
        _daysPostpartum = a.difference(b).inDays.clamp(0, 9999);
        _baby = _baby.copyWith(birthDate: d);
      }
    }

    final days = journey['daysPostpartum'];
    if (days is num && days >= 0) {
      _daysPostpartum = days.round();
    }
    final babyName = journey['babyName']?.toString();
    if (babyName != null && babyName.trim().isNotEmpty) {
      _baby = _baby.copyWith(name: babyName.trim());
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
      if (index == 3) {
        // Always show the Community screen for this tab.
        _pages[3] = _createPage(3);
      } else {
        _ensurePage(index);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      jumpVerticalScrollablesToTop(_tabKeys[index].currentContext);
    });
  }

  void _onProfileUpdated({
    String? userName,
    int? daysPostpartum,
    String? feedingType,
  }) {
    setState(() {
      if (userName != null && userName.trim().isNotEmpty) {
        _userName = userName.trim().split(RegExp(r'\s+')).first;
      }
      if (daysPostpartum != null) _daysPostpartum = daysPostpartum;
      if (feedingType != null && feedingType.trim().isNotEmpty) {
        _baby = _baby.copyWith(feeding: feedingType.trim());
      }
      _refreshVisitedPages();
    });
  }

  @override
  Widget build(BuildContext context) {
    final name = _userName.trim().isEmpty ? 'M' : _userName.trim();
    final initial = name[0].toUpperCase();

    return Scaffold(
      backgroundColor: AppColors.softPink,
      extendBody: true,
      body: IndexedStack(
        index: _index,
        children: [
          for (var i = 0; i < 5; i++)
            KeyedSubtree(
              key: _tabKeys[i],
              child: _pages[i] ?? const SizedBox.shrink(),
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
