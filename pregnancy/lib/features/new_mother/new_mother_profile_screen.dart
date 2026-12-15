import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/services/auth_session.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../pregnant/pregnant_reminders_screen.dart';
import 'new_mother_community_screen.dart';
import 'new_mother_journal_screen.dart';
import 'new_mother_postpartum_checkup_screen.dart';
import 'new_mother_profile_edit_screen.dart';
import 'new_mother_settings_screen.dart';

/// New Mother profile — Firebase-backed insights and account menu.
class NewMotherProfileScreen extends StatefulWidget {
  const NewMotherProfileScreen({
    super.key,
    this.userName = 'Friend',
    this.daysPostpartum = 18,
    this.babyName = 'Baby',
    this.feedingType = 'Breastfeeding',
    this.onSelectTab,
    this.onProfileUpdated,
  });

  final String userName;
  final int daysPostpartum;
  final String babyName;
  final String feedingType;
  final ValueChanged<int>? onSelectTab;
  final void Function({
    String? userName,
    int? daysPostpartum,
    String? feedingType,
  })? onProfileUpdated;

  @override
  State<NewMotherProfileScreen> createState() => _NewMotherProfileScreenState();
}

class _NewMotherProfileScreenState extends State<NewMotherProfileScreen> {
  static const _journeyId = 'new_mother';

  late String _name = widget.userName;
  late String _babyName = widget.babyName;
  late String _feedingType = widget.feedingType;
  late int _daysPostpartum = widget.daysPostpartum;
  String _bio = "You're doing beautifully — one day at a time.";
  String _recoveryGoal = 'Feel stronger each week';
  int _age = 0;
  int _heightCm = 0;
  double _weightKg = 0;
  String _bloodGroup = '';
  DateTime? _deliveryDate;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _deliveryDate =
        DateTime.now().subtract(Duration(days: widget.daysPostpartum));
    _loadFromFirebase();
  }

  @override
  void didUpdateWidget(covariant NewMotherProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userName != widget.userName && widget.userName.trim().isNotEmpty) {
      _name = widget.userName;
    }
    if (oldWidget.babyName != widget.babyName) _babyName = widget.babyName;
    if (oldWidget.feedingType != widget.feedingType) {
      _feedingType = widget.feedingType;
    }
    if (oldWidget.daysPostpartum != widget.daysPostpartum) {
      _daysPostpartum = widget.daysPostpartum;
    }
  }

  DateTime? _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  int _daysSince(DateTime delivery) {
    final today = DateTime.now();
    final a = DateTime(today.year, today.month, today.day);
    final b = DateTime(delivery.year, delivery.month, delivery.day);
    return a.difference(b).inDays.clamp(0, 9999);
  }

  void _applyPersonalize(Map<String, dynamic>? personalize) {
    if (personalize == null) return;

    final bio = personalize['bio'] as String?;
    if (bio != null && bio.trim().isNotEmpty) _bio = bio.trim();

    final goal = personalize['recoveryGoal'] as String?;
    if (goal != null && goal.trim().isNotEmpty) _recoveryGoal = goal.trim();

    final height = personalize['heightCm'];
    if (height is num) _heightCm = height.round();

    final weight = personalize['weightKg'];
    if (weight is num) _weightKg = weight.toDouble();

    final blood = personalize['bloodGroup'] as String?;
    if (blood != null && blood.trim().isNotEmpty) {
      _bloodGroup = blood.trim();
    }

    final age = personalize['age'];
    if (age is num && age > 0) _age = age.round().clamp(0, 120);

    final feeding = personalize['feedingType'] as String?;
    if (feeding != null && feeding.trim().isNotEmpty) {
      _feedingType = feeding.trim();
    }

    final baby = personalize['babyName'] as String?;
    if (baby != null && baby.trim().isNotEmpty) _babyName = baby.trim();

    final delivery = _readDate(personalize['deliveryDate']);
    if (delivery != null) {
      _deliveryDate = delivery;
      _daysPostpartum = _daysSince(delivery);
    }
  }

  Future<void> _loadFromFirebase() async {
    try {
      final profile = await UserRepository.instance.getProfile();
      final journey =
          await UserRepository.instance.hydrateLocalFromJourney(_journeyId) ??
              await UserRepository.instance.getJourney(_journeyId);

      if (!mounted) return;

      setState(() {
        if (profile != null) {
          UserRepository.instance.hydrateLocalFromProfile(profile);
          if (profile.displayName.trim().isNotEmpty) {
            _name = profile.displayName.trim();
          }
          if (profile.babyName != null && profile.babyName!.trim().isNotEmpty) {
            _babyName = profile.babyName!.trim();
          }
          if (profile.daysPostpartum != null && profile.daysPostpartum! >= 0) {
            _daysPostpartum = profile.daysPostpartum!;
            _deliveryDate =
                DateTime.now().subtract(Duration(days: _daysPostpartum));
          }
        }
        if (journey != null) {
          final personalize = journey['personalize'];
          if (personalize is Map) {
            _applyPersonalize(Map<String, dynamic>.from(personalize));
          }
          final dates = journey['dates'];
          if (dates is Map) {
            final delivery = _readDate(dates['deliveryDate']);
            if (delivery != null) {
              _deliveryDate = delivery;
              _daysPostpartum = _daysSince(delivery);
            }
          }
          final days = journey['daysPostpartum'];
          if (days is num && days >= 0 && _deliveryDate == null) {
            _daysPostpartum = days.round();
            _deliveryDate =
                DateTime.now().subtract(Duration(days: _daysPostpartum));
          }
          final baby = journey['babyName'] as String?;
          if (baby != null && baby.trim().isNotEmpty) {
            _babyName = baby.trim();
          }
        }
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String get _heightLabel {
    if (_heightCm <= 0) return 'Not set';
    final totalInches = (_heightCm / 2.54).round();
    final feet = totalInches ~/ 12;
    final inches = totalInches % 12;
    return '$feet ft $inches in';
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  List<(IconData, String, String)> get _info => [
        (
          Icons.cake_outlined,
          'Age',
          _age > 0 ? '$_age years' : 'Not set',
        ),
        (Icons.height_rounded, 'Height', _heightLabel),
        (
          Icons.monitor_weight_outlined,
          'Weight',
          _weightKg > 0 ? '${_weightKg.round()} kg' : 'Not set',
        ),
        (
          Icons.bloodtype_outlined,
          'Blood Group',
          _bloodGroup.isEmpty ? 'Not set' : _bloodGroup,
        ),
        (
          Icons.child_friendly_outlined,
          'Delivery Date',
          _deliveryDate == null ? 'Not set' : _formatDate(_deliveryDate!),
        ),
        (
          Icons.child_care_rounded,
          'Baby',
          '$_babyName · Day $_daysPostpartum',
        ),
        (Icons.local_drink_outlined, 'Feeding', _feedingType),
        (Icons.favorite_border, 'Recovery Goal', _recoveryGoal),
      ];

  Future<void> _editProfile() async {
    final delivery = _deliveryDate ??
        DateTime.now().subtract(Duration(days: _daysPostpartum));
    final result = await Navigator.of(context).push<NewMotherProfileData>(
      MaterialPageRoute(
        builder: (_) => NewMotherProfileEditScreen(
          data: NewMotherProfileData(
            name: _name,
            bio: _bio,
            age: _age > 0 ? _age : 26,
            heightCm: _heightCm > 0 ? _heightCm : 162,
            weightKg: _weightKg,
            bloodGroup: _bloodGroup.isEmpty ? 'Unknown' : _bloodGroup,
            recoveryGoal: _recoveryGoal,
            deliveryDate: delivery,
            feedingType: _feedingType,
          ),
        ),
      ),
    );
    if (result == null || !mounted) return;

    setState(() => _saving = true);
    try {
      final days = _daysSince(result.deliveryDate);
      await UserRepository.instance.savePersonalize(
        journeyId: _journeyId,
        displayName: result.name,
        daysPostpartum: days,
        babyName: _babyName,
        personalize: {
          'bio': result.bio,
          'age': result.age,
          'heightCm': result.heightCm,
          'weightKg': result.weightKg,
          'bloodGroup': result.bloodGroup,
          'recoveryGoal': result.recoveryGoal,
          'feedingType': result.feedingType,
          'deliveryDate': Timestamp.fromDate(result.deliveryDate),
          'babyName': _babyName,
        },
      );
      await UserRepository.instance.saveJourneyDates(
        journeyId: _journeyId,
        deliveryDate: result.deliveryDate,
      );
      await NewMotherCheckupDeliverySync.realignToDelivery(result.deliveryDate);

      if (!mounted) return;
      setState(() {
        _name = result.name;
        _bio = result.bio;
        _age = result.age;
        _heightCm = result.heightCm;
        _weightKg = result.weightKg;
        _bloodGroup = result.bloodGroup;
        _recoveryGoal = result.recoveryGoal;
        _feedingType = result.feedingType;
        _deliveryDate = result.deliveryDate;
        _daysPostpartum = days;
        _saving = false;
      });
      widget.onProfileUpdated?.call(
        userName: result.name,
        daysPostpartum: days,
        feedingType: result.feedingType,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile saved'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  void _onMenu(BuildContext context, String label) {
    switch (label) {
      case 'My Reminders':
        _open(
          context,
          const PregnantRemindersScreen(journeyId: 'new_mother'),
        );
      case 'My Notes':
        _open(context, const NewMotherJournalScreen());
      case 'Community':
        _open(context, const NewMotherCommunityScreen(showBack: true));
      case 'App Settings':
        _open(context, const NewMotherSettingsScreen());
    }
  }

  @override
  Widget build(BuildContext context) {
    const menu = [
      (Icons.notifications_active_outlined, 'My Reminders'),
      (Icons.sticky_note_2_outlined, 'My Notes'),
      (Icons.groups_outlined, 'Community'),
      (Icons.settings_outlined, 'App Settings'),
    ];

    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.softPink,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.magenta),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFF8D7E4), Color(0xFFFFF5F7)],
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 12, 20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Text(
                          'My Profile',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        const Spacer(),
                        if (_saving)
                          const Padding(
                            padding: EdgeInsets.only(right: 8),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.magenta,
                              ),
                            ),
                          ),
                        IconButton(
                          tooltip: 'Edit profile',
                          onPressed: _saving ? null : _editProfile,
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: AppColors.textDark,
                          ),
                        ),
                        IconButton(
                          tooltip: 'App Settings',
                          onPressed: () => _onMenu(context, 'App Settings'),
                          icon: const Icon(
                            Icons.settings_outlined,
                            color: AppColors.textDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Stack(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.white, width: 3),
                          ),
                          child: const CircleAvatar(
                            radius: 48,
                            backgroundColor: AppColors.blush,
                            backgroundImage: AssetImage(
                              'assets/images/new_mother_home_hero_mama.png',
                            ),
                          ),
                        ),
                        Positioned(
                          right: 4,
                          bottom: 4,
                          child: Material(
                            color: AppColors.magenta,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: _saving ? null : _editProfile,
                              child: Container(
                                width: 32,
                                height: 32,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.white,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.edit_rounded,
                                  color: AppColors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _name,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'New Mother · Day $_daysPostpartum postpartum',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.magenta,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _bio,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            // Extra bottom space so Sign out clears the floating tab bar.
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'My Insights',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: _saving ? null : _editProfile,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.magenta,
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Edit profile',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < _info.length; i++) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: AppColors.blush,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  _info[i].$1,
                                  color: AppColors.magenta,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _info[i].$2,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  _info[i].$3,
                                  textAlign: TextAlign.end,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (i < _info.length - 1)
                          Divider(
                            height: 1,
                            indent: 56,
                            color: AppColors.mistPink.withValues(alpha: 0.7),
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < menu.length; i++) ...[
                        ListTile(
                          leading: Icon(menu[i].$1, color: AppColors.magenta),
                          title: Text(
                            menu[i].$2,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.skipGrey,
                          ),
                          onTap: () => _onMenu(context, menu[i].$2),
                        ),
                        if (i < menu.length - 1)
                          Divider(
                            height: 1,
                            indent: 56,
                            color: AppColors.mistPink.withValues(alpha: 0.7),
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.blush,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Rest when you can, ask for help, and celebrate small wins — you and baby are growing together 💗',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                            height: 1.4,
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.favorite, color: AppColors.magenta, size: 32),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const SignOutButton(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
