import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/auth_session.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/content_region_picker.dart';
import 'bride_notes_screen.dart';
import 'bride_profile_edit_screen.dart';
import 'bride_profile_tools_screen.dart';
import 'bride_settings_screen.dart';

class BrideProfileScreen extends StatefulWidget {
  const BrideProfileScreen({
    super.key,
    this.userName = 'Friend',
    this.personalize,
    this.onProfileSaved,
  });

  final String userName;
  final Map<String, dynamic>? personalize;
  final ValueChanged<BrideProfileData>? onProfileSaved;

  @override
  State<BrideProfileScreen> createState() => _BrideProfileScreenState();
}

class _BrideProfileScreenState extends State<BrideProfileScreen> {
  late String _name = widget.userName;
  String _bio = 'A healthy today for a beautiful tomorrow.';
  DateTime? _weddingDate;
  int _age = 0;
  int _heightCm = 0;
  double _weightKg = 0;
  double _goalWeightKg = 0;
  int _reminderCount = 0;
  int _notesCount = 0;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _applyPersonalize(widget.personalize);
    _weddingDate =
        UserPreferences.instance.weddingDate ?? _weddingDate;
    UserPreferences.instance.addListener(_onPrefsChanged);
    _loadFromFirebase();
  }

  @override
  void dispose() {
    UserPreferences.instance.removeListener(_onPrefsChanged);
    super.dispose();
  }

  void _onPrefsChanged() {
    if (!mounted) return;
    final wedding = UserPreferences.instance.weddingDate;
    if (wedding == null) return;
    if (_weddingDate != null &&
        _weddingDate!.year == wedding.year &&
        _weddingDate!.month == wedding.month &&
        _weddingDate!.day == wedding.day) {
      return;
    }
    setState(() => _weddingDate = wedding);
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

    final weight = personalize['weightKg'];
    if (weight is num) _weightKg = weight.toDouble();

    final goal = personalize['goalWeightKg'];
    if (goal is num) _goalWeightKg = goal.toDouble();

    final age = personalize['age'];
    if (age is num && age > 0) {
      _age = age.round().clamp(0, 120);
    } else {
      final dob = _readDate(personalize['dob']);
      if (dob != null) _age = _ageFromDob(dob);
    }

    final wedding = _readDate(personalize['weddingDate']);
    if (wedding != null) _weddingDate = wedding;
  }

  Future<void> _loadFromFirebase() async {
    try {
      final profile = await UserRepository.instance.getProfile();
      final journey = await UserRepository.instance.getJourney('bride');
      final counts = await UserRepository.instance.getProfileToolCounts(
        journeyId: 'bride',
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
          final dates = journey['dates'];
          if (dates is Map) {
            final wedding = _readDate(dates['weddingDate']);
            if (wedding != null) _weddingDate = wedding;
          }
          final personalize = journey['personalize'];
          if (personalize is Map) {
            _applyPersonalize(Map<String, dynamic>.from(personalize));
          }
        }
        // Prefer live prefs (same source as home countdown).
        final prefsWedding = UserPreferences.instance.weddingDate;
        if (prefsWedding != null) {
          _weddingDate = prefsWedding;
        } else if (_weddingDate != null) {
          UserPreferences.instance.setWeddingDate(_weddingDate!);
        }
        _reminderCount = counts['reminders'] ?? 0;
        _notesCount = counts['notes'] ?? 0;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _weddingDate =
            UserPreferences.instance.weddingDate ?? _weddingDate;
        _loading = false;
      });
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
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  int? get _daysToWedding {
    final wedding =
        UserPreferences.instance.weddingDate ?? _weddingDate;
    if (wedding == null) return null;
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final end = DateTime(wedding.year, wedding.month, wedding.day);
    return end.difference(start).inDays.clamp(0, 9999);
  }

  DateTime? get _effectiveWeddingDate =>
      UserPreferences.instance.weddingDate ?? _weddingDate;

  Future<void> _editProfile() async {
    final result = await Navigator.of(context).push<BrideProfileData>(
      MaterialPageRoute(
        builder: (_) => BrideProfileEditScreen(
          data: BrideProfileData(
            name: _name,
            bio: _bio,
            weddingDate: _effectiveWeddingDate ??
                DateTime.now().add(const Duration(days: 180)),
            age: _age > 0 ? _age : 25,
            heightCm: _heightCm > 0 ? _heightCm : 160,
            weightKg: _weightKg > 0 ? _weightKg : 60,
            goalWeightKg: _goalWeightKg > 0 ? _goalWeightKg : 55,
          ),
        ),
      ),
    );
    if (result == null || !mounted) return;

    setState(() {
      _name = result.name;
      _bio = result.bio;
      _weddingDate = result.weddingDate;
      _age = result.age;
      _heightCm = result.heightCm;
      _weightKg = result.weightKg;
      _goalWeightKg = result.goalWeightKg;
      _saving = true;
    });

    UserPreferences.instance.setWeddingDate(result.weddingDate);

    try {
      final now = DateTime.now();
      final approxDob = DateTime(now.year - result.age, now.month, now.day);
      final personalize = <String, dynamic>{
        'bio': result.bio,
        'age': result.age,
        'dob': Timestamp.fromDate(approxDob),
        'weddingDate': Timestamp.fromDate(result.weddingDate),
        'heightCm': result.heightCm,
        'weightKg': result.weightKg,
        'goalWeightKg': result.goalWeightKg,
        'region': UserPreferences.instance.isDesi ? 'desi' : 'international',
      };

      await UserRepository.instance.savePersonalize(
        journeyId: 'bride',
        personalize: personalize,
        displayName: result.name,
      );
      await UserRepository.instance.saveJourneyDates(
        journeyId: 'bride',
        weddingDate: result.weddingDate,
      );
      widget.onProfileSaved?.call(result);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile saved')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(UserRepository.instance.messageFor(error)),
          ),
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
            journeyId: UserPreferences.instance.journeyId ?? 'bride',
            onCountChanged: (count) {
              setState(() => _notesCount = count);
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
          journeyId: UserPreferences.instance.journeyId ?? 'bride',
          onCountChanged: (count) {
            setState(() {
              switch (type) {
                case BrideProfileToolType.reminders:
                  _reminderCount = count;
                case BrideProfileToolType.notes:
                  _notesCount = count;
                case BrideProfileToolType.bookmarks:
                case BrideProfileToolType.calendar:
                  break;
              }
            });
          },
        ),
      ),
    );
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
        final wedding = _effectiveWeddingDate;
        final days = _daysToWedding;
        return ListView(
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
                  padding: const EdgeInsets.fromLTRB(20, 8, 12, 24),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Profile',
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
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const BrideSettingsScreen(),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.settings_outlined,
                              color: Color(0xFF2C3A55),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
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
                              backgroundColor: AppColors.blush,
                              backgroundImage: AssetImage(
                                'assets/images/journey_bride.png',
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
                          color: Color(0xFF2C3A55),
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
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.diamond,
                              size: 14,
                              color: AppColors.magenta,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Bride-to-Be · ${UserPreferences.instance.region.shortLabel}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.magenta,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _bio,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.white.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.celebration_outlined,
                              color: AppColors.magenta,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                days == null
                                    ? 'Add your wedding date in Edit'
                                    : days == 0
                                        ? 'Your wedding is today!'
                                        : '$days days to your wedding',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF2C3A55),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              // Extra bottom space so Sign out clears the floating tab bar.
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'My Journey',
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
                        _JourneyRow(
                          icon: Icons.favorite_outline,
                          label: 'Wedding Date',
                          value: wedding == null
                              ? 'Not set'
                              : _formatDate(wedding),
                        ),
                        const Divider(
                          height: 1,
                          indent: 56,
                          color: Color(0xFFF3E8ED),
                        ),
                        _JourneyRow(
                          icon: Icons.cake_outlined,
                          label: 'Age',
                          value: _age > 0 ? '$_age years' : 'Not set',
                        ),
                        const Divider(
                          height: 1,
                          indent: 56,
                          color: Color(0xFFF3E8ED),
                        ),
                        _JourneyRow(
                          icon: Icons.height_rounded,
                          label: 'Height',
                          value: _heightLabel,
                        ),
                        const Divider(
                          height: 1,
                          indent: 56,
                          color: Color(0xFFF3E8ED),
                        ),
                        _JourneyRow(
                          icon: Icons.monitor_weight_outlined,
                          label: 'Current Weight',
                          value: _weightKg > 0
                              ? '${_weightKg.toStringAsFixed(0)} kg'
                              : 'Not set',
                        ),
                        const Divider(
                          height: 1,
                          indent: 56,
                          color: Color(0xFFF3E8ED),
                        ),
                        _JourneyRow(
                          icon: Icons.flag_outlined,
                          label: 'Goal Weight',
                          value: _goalWeightKg > 0
                              ? '${_goalWeightKg.toStringAsFixed(0)} kg'
                              : 'Not set',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const ContentRegionPicker(
                    title: 'Content style',
                    subtitle:
                        'Switch between Desi and International meals, tips, and pricing anytime.',
                  ),
                  const SizedBox(height: 16),
                  _MenuGroup(
                    items: [
                      (
                        Icons.notifications_active_outlined,
                        'My Reminders',
                        '$_reminderCount active',
                        () => _openTool(BrideProfileToolType.reminders),
                      ),
                      (
                        Icons.sticky_note_2_outlined,
                        'My Notes',
                        '$_notesCount saved',
                        () => _openTool(BrideProfileToolType.notes),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _MenuGroup(
                    items: [
                      (
                        Icons.settings_outlined,
                        'App Settings',
                        'Notifications & privacy',
                        () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const BrideSettingsScreen(),
                            ),
                          );
                        },
                      ),
                      (
                        Icons.help_outline_rounded,
                        'Help & Support',
                        'FAQs and contact',
                        () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const BrideHelpSupportScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () => AuthSession.confirmAndSignOut(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.magenta,
                        side: const BorderSide(color: AppColors.magenta),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Sign out',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _JourneyRow extends StatelessWidget {
  const _JourneyRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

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
              color: AppColors.blush,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.magenta, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textMuted,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2C3A55),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuGroup extends StatelessWidget {
  const _MenuGroup({required this.items});

  final List<(IconData, String, String, VoidCallback)> items;

  @override
  Widget build(BuildContext context) {
    return Container(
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
          for (var i = 0; i < items.length; i++) ...[
            ListTile(
              leading: Icon(items[i].$1, color: AppColors.magenta),
              title: Text(
                items[i].$2,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2C3A55),
                ),
              ),
              subtitle: Text(
                items[i].$3,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.skipGrey,
              ),
              onTap: items[i].$4,
            ),
            if (i < items.length - 1)
              const Divider(height: 1, indent: 56, color: Color(0xFFF3E8ED)),
          ],
        ],
      ),
    );
  }
}
