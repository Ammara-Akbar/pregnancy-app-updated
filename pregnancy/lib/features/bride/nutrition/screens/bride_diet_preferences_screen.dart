import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/app_colors.dart';
import '../models/bride_diet_models.dart';

class BrideDietPreferencesScreen extends StatefulWidget {
  const BrideDietPreferencesScreen({super.key});

  @override
  State<BrideDietPreferencesScreen> createState() =>
      _BrideDietPreferencesScreenState();
}

class _BrideDietPreferencesScreenState
    extends State<BrideDietPreferencesScreen> {
  static const _key = 'bride_diet_preferences_v1';

  bool _loading = true;
  BrideDietPreferences _prefs = const BrideDietPreferences();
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
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_key);
      if (raw != null && raw.isNotEmpty) {
        _prefs = BrideDietPreferences.fromMap(
          jsonDecode(raw) as Map<String, dynamic>,
        );
      }
      _allergyCtrl.text = _prefs.allergies.join(', ');
      _avoidCtrl.text = _prefs.foodsToAvoid.join(', ');
    } catch (_) {}
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    final next = _prefs.copyWith(
      allergies: _split(_allergyCtrl.text),
      foodsToAvoid: _split(_avoidCtrl.text),
    );
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_key, jsonEncode(next.toMap()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Preferences saved'),
        duration: Duration(seconds: 2),
      ),
    );
    Navigator.of(context).maybePop();
  }

  List<String> _split(String raw) {
    return raw
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
                    child: Row(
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
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                      children: [
                        const Text(
                          'Tell us what works for you. We’ll use this to personalize your bridal meal ideas.',
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.4,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _SwitchTile(
                          title: 'Vegetarian',
                          value: _prefs.vegetarian,
                          onChanged: (v) => setState(
                            () => _prefs = _prefs.copyWith(
                              vegetarian: v,
                              nonVegetarian: v ? false : _prefs.nonVegetarian,
                            ),
                          ),
                        ),
                        _SwitchTile(
                          title: 'Non-vegetarian',
                          value: _prefs.nonVegetarian,
                          onChanged: (v) => setState(
                            () => _prefs = _prefs.copyWith(
                              nonVegetarian: v,
                              vegetarian: v ? false : _prefs.vegetarian,
                            ),
                          ),
                        ),
                        _SwitchTile(
                          title: 'Halal',
                          value: _prefs.halal,
                          onChanged: (v) => setState(
                            () => _prefs = _prefs.copyWith(halal: v),
                          ),
                        ),
                        _SwitchTile(
                          title: 'Dairy-free',
                          value: _prefs.dairyFree,
                          onChanged: (v) => setState(
                            () => _prefs = _prefs.copyWith(dairyFree: v),
                          ),
                        ),
                        _SwitchTile(
                          title: 'Gluten-free',
                          value: _prefs.glutenFree,
                          onChanged: (v) => setState(
                            () => _prefs = _prefs.copyWith(glutenFree: v),
                          ),
                        ),
                        _SwitchTile(
                          title: 'Nut-free',
                          value: _prefs.nutFree,
                          onChanged: (v) => setState(
                            () => _prefs = _prefs.copyWith(nutFree: v),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _Field(
                          label: 'Allergies (comma separated)',
                          controller: _allergyCtrl,
                        ),
                        const SizedBox(height: 12),
                        _Field(
                          label: 'Foods to avoid',
                          controller: _avoidCtrl,
                          maxLines: 2,
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _save,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.magenta,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(28),
                              ),
                            ),
                            child: const Text(
                              'Save Preferences',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.mistPink),
      ),
      child: SwitchListTile(
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        value: value,
        activeThumbColor: AppColors.magenta,
        onChanged: onChanged,
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.controller,
    this.maxLines = 1,
  });

  final String label;
  final TextEditingController controller;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.mistPink),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.mistPink),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.magenta, width: 1.4),
        ),
      ),
    );
  }
}
