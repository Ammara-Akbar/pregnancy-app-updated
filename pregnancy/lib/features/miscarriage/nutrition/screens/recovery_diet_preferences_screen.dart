import 'package:flutter/material.dart';

import '../../../../core/services/user_repository.dart';
import '../../../../core/theme/app_colors.dart';
import '../data/ms_nutrition_firebase.dart';
import '../models/recovery_diet_models.dart';

class RecoveryDietPreferencesScreen extends StatefulWidget {
  const RecoveryDietPreferencesScreen({super.key});

  @override
  State<RecoveryDietPreferencesScreen> createState() =>
      _RecoveryDietPreferencesScreenState();
}

class _RecoveryDietPreferencesScreenState
    extends State<RecoveryDietPreferencesScreen> {
  bool _loading = true;
  bool _saving = false;
  RecoveryDietPreferences _prefs = const RecoveryDietPreferences();
  final _allergyCtrl = TextEditingController();
  final _avoidCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _allergyCtrl.dispose();
    _avoidCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      _prefs = await MsNutritionFirebase.loadDietPreferences();
      _allergyCtrl.text = _prefs.allergies.join(', ');
      _avoidCtrl.text = _prefs.foodsToAvoid.join(', ');
    } catch (_) {}
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final next = _prefs.copyWith(
      allergies: _split(_allergyCtrl.text),
      foodsToAvoid: _split(_avoidCtrl.text),
    );
    try {
      await MsNutritionFirebase.saveDietPreferences(next);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preferences saved')),
      );
      Navigator.of(context).maybePop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  List<String> _split(String raw) => raw
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded),
                        color: AppColors.textDark,
                        iconSize: 18,
                      ),
                      const Expanded(
                        child: Text(
                          'Diet Preferences',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'We’ll use these preferences to filter meal replacements. Never ignore a known allergy.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _switchTile(
                    'Vegetarian',
                    _prefs.vegetarian,
                    (v) => setState(
                      () => _prefs = _prefs.copyWith(vegetarian: v),
                    ),
                  ),
                  _switchTile(
                    'Dairy-free',
                    _prefs.dairyFree,
                    (v) => setState(
                      () => _prefs = _prefs.copyWith(dairyFree: v),
                    ),
                  ),
                  _switchTile(
                    'Gluten-free',
                    _prefs.glutenFree,
                    (v) => setState(
                      () => _prefs = _prefs.copyWith(glutenFree: v),
                    ),
                  ),
                  _switchTile(
                    'Nut-free',
                    _prefs.nutFree,
                    (v) => setState(
                      () => _prefs = _prefs.copyWith(nutFree: v),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _allergyCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Allergies (comma-separated)',
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _avoidCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Foods to avoid (comma-separated)',
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.magenta,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: _saving
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Save preferences',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _switchTile(
    String title,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: SwitchListTile.adaptive(
        value: value,
        onChanged: onChanged,
        activeTrackColor: AppColors.magenta,
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
      ),
    );
  }
}
