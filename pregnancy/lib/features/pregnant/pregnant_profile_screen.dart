import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/auth_session.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../bride/bride_notes_screen.dart';
import '../bride/bride_profile_tools_screen.dart';
import '../bride/bride_settings_screen.dart';
import 'pregnant_profile_edit_screen.dart';
import 'pregnant_reminders_screen.dart';
import 'pregnant_update_pregnancy_date_sheet.dart';

class PregnantProfileScreen extends StatefulWidget {
  const PregnantProfileScreen({
    super.key,
    this.userName = 'Friend',
    this.weeksPregnant = 12,
  });

  final String userName;
  final int weeksPregnant;

  @override
  State<PregnantProfileScreen> createState() => _PregnantProfileScreenState();
}

class _PregnantProfileScreenState extends State<PregnantProfileScreen> {
  static const _journeyId = 'pregnant';

  late String _name = widget.userName;
  String _bio = 'Growing a tiny miracle with love and care';
  int _age = 0;
  int _heightCm = 0;
  double _prePregnancyWeightKg = 0;
  double _weightKg = 0;
  String _bloodGroup = '';
  String _location = '';
  int _reminderCount = 0;
  int _notesCount = 0;
  int _bookmarkCount = 0;
  int _appointmentCount = 0;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    if (UserPreferences.instance.hasPregnancyDates) {
      UserPreferences.instance.ensureWeeksPregnant(widget.weeksPregnant);
    }
    _loadFromFirebase();
  }

  DateTime? _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  int _ageFromDob(DateTime dob) {
    final now = DateTime.now();
    var age = now.year - dob.year;
    if (now.month < dob.month ||
        (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return age.clamp(0, 120);
  }

  void _applyPersonalize(Map<String, dynamic>? personalize) {
    if (personalize == null) return;

    final bio = personalize['bio'] as String?;
    if (bio != null && bio.trim().isNotEmpty) _bio = bio.trim();

    final height = personalize['heightCm'];
    if (height is num) _heightCm = height.round();

    final preWeight = personalize['prePregnancyWeightKg'];
    if (preWeight is num) _prePregnancyWeightKg = preWeight.toDouble();

    final weight = personalize['weightKg'];
    if (weight is num) _weightKg = weight.toDouble();

    final blood = personalize['bloodGroup'] as String?;
    if (blood != null && blood.trim().isNotEmpty) {
      _bloodGroup = blood.trim();
    }

    final location = personalize['location'] as String?;
    if (location != null && location.trim().isNotEmpty) {
      _location = location.trim();
    }

    final age = personalize['age'];
    if (age is num && age > 0) {
      _age = age.round().clamp(0, 120);
    } else {
      final dob = _readDate(personalize['dob']);
      if (dob != null) _age = _ageFromDob(dob);
    }

    final due = _readDate(personalize['dueDate']);
    if (due != null) UserPreferences.instance.setDueDate(due);

    final lmp = _readDate(personalize['lastPeriodDate']);
    if (lmp != null && due == null) {
      UserPreferences.instance.setLastPeriodDate(lmp);
    }

    final weeks = personalize['weeksPregnant'];
    if (weeks is num) {
      UserPreferences.instance.ensureWeeksPregnant(weeks.round());
    }
  }

  Future<void> _loadFromFirebase() async {
    try {
      final profile = await UserRepository.instance.getProfile();
      final journey =
          await UserRepository.instance.hydrateLocalFromJourney(_journeyId) ??
              await UserRepository.instance.getJourney(_journeyId);
      final counts = await UserRepository.instance.getProfileToolCounts(
        journeyId: _journeyId,
      );

      if (!mounted) return;

      setState(() {
        if (profile != null && profile.displayName.trim().isNotEmpty) {
          _name = profile.displayName.trim();
        }
        if (profile != null) {
          UserRepository.instance.hydrateLocalFromProfile(profile);
        }
        if (journey != null) {
          final personalize = journey['personalize'];
          if (personalize is Map) {
            _applyPersonalize(Map<String, dynamic>.from(personalize));
          }
          final weeks = journey['weeksPregnant'];
          if (weeks is num) {
            UserPreferences.instance.ensureWeeksPregnant(weeks.round());
          }
        }
        _reminderCount = counts['reminders'] ?? 0;
        _notesCount = counts['notes'] ?? 0;
        _bookmarkCount = counts['bookmarks'] ?? 0;
        _appointmentCount = counts['calendar'] ?? 0;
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
    return '$feet ft $inches in ($_heightCm cm)';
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

  double get _completion {
    var filled = 0;
    const total = 8;
    if (_name.trim().isNotEmpty) filled++;
    if (_age > 0) filled++;
    if (_heightCm > 0) filled++;
    if (_prePregnancyWeightKg > 0) filled++;
    if (_weightKg > 0) filled++;
    if (_bloodGroup.trim().isNotEmpty && _bloodGroup != 'Unknown') filled++;
    if (_location.trim().isNotEmpty) filled++;
    // Pregnancy timing is always tracked via week / due date.
    filled++;
    return (filled / total).clamp(0.0, 1.0);
  }

  Future<void> _editProfile() async {
    final result = await Navigator.of(context).push<PregnantProfileData>(
      MaterialPageRoute(
        builder: (_) => PregnantProfileEditScreen(
          data: PregnantProfileData(
            name: _name,
            bio: _bio,
            age: _age > 0 ? _age : 25,
            heightCm: _heightCm > 0 ? _heightCm : 160,
            prePregnancyWeightKg:
                _prePregnancyWeightKg > 0 ? _prePregnancyWeightKg : 60,
            weightKg: _weightKg > 0 ? _weightKg : 63,
            bloodGroup: _bloodGroup.isEmpty ? 'Unknown' : _bloodGroup,
            location: _location,
          ),
        ),
      ),
    );
    if (result == null || !mounted) return;

    setState(() {
      _name = result.name;
      _bio = result.bio;
      _age = result.age;
      _heightCm = result.heightCm;
      _prePregnancyWeightKg = result.prePregnancyWeightKg;
      _weightKg = result.weightKg;
      _bloodGroup = result.bloodGroup;
      _location = result.location;
      _saving = true;
    });

    try {
      final now = DateTime.now();
      final approxDob = DateTime(now.year - result.age, now.month, now.day);
      await UserRepository.instance.savePersonalize(
        journeyId: _journeyId,
        displayName: result.name,
        weeksPregnant: UserPreferences.instance.weeksPregnant,
        personalize: {
          'bio': result.bio,
          'age': result.age,
          'dob': Timestamp.fromDate(approxDob),
          'heightCm': result.heightCm,
          'prePregnancyWeightKg': result.prePregnancyWeightKg,
          'weightKg': result.weightKg,
          'bloodGroup': result.bloodGroup,
          'location': result.location,
          'region':
              UserPreferences.instance.isDesi ? 'desi' : 'international',
          'dueDate': Timestamp.fromDate(UserPreferences.instance.dueDate),
          if (UserPreferences.instance.lastPeriodDate != null)
            'lastPeriodDate': Timestamp.fromDate(
              UserPreferences.instance.lastPeriodDate!,
            ),
          'weeksPregnant': UserPreferences.instance.weeksPregnant,
        },
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile saved')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(UserRepository.instance.messageFor(error))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _openTool(BrideProfileToolType type) {
    if (type == BrideProfileToolType.notes) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => BrideNotesScreen(
            journeyId: _journeyId,
            onCountChanged: (count) {
              setState(() => _notesCount = count);
            },
          ),
        ),
      );
      return;
    }

    if (type == BrideProfileToolType.reminders) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PregnantRemindersScreen(
            journeyId: _journeyId,
            weeksPregnant: widget.weeksPregnant,
            onCountChanged: (count) {
              setState(() => _reminderCount = count);
            },
          ),
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BrideProfileToolsScreen(
          type: type,
          journeyId: _journeyId,
          onCountChanged: (count) {
            setState(() {
              switch (type) {
                case BrideProfileToolType.reminders:
                  _reminderCount = count;
                case BrideProfileToolType.notes:
                  _notesCount = count;
                case BrideProfileToolType.bookmarks:
                  _bookmarkCount = count;
                case BrideProfileToolType.calendar:
                  _appointmentCount = count;
              }
            });
          },
        ),
      ),
    );
  }

  Future<void> _updatePregnancy() async {
    await showUpdatePregnancyDateSheet(context);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.magenta),
      );
    }

    return AnimatedBuilder(
      animation: UserPreferences.instance,
      builder: (context, _) {
        final weeks = UserPreferences.instance.weeksPregnant;
        final hasDates = UserPreferences.instance.hasPregnancyDates;
        final dueDate = UserPreferences.instance.dueDateOrNull;
        final completion = _completion;
        final pct = (completion * 100).round();

    return ColoredBox(
      color: const Color(0xFFFFF9F5),
      child: ListView(
      padding: EdgeInsets.zero,
      children: [
        Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFE8DC), Color(0xFFFFF9F5)],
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
                        'Profile',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF4A2A24),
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
                            onPressed: _editProfile,
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: Color(0xFF4A2A24),
                            ),
                            tooltip: 'Edit profile',
                          ),
                      IconButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const BrideSettingsScreen(),
                                ),
                              );
                            },
                        icon: const Icon(
                              Icons.settings_outlined,
                          color: Color(0xFF4A2A24),
                        ),
                            tooltip: 'App settings',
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
                              border: Border.all(
                                color: AppColors.white,
                                width: 3,
                              ),
                        ),
                        child: const CircleAvatar(
                          radius: 52,
                          backgroundColor: Color(0xFFFFE8DC),
                          backgroundImage: AssetImage(
                            'assets/images/journey_pregnant.png',
                          ),
                        ),
                      ),
                      Positioned(
                        right: 4,
                        bottom: 4,
                            child: GestureDetector(
                              onTap: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Photo update coming soon.',
                                    ),
                                  ),
                                );
                              },
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: AppColors.magenta,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.white,
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            color: Colors.white,
                            size: 16,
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
                      color: Color(0xFF4A2A24),
                    ),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                        onTap: _updatePregnancy,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                                '$weeks Weeks Pregnant',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.magenta,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.edit_rounded,
                            size: 14,
                            color: AppColors.magenta,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                      Text(
                        _bio,
                    textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF8A6A62),
                        ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFFFD2C2)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                        Row(
                      children: [
                            const Text(
                          'Profile Completion',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF4A2A24),
                          ),
                        ),
                            const Spacer(),
                        Text(
                              '$pct%',
                              style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.magenta,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: completion,
                        minHeight: 7,
                            backgroundColor: const Color(0xFFFFD2C2),
                        color: AppColors.magenta,
                      ),
                    ),
                    const SizedBox(height: 8),
                        Text(
                          completion >= 1
                              ? 'Your profile is complete.'
                              : 'Complete your profile to get better recommendations.',
                          style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF8A6A62),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  const Text(
                    'My Information',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF4A2A24),
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                        onPressed: _editProfile,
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
                  border: Border.all(color: const Color(0xFFFFD2C2)),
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
                        _InfoRow(
                      icon: Icons.cake_outlined,
                      label: 'Age',
                          value: _age > 0 ? '$_age years' : 'Not set',
                    ),
                    const Divider(
                      height: 1,
                      indent: 56,
                      color: Color(0xFFFFE8DC),
                    ),
                        _InfoRow(
                      icon: Icons.height_rounded,
                      label: 'Height',
                          value: _heightLabel,
                    ),
                    const Divider(
                      height: 1,
                      indent: 56,
                      color: Color(0xFFFFE8DC),
                    ),
                        _InfoRow(
                      icon: Icons.monitor_weight_outlined,
                      label: 'Pre-pregnancy Weight',
                          value: _prePregnancyWeightKg > 0
                              ? '${_prePregnancyWeightKg.toStringAsFixed(0)} kg'
                              : 'Not set',
                    ),
                    const Divider(
                      height: 1,
                      indent: 56,
                      color: Color(0xFFFFE8DC),
                    ),
                        _InfoRow(
                      icon: Icons.monitor_weight_outlined,
                      label: 'Current Weight',
                          value: _weightKg > 0
                              ? '${_weightKg.toStringAsFixed(0)} kg'
                              : 'Not set',
                    ),
                    const Divider(
                      height: 1,
                      indent: 56,
                      color: Color(0xFFFFE8DC),
                    ),
                        _InfoRow(
                      icon: Icons.bloodtype_outlined,
                      label: 'Blood Group',
                          value: _bloodGroup.isEmpty ? 'Not set' : _bloodGroup,
                    ),
                    const Divider(
                      height: 1,
                      indent: 56,
                      color: Color(0xFFFFE8DC),
                    ),
                    InkWell(
                          onTap: _updatePregnancy,
                      child: _InfoRow(
                        icon: Icons.event_outlined,
                        label: 'Due Date',
                        value: hasDates && dueDate != null
                            ? _formatDate(dueDate)
                            : 'Not set',
                        trailing: const Icon(
                          Icons.edit_rounded,
                          size: 16,
                          color: AppColors.magenta,
                        ),
                      ),
                    ),
                    const Divider(
                      height: 1,
                      indent: 56,
                      color: Color(0xFFFFE8DC),
                    ),
                    InkWell(
                          onTap: _updatePregnancy,
                      child: _InfoRow(
                        icon: Icons.child_care_outlined,
                        label: 'Pregnancy week',
                            value: hasDates ? 'Week $weeks' : 'Not set',
                        trailing: const Icon(
                          Icons.edit_rounded,
                          size: 16,
                          color: AppColors.magenta,
                        ),
                      ),
                    ),
                    const Divider(
                      height: 1,
                      indent: 56,
                      color: Color(0xFFFFE8DC),
                    ),
                        _InfoRow(
                      icon: Icons.location_on_outlined,
                      label: 'Location',
                          value: _location.isEmpty ? 'Not set' : _location,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFFFD2C2)),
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
                        _MenuTile(
                          icon: Icons.notifications_active_outlined,
                          title: 'My Reminders',
                          subtitle: '$_reminderCount active',
                          onTap: () =>
                              _openTool(BrideProfileToolType.reminders),
                        ),
                        const Divider(
                          height: 1,
                          indent: 56,
                          color: Color(0xFFFFE8DC),
                        ),
                        _MenuTile(
                          icon: Icons.sticky_note_2_outlined,
                          title: 'My Notes',
                          subtitle: '$_notesCount saved',
                          onTap: () => _openTool(BrideProfileToolType.notes),
                        ),
                        const Divider(
                          height: 1,
                          indent: 56,
                          color: Color(0xFFFFE8DC),
                        ),
                        _MenuTile(
                          icon: Icons.bookmark_border_rounded,
                          title: 'Saved Articles',
                          subtitle: '$_bookmarkCount saved',
                          onTap: () =>
                              _openTool(BrideProfileToolType.bookmarks),
                        ),
                        const Divider(
                          height: 1,
                          indent: 56,
                          color: Color(0xFFFFE8DC),
                        ),
                        _MenuTile(
                          icon: Icons.event_available_outlined,
                          title: 'My Appointments',
                          subtitle: '$_appointmentCount upcoming',
                          onTap: () =>
                              _openTool(BrideProfileToolType.calendar),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFFFD2C2)),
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
                        _MenuTile(
                          icon: Icons.settings_outlined,
                          title: 'App Settings',
                          subtitle: 'Notifications & privacy',
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const BrideSettingsScreen(),
                              ),
                            );
                          },
                        ),
                        const Divider(
                          height: 1,
                          indent: 56,
                          color: Color(0xFFFFE8DC),
                        ),
                        _MenuTile(
                          icon: Icons.help_outline_rounded,
                          title: 'Help & Support',
                          subtitle: 'FAQs and contact',
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    const BrideHelpSupportScreen(),
                              ),
                            );
                          },
                        ),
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
      },
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.magenta),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
          color: Color(0xFF4A2A24),
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 12, color: Color(0xFF8A6A62)),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.skipGrey,
      ),
      onTap: onTap,
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFFFE8DC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.magenta, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: Color(0xFF8A6A62)),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF4A2A24),
              ),
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 6), trailing!],
        ],
      ),
    );
  }
}
