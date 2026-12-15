import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/reminder_notification_service.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

class BrideSettingsScreen extends StatefulWidget {
  const BrideSettingsScreen({super.key});

  @override
  State<BrideSettingsScreen> createState() => _BrideSettingsScreenState();
}

class _BrideSettingsScreenState extends State<BrideSettingsScreen> {
  bool _loading = true;
  bool _saving = false;

  bool _push = true;
  bool _email = false;
  bool _habitReminders = true;
  bool _communityAlerts = false;
  bool _privateProfile = true;

  String get _journeyId =>
      UserPreferences.instance.journeyId ?? 'bride';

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
        SnackBar(
          content: Text(UserRepository.instance.messageFor(e)),
        ),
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
      backgroundColor: const Color(0xFFFFF5F7),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFF5F7),
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: Color(0xFF2C3A55),
          ),
        ),
        title: const Text(
          'App Settings',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2C3A55),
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
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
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
                          color: Color(0xFF2C3A55),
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
                    color: Color(0xFF2C3A55),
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
                      subtitle: 'Vitamins, meals, water, and workouts',
                      value: _habitReminders,
                      enabled: !_saving,
                      onChanged: (v) =>
                          _setToggle(() => _habitReminders = v),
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
                    color: Color(0xFF2C3A55),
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

class BrideHelpSupportScreen extends StatelessWidget {
  const BrideHelpSupportScreen({super.key});

  static const _faqs = [
    (
      'Where do I upload lab reports?',
      'Go to the Reports tab and tap Add report.'
    ),
    (
      'Can I edit my wedding date?',
      'Yes — Profile → My Journey → Edit.'
    ),
    (
      'Is my data private?',
      'You can keep your profile private in App Settings.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF5F7),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFF5F7),
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: Color(0xFF2C3A55),
          ),
        ),
        title: const Text(
          'Help & Support',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2C3A55),
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                colors: [Color(0xFFFFF0F5), Color(0xFFF8D7E4)],
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Need help?',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2C3A55),
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Browse FAQs or contact our support team. We usually reply within 24 hours.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'FAQs',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2C3A55),
            ),
          ),
          const SizedBox(height: 10),
          for (final faq in _faqs) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    faq.$1,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2C3A55),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    faq.$2,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Support request sent to help@sehatmaa.app'),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.magenta,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Contact support',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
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
      ),
      child: Column(children: children),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.showDivider = true,
    this.enabled = true,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool showDivider;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SwitchListTile(
          title: Text(
            title,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2C3A55),
            ),
          ),
          subtitle: subtitle == null
              ? null
              : Text(
                  subtitle!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
          value: value,
          activeThumbColor: AppColors.magenta,
          onChanged: enabled ? onChanged : null,
        ),
        if (showDivider)
          const Divider(height: 1, indent: 16, endIndent: 16),
      ],
    );
  }
}
