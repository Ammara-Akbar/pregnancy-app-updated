import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/auth_session.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../bride/bride_notes_screen.dart';
import '../bride/bride_profile_tools_screen.dart';
import '../bride/bride_settings_screen.dart';
import '../pregnant/pregnant_reminders_screen.dart';
import 'miscarriage_checkup_screen.dart';
import 'miscarriage_profile_edit_screen.dart';

/// Miscarriage profile — Firebase-backed insights and account menu.
/// Layout matches the existing soft-pink profile UI.
class MiscarriageProfileScreen extends StatefulWidget {
  const MiscarriageProfileScreen({
    super.key,
    this.userName = 'Ayesha Khan',
    this.daysSinceLoss = 18,
    this.onProfileUpdated,
  });

  final String userName;
  final int daysSinceLoss;
  final void Function({String? userName, int? daysSinceLoss})? onProfileUpdated;

  @override
  State<MiscarriageProfileScreen> createState() =>
      _MiscarriageProfileScreenState();
}

class _MiscarriageProfileScreenState extends State<MiscarriageProfileScreen> {
  static const _journeyId = 'miscarriage_support';

  static const _menu = [
    (Icons.notifications_active_outlined, 'My Reminders'),
    (Icons.sticky_note_2_outlined, 'My Notes'),
    (Icons.bookmark_border_rounded, 'Saved Articles'),
    (Icons.event_available_outlined, 'My Appointments'),
    (Icons.settings_outlined, 'Settings'),
  ];

  late String _name = widget.userName;
  late int _daysSinceLoss = widget.daysSinceLoss;
  String _bio = "You're stronger than you think.";
  String _statusLine = 'Healing & Growing 🌸';
  String _goal = 'Healthy Pregnancy';
  int _age = 0;
  int _heightCm = 0;
  double _weightKg = 0;
  String _bloodGroup = '';
  int _cycleLength = 0;
  DateTime? _lmpDate;
  DateTime? _miscarriageDate;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _miscarriageDate =
        DateTime.now().subtract(Duration(days: widget.daysSinceLoss));
    _loadFromFirebase();
  }

  @override
  void didUpdateWidget(covariant MiscarriageProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userName != widget.userName &&
        widget.userName.trim().isNotEmpty) {
      _name = widget.userName;
    }
    if (oldWidget.daysSinceLoss != widget.daysSinceLoss) {
      _daysSinceLoss = widget.daysSinceLoss;
      _miscarriageDate ??=
          DateTime.now().subtract(Duration(days: widget.daysSinceLoss));
    }
  }

  DateTime? _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  int _daysSince(DateTime date) {
    final today = DateTime.now();
    final a = DateTime(today.year, today.month, today.day);
    final b = DateTime(date.year, date.month, date.day);
    return a.difference(b).inDays.clamp(0, 9999);
  }

  void _applyPersonalize(Map<String, dynamic> personalize) {
    final bio = personalize['bio'] as String?;
    if (bio != null && bio.trim().isNotEmpty) _bio = bio.trim();

    final status = personalize['statusLine'] as String?;
    if (status != null && status.trim().isNotEmpty) {
      _statusLine = status.trim();
    }

    final goal = (personalize['goal'] ?? personalize['recoveryGoal']) as String?;
    if (goal != null && goal.trim().isNotEmpty) _goal = goal.trim();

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

    final cycle = personalize['cycleLength'];
    if (cycle is num && cycle > 0) {
      _cycleLength = cycle.round().clamp(21, 45);
    }

    final lmp = _readDate(
      personalize['lmpDate'] ?? personalize['lastPeriodDate'],
    );
    if (lmp != null) _lmpDate = lmp;

    final loss = _readDate(
      personalize['miscarriageDate'] ?? personalize['lossDate'],
    );
    if (loss != null) {
      _miscarriageDate = loss;
      _daysSinceLoss = _daysSince(loss);
    }

    final days = personalize['daysSinceLoss'];
    if (days is num && days >= 0 && loss == null) {
      _daysSinceLoss = days.round();
      _miscarriageDate =
          DateTime.now().subtract(Duration(days: _daysSinceLoss));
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
        }
        if (journey != null) {
          final personalize = journey['personalize'];
          if (personalize is Map) {
            _applyPersonalize(Map<String, dynamic>.from(personalize));
          }
          final dates = journey['dates'];
          if (dates is Map) {
            final loss = _readDate(
              dates['miscarriageDate'] ?? dates['lossDate'],
            );
            if (loss != null) {
              _miscarriageDate = loss;
              _daysSinceLoss = _daysSince(loss);
            }
            final lmp = _readDate(
              dates['lastPeriodDate'] ?? dates['lmpDate'],
            );
            if (lmp != null) _lmpDate = lmp;
          }
          final days = journey['daysSinceLoss'];
          if (days is num && days >= 0 && _miscarriageDate == null) {
            _daysSinceLoss = days.round();
            _miscarriageDate =
                DateTime.now().subtract(Duration(days: _daysSinceLoss));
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
          Icons.event_outlined,
          'Last Menstrual Period',
          _lmpDate == null ? 'Not set' : _formatDate(_lmpDate!),
        ),
        (
          Icons.favorite_border,
          'Miscarriage Date',
          _miscarriageDate == null
              ? 'Not set'
              : _formatDate(_miscarriageDate!),
        ),
        (
          Icons.loop_rounded,
          'Cycle Length',
          _cycleLength > 0 ? '$_cycleLength days' : 'Not set',
        ),
        (
          Icons.flag_outlined,
          'Goal',
          _goal.trim().isEmpty ? 'Not set' : _goal,
        ),
      ];

  Future<void> _editProfile() async {
    final loss = _miscarriageDate ??
        DateTime.now().subtract(Duration(days: _daysSinceLoss));
    final lmp = _lmpDate ?? loss.subtract(const Duration(days: 30));
    final result = await Navigator.of(context).push<MiscarriageProfileData>(
      MaterialPageRoute(
        builder: (_) => MiscarriageProfileEditScreen(
          data: MiscarriageProfileData(
            name: _name,
            bio: _bio,
            age: _age > 0 ? _age : 26,
            heightCm: _heightCm > 0 ? _heightCm : 160,
            weightKg: _weightKg,
            bloodGroup: _bloodGroup.isEmpty ? 'Unknown' : _bloodGroup,
            lmpDate: lmp,
            miscarriageDate: loss,
            cycleLength: _cycleLength > 0 ? _cycleLength : 28,
            goal: _goal,
          ),
        ),
      ),
    );
    if (result == null || !mounted) return;

    setState(() => _saving = true);
    try {
      final days = _daysSince(result.miscarriageDate);
      await UserRepository.instance.savePersonalize(
        journeyId: _journeyId,
        displayName: result.name,
        personalize: {
          'bio': result.bio,
          'statusLine': _statusLine,
          'age': result.age,
          'heightCm': result.heightCm,
          'weightKg': result.weightKg,
          'bloodGroup': result.bloodGroup,
          'goal': result.goal,
          'cycleLength': result.cycleLength,
          'daysSinceLoss': days,
          'lmpDate': Timestamp.fromDate(result.lmpDate),
          'miscarriageDate': Timestamp.fromDate(result.miscarriageDate),
          'lastPeriodDate': Timestamp.fromDate(result.lmpDate),
        },
      );
      await UserRepository.instance.saveJourneyDates(
        journeyId: _journeyId,
        lastPeriodDate: result.lmpDate,
        miscarriageDate: result.miscarriageDate,
      );
      await MiscarriageCheckupLossSync.ensureAndRealign(result.miscarriageDate);

      if (!mounted) return;
      setState(() {
        _name = result.name;
        _bio = result.bio;
        _age = result.age;
        _heightCm = result.heightCm;
        _weightKg = result.weightKg;
        _bloodGroup = result.bloodGroup;
        _goal = result.goal;
        _cycleLength = result.cycleLength;
        _lmpDate = result.lmpDate;
        _miscarriageDate = result.miscarriageDate;
        _daysSinceLoss = days;
        _saving = false;
      });
      widget.onProfileUpdated?.call(
        userName: result.name,
        daysSinceLoss: days,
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

  void _open(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  void _onMenu(String label) {
    switch (label) {
      case 'My Reminders':
        _open(const PregnantRemindersScreen(journeyId: _journeyId));
      case 'My Notes':
        _open(const BrideNotesScreen(journeyId: _journeyId));
      case 'Saved Articles':
        _open(
          const BrideProfileToolsScreen(
            type: BrideProfileToolType.bookmarks,
            journeyId: _journeyId,
          ),
        );
      case 'My Appointments':
        _open(MiscarriageCheckupScreen(daysSinceLoss: _daysSinceLoss));
      case 'Settings':
        UserPreferences.instance.setJourneyId(_journeyId);
        _open(const BrideSettingsScreen());
    }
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
                            color: Color(0xFF2C3A55),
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
                          onPressed: _saving
                              ? null
                              : () => _onMenu('Settings'),
                          icon: const Icon(
                            Icons.settings_outlined,
                            color: Color(0xFF2C3A55),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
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
                          'assets/images/journey_bride.png',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _name,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2C3A55),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _statusLine,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.magenta,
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
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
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
                        color: Color(0xFF2C3A55),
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
                        'Edit',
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
                              Text(
                                _info[i].$3,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF2C3A55),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (i < _info.length - 1)
                          const Divider(
                            height: 1,
                            indent: 56,
                            color: Color(0xFFF3E8ED),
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
                      for (var i = 0; i < _menu.length; i++) ...[
                        ListTile(
                          leading: Icon(_menu[i].$1, color: AppColors.magenta),
                          title: Text(
                            _menu[i].$2,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF2C3A55),
                            ),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.skipGrey,
                          ),
                          onTap: () => _onMenu(_menu[i].$2),
                        ),
                        if (i < _menu.length - 1)
                          const Divider(
                            height: 1,
                            indent: 56,
                            color: Color(0xFFF3E8ED),
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFCE8EF),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                        child: Text(
                          'You are healing beautifully 💗 Take your time. You are enough.',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2C3A55),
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
