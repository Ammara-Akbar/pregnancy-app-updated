import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
/// New Mother app settings — reminders, privacy, and content region.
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
  bool _feedingReminders = true;
  bool _recoveryReminders = true;
  bool _appointmentAlerts = true;
  bool _communityAlerts = false;
  bool _privateProfile = true;

  @override
  void initState() {
    super.initState();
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
        _push = data['pushNotifications'] == true;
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
          'Settings',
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
                      subtitle: 'General app alerts',
                      value: _push,
                      onChanged: (v) => _setToggle(() => _push = v),
                    ),
                    _ToggleRow(
                      title: 'Feeding & baby care',
                      subtitle: 'Feed, diaper, and sleep nudges',
                      value: _feedingReminders,
                      onChanged: (v) =>
                          _setToggle(() => _feedingReminders = v),
                    ),
                    _ToggleRow(
                      title: 'Recovery reminders',
                      subtitle: 'Water, rest, and gentle exercise',
                      value: _recoveryReminders,
                      onChanged: (v) =>
                          _setToggle(() => _recoveryReminders = v),
                    ),
                    _ToggleRow(
                      title: 'Appointments',
                      subtitle: 'Checkups for you and baby',
                      value: _appointmentAlerts,
                      onChanged: (v) =>
                          _setToggle(() => _appointmentAlerts = v),
                    ),
                    _ToggleRow(
                      title: 'Community',
                      subtitle: 'Group and expert updates',
                      value: _communityAlerts,
                      onChanged: (v) =>
                          _setToggle(() => _communityAlerts = v),
                      showDivider: false,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'Privacy & content',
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
                      subtitle: 'Hide personal details in community',
                      value: _privateProfile,
                      onChanged: (v) =>
                          _setToggle(() => _privateProfile = v),
                      showDivider: false,
                    ),
                  ],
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
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SwitchListTile.adaptive(
          value: value,
          onChanged: onChanged,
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
