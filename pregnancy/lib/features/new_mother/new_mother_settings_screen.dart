import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/reminder_notification_service.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

/// App Settings for the new-mother journey — same options as pregnancy.
class NewMotherSettingsScreen extends StatefulWidget {
  const NewMotherSettingsScreen({super.key});

  @override
  State<NewMotherSettingsScreen> createState() =>
      _NewMotherSettingsScreenState();
}

class _NewMotherSettingsScreenState extends State<NewMotherSettingsScreen> {
  static const _journeyId = 'new_mother';

  bool _loading = true;
  bool _saving = false;

  bool _push = true;
  bool _email = false;
  bool _habitReminders = true;
  bool _feedingReminders = true;
  bool _recoveryReminders = true;
  bool _appointmentAlerts = true;
  bool _communityAlerts = false;
  bool _privateProfile = true;

  String get _accountEmail {
    final email = FirebaseAuth.instance.currentUser?.email?.trim() ?? '';
    return email.isEmpty ? 'Signed in' : email;
  }

  String get _accountName {
    final name =
        FirebaseAuth.instance.currentUser?.displayName?.trim() ?? '';
    return name.isEmpty ? 'Your account' : name;
  }

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await UserRepository.instance.getAppSettings(
        journeyId: _journeyId,
      );
      if (!mounted) return;
      setState(() {
        _push = data['pushNotifications'] != false;
        _email = data['emailUpdates'] == true;
        _habitReminders = data['habitReminders'] != false;
        _feedingReminders = data['feedingReminders'] != false;
        _recoveryReminders = data['recoveryReminders'] != false;
        _appointmentAlerts = data['appointmentAlerts'] != false;
        _communityAlerts = data['communityAlerts'] == true;
        _privateProfile = data['privateProfile'] != false;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Map<String, dynamic> get _payload => {
        'pushNotifications': _push,
        'emailUpdates': _email,
        'habitReminders': _habitReminders,
        'feedingReminders': _feedingReminders,
        'recoveryReminders': _recoveryReminders,
        'appointmentAlerts': _appointmentAlerts,
        'communityAlerts': _communityAlerts,
        'privateProfile': _privateProfile,
      };

  Future<void> _persist() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await UserRepository.instance.saveAppSettings(
        journeyId: _journeyId,
        settings: _payload,
      );
      await ReminderNotificationService.instance.syncFromRepository(
        journeyId: _journeyId,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _setToggle(void Function() apply) async {
    setState(apply);
    await _persist();
  }

  Future<void> _onPushChanged(bool value) async {
    if (value) {
      final granted =
          await ReminderNotificationService.instance.ensurePermissions();
      if (!granted && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ReminderNotificationService.instance.lastError ??
                  'Notification permission is required for push alerts.',
            ),
          ),
        );
      }
    }
    await _setToggle(() => _push = value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      appBar: AppBar(
        backgroundColor: AppColors.softPink,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: AppColors.textDark,
          ),
        ),
        title: const Text(
          'App Settings',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        centerTitle: true,
        actions: [
          if (_saving)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.magenta,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.magenta),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                _SettingsCard(
                  children: [
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.blush,
                        child: Text(
                          _accountName.isNotEmpty
                              ? _accountName[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            color: AppColors.magenta,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      title: Text(
                        _accountName,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      subtitle: Text(
                        _accountEmail,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'Notifications',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 10),
                _SettingsCard(
                  children: [
                    _ToggleRow(
                      title: 'Push notifications',
                      subtitle: 'Device alerts for reminders and updates',
                      value: _push,
                      enabled: !_saving,
                      onChanged: _onPushChanged,
                    ),
                    _ToggleRow(
                      title: 'Email updates',
                      subtitle: 'Tips and product news by email',
                      value: _email,
                      enabled: !_saving,
                      onChanged: (v) => _setToggle(() => _email = v),
                    ),
                    _ToggleRow(
                      title: 'Habit reminders',
                      subtitle: 'Feeding, recovery, water, and daily habits',
                      value: _habitReminders,
                      enabled: !_saving,
                      onChanged: (v) =>
                          _setToggle(() => _habitReminders = v),
                    ),
                    _ToggleRow(
                      title: 'Feeding & baby care',
                      subtitle: 'Feed, diaper, and sleep nudges',
                      value: _feedingReminders,
                      enabled: !_saving,
                      onChanged: (v) =>
                          _setToggle(() => _feedingReminders = v),
                    ),
                    _ToggleRow(
                      title: 'Recovery reminders',
                      subtitle: 'Water, rest, and gentle exercise',
                      value: _recoveryReminders,
                      enabled: !_saving,
                      onChanged: (v) =>
                          _setToggle(() => _recoveryReminders = v),
                    ),
                    _ToggleRow(
                      title: 'Appointments',
                      subtitle: 'Checkups for you and baby',
                      value: _appointmentAlerts,
                      enabled: !_saving,
                      onChanged: (v) =>
                          _setToggle(() => _appointmentAlerts = v),
                    ),
                    _ToggleRow(
                      title: 'Community alerts',
                      subtitle: 'Group messages and activity',
                      value: _communityAlerts,
                      enabled: !_saving,
                      onChanged: (v) =>
                          _setToggle(() => _communityAlerts = v),
                      showDivider: false,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'Privacy',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 10),
                _SettingsCard(
                  children: [
                    _ToggleRow(
                      title: 'Private profile',
                      subtitle: 'Hide your profile from community discovery',
                      value: _privateProfile,
                      enabled: !_saving,
                      onChanged: (v) =>
                          _setToggle(() => _privateProfile = v),
                      showDivider: false,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Changes save to your account automatically and apply right away.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    height: 1.35,
                  ),
                ),
              ],
            ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.showDivider = true,
    this.enabled = true,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool showDivider;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SwitchListTile.adaptive(
          value: value,
          onChanged: enabled ? onChanged : null,
          activeTrackColor: AppColors.magenta,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14),
          title: Text(
            title,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            indent: 14,
            endIndent: 14,
            color: AppColors.mistPink.withValues(alpha: 0.8),
          ),
      ],
    );
  }
}
