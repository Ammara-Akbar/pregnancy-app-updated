import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/content_region_picker.dart';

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
  bool _communityAlerts = true;
  bool _privateProfile = true;
  String _language = 'en';

  String get _journeyId =>
      UserPreferences.instance.journeyId ?? 'bride';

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
        _email = data['emailUpdates'] == true;
        _habitReminders = data['habitReminders'] == true;
        _communityAlerts = data['communityAlerts'] == true;
        _privateProfile = data['privateProfile'] == true;
        _language = data['language']?.toString() ?? 'en';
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
        'language': _language,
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
        SnackBar(content: Text('Could not save settings: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _setToggle(void Function() apply) async {
    setState(apply);
    await _persist();
  }

  Future<void> _pickLanguage() async {
    final next = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Language',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2C3A55),
                  ),
                ),
                const SizedBox(height: 8),
                _LanguageOption(
                  label: 'English',
                  selected: _language == 'en',
                  onTap: () => Navigator.pop(ctx, 'en'),
                ),
                _LanguageOption(
                  label: 'English + Urdu tips',
                  selected: _language == 'en_ur',
                  onTap: () => Navigator.pop(ctx, 'en_ur'),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (next == null || next == _language) return;
    await _setToggle(() => _language = next);
  }

  String get _languageLabel =>
      _language == 'en_ur' ? 'English + Urdu tips' : 'English';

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
                const ContentRegionPicker(
                  title: 'Content style',
                  subtitle: 'Desi or International guidance across the app.',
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
                      subtitle: 'General app alerts on this device',
                      value: _push,
                      onChanged: (v) => _setToggle(() => _push = v),
                    ),
                    _ToggleRow(
                      title: 'Email updates',
                      subtitle: 'Tips and product news by email',
                      value: _email,
                      onChanged: (v) => _setToggle(() => _email = v),
                    ),
                    _ToggleRow(
                      title: 'Habit reminders',
                      subtitle: 'Vitamins, meals, water, and workouts',
                      value: _habitReminders,
                      onChanged: (v) =>
                          _setToggle(() => _habitReminders = v),
                    ),
                    _ToggleRow(
                      title: 'Community alerts',
                      subtitle: 'Group messages and activity',
                      value: _communityAlerts,
                      onChanged: (v) =>
                          _setToggle(() => _communityAlerts = v),
                      showDivider: false,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'Privacy & language',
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
                      onChanged: (v) =>
                          _setToggle(() => _privateProfile = v),
                    ),
                    ListTile(
                      onTap: _pickLanguage,
                      title: const Text(
                        'Language',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2C3A55),
                        ),
                      ),
                      subtitle: Text(
                        _languageLabel,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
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
      'How do I change Desi / International content?',
      'Open Profile or Settings and switch Content style anytime.'
    ),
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

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? AppColors.magenta : const Color(0xFF2C3A55),
        ),
      ),
      trailing: selected
          ? const Icon(Icons.check_rounded, color: AppColors.magenta)
          : null,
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
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool showDivider;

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
          onChanged: onChanged,
        ),
        if (showDivider)
          const Divider(height: 1, indent: 16, endIndent: 16),
      ],
    );
  }
}
