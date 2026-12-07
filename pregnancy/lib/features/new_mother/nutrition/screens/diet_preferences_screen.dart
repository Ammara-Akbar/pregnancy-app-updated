import 'package:flutter/material.dart';

import '../../../../core/services/user_repository.dart';
import '../../../../core/theme/app_colors.dart';
import '../data/nm_nutrition_firebase.dart';
import '../models/diet_plan_model.dart';

class DietPreferencesScreen extends StatefulWidget {
  const DietPreferencesScreen({super.key});

  @override
  State<DietPreferencesScreen> createState() => _DietPreferencesScreenState();
}

class _DietPreferencesScreenState extends State<DietPreferencesScreen> {
  bool _loading = true;
  bool _saving = false;
  DietPreferences _prefs = const DietPreferences();
  final _allergyCtrl = TextEditingController();
  final _avoidCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _allergyCtrl.dispose();
    _avoidCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final prefs = await NmNutritionFirebase.loadDietPreferences();
      _prefs = prefs;
      _allergyCtrl.text = _prefs.allergies.join(', ');
      _avoidCtrl.text = _prefs.foodsToAvoid.join(', ');
      _notesCtrl.text = _prefs.notes;
    } catch (_) {}
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    if (_saving) return;
    final next = _prefs.copyWith(
      allergies: _split(_allergyCtrl.text),
      foodsToAvoid: _split(_avoidCtrl.text),
      notes: _notesCtrl.text.trim(),
    );
    setState(() => _saving = true);
    try {
      await NmNutritionFirebase.saveDietPreferences(next);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Preferences saved'),
          duration: Duration(seconds: 2),
        ),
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
                          'We’ll personalize meals around nutrition — calories, protein, iron, calcium and hydration — not cuisine style.',
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.4,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.blush,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.ringPink),
                          ),
                          child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Helpful postpartum targets',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textDark,
                                ),
                              ),
                              SizedBox(height: 8),
                              Text(
                                '• Extra calories if breastfeeding (often ~300–500/day)\n'
                                '• Protein at most meals for healing\n'
                                '• Iron + vitamin C pairing; calcium-rich foods\n'
                                '• Fluids throughout the day\n'
                                '• Confirm needs with your clinician',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.45,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ],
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
                          title: 'Breastfeeding',
                          value: _prefs.breastfeeding,
                          onChanged: (v) => setState(
                            () => _prefs = _prefs.copyWith(breastfeeding: v),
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
                        ),
                        const SizedBox(height: 12),
                        _Field(
                          label: 'Other notes',
                          controller: _notesCtrl,
                          maxLines: 3,
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _saving ? null : _save,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.magenta,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(28),
                              ),
                            ),
                            child: _saving
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Save Preferences',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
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
