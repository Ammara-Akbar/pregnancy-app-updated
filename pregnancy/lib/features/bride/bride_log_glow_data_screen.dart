import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class GlowLogResult {
  const GlowLogResult({
    required this.skinIndex,
    required this.glasses,
    required this.sleepHours,
    required this.sunIndex,
    required this.dietIndex,
    required this.exerciseIndex,
    required this.hitWaterGoal,
    required this.tookSupplements,
    required this.stressIndex,
    required this.moodIndex,
    required this.notes,
  });

  final int skinIndex; // 0–4 Poor→Amazing
  final int glasses;
  final double sleepHours;
  final int sunIndex; // 0–3
  final int dietIndex; // 0–3
  final int exerciseIndex; // 0–3
  final bool hitWaterGoal;
  final bool tookSupplements;
  final int stressIndex; // 0–3 Low→High
  final int moodIndex; // 0–4
  final String notes;

  factory GlowLogResult.fromMap(Map<String, dynamic> map) {
    return GlowLogResult(
      skinIndex: (map['skinIndex'] as num?)?.toInt() ?? 2,
      glasses: (map['glasses'] as num?)?.toInt() ?? 0,
      sleepHours: (map['sleepHours'] as num?)?.toDouble() ?? 0,
      sunIndex: (map['sunIndex'] as num?)?.toInt() ?? 0,
      dietIndex: (map['dietIndex'] as num?)?.toInt() ?? 0,
      exerciseIndex: (map['exerciseIndex'] as num?)?.toInt() ?? 0,
      hitWaterGoal: map['hitWaterGoal'] == true,
      tookSupplements: map['tookSupplements'] == true,
      stressIndex: (map['stressIndex'] as num?)?.toInt() ?? 0,
      moodIndex: (map['moodIndex'] as num?)?.toInt() ?? 2,
      notes: map['notes']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'skinIndex': skinIndex,
      'glasses': glasses,
      'sleepHours': sleepHours,
      'sunIndex': sunIndex,
      'dietIndex': dietIndex,
      'exerciseIndex': exerciseIndex,
      'hitWaterGoal': hitWaterGoal,
      'tookSupplements': tookSupplements,
      'stressIndex': stressIndex,
      'moodIndex': moodIndex,
      'notes': notes,
      'scorePercent': scorePercent,
      'skinLabel': skinLabel,
      'stressLabel': stressLabel,
    };
  }

  int get scorePercent {
    final skin = (skinIndex + 1) / 5;
    final water = (glasses / 8).clamp(0.0, 1.0);
    final sleep = (sleepHours / 8).clamp(0.0, 1.0);
    final sun = 1.0 - (sunIndex / 3) * 0.35;
    final diet = (dietIndex + 1) / 4;
    final exercise = (exerciseIndex + 1) / 4;
    final stress = 1.0 - (stressIndex / 3) * 0.7;
    final mood = (moodIndex + 1) / 5;
    final extras =
        ((hitWaterGoal ? 1.0 : 0.5) + (tookSupplements ? 1.0 : 0.5)) / 2;
    final score = (skin * 0.18 +
            water * 0.14 +
            sleep * 0.14 +
            sun * 0.08 +
            diet * 0.12 +
            exercise * 0.1 +
            stress * 0.12 +
            mood * 0.08 +
            extras * 0.04)
        .clamp(0.2, 0.98);
    return (score * 100).round();
  }

  String get skinLabel {
    const labels = ['Poor', 'Average', 'Good', 'Great', 'Amazing'];
    return labels[skinIndex.clamp(0, 4)];
  }

  String get stressLabel {
    const labels = ['Low', 'Mild', 'Moderate', 'High'];
    return labels[stressIndex.clamp(0, 3)];
  }
}

/// 3-step wizard to log bridal glow data.
class BrideLogGlowDataScreen extends StatefulWidget {
  const BrideLogGlowDataScreen({
    super.key,
    this.initial,
  });

  final GlowLogResult? initial;

  @override
  State<BrideLogGlowDataScreen> createState() => _BrideLogGlowDataScreenState();
}

class _BrideLogGlowDataScreenState extends State<BrideLogGlowDataScreen> {
  static const _bg = Color(0xFFFFF5F7);

  int _step = 0;

  late int _skinIndex;
  late int _glasses;
  late double _sleepHours;
  late int _sunIndex;
  late int _dietIndex;
  late int _exerciseIndex;
  late bool _hitWaterGoal;
  late bool _tookSupplements;
  late int _stressIndex;
  late int _moodIndex;
  late final TextEditingController _notesCtrl;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _skinIndex = initial?.skinIndex ?? 3;
    _glasses = initial?.glasses ?? 6;
    _sleepHours = initial?.sleepHours ?? 7.5;
    _sunIndex = initial?.sunIndex ?? 1;
    _dietIndex = initial?.dietIndex ?? 2;
    _exerciseIndex = initial?.exerciseIndex ?? 2;
    _hitWaterGoal = initial?.hitWaterGoal ?? true;
    _tookSupplements = initial?.tookSupplements ?? true;
    _stressIndex = initial?.stressIndex ?? 0;
    _moodIndex = initial?.moodIndex ?? 2;
    _notesCtrl = TextEditingController(text: initial?.notes ?? '');
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  void _next() {
    if (_step < 2) {
      setState(() => _step++);
      return;
    }
    final result = GlowLogResult(
      skinIndex: _skinIndex,
      glasses: _glasses,
      sleepHours: _sleepHours,
      sunIndex: _sunIndex,
      dietIndex: _dietIndex,
      exerciseIndex: _exerciseIndex,
      hitWaterGoal: _hitWaterGoal,
      tookSupplements: _tookSupplements,
      stressIndex: _stressIndex,
      moodIndex: _moodIndex,
      notes: _notesCtrl.text.trim(),
    );
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        centerTitle: true,
        foregroundColor: AppColors.textDark,
        title: const Text(
          'Log Glow Data',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
            child: _StepHeader(step: _step),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              children: [
                if (_step == 0) _buildSkinStep(),
                if (_step == 1) _buildLifestyleStep(),
                if (_step == 2) _buildMoodStep(),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _next,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: AppColors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    _step < 2 ? 'Next' : 'Save & See Result',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkinStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionLabel('Skin Condition'),
        const SizedBox(height: 4),
        const _Question('How is your skin today?'),
        const SizedBox(height: 10),
        _EmojiRow(
          items: const [
            ('😫', 'Poor'),
            ('😐', 'Average'),
            ('😊', 'Good'),
            ('😍', 'Great'),
            ('🤩', 'Amazing'),
          ],
          selected: _skinIndex,
          onSelect: (i) => setState(() => _skinIndex = i),
        ),
        const SizedBox(height: 22),
        const _SectionLabel('Hydration'),
        const SizedBox(height: 4),
        const _Question('How much water did you drink today?'),
        const SizedBox(height: 10),
        _StepperRow(
          label: '$_glasses Glasses',
          onMinus: () {
            if (_glasses > 0) setState(() => _glasses--);
          },
          onPlus: () {
            if (_glasses < 12) setState(() => _glasses++);
          },
        ),
        const SizedBox(height: 22),
        const _SectionLabel('Sleep'),
        const SizedBox(height: 4),
        const _Question('How many hours did you sleep last night?'),
        const SizedBox(height: 10),
        _StepperRow(
          label:
              '${_sleepHours % 1 == 0 ? _sleepHours.toInt() : _sleepHours} Hours',
          onMinus: () {
            if (_sleepHours > 4) {
              setState(() => _sleepHours = (_sleepHours - 0.5).clamp(4, 12));
            }
          },
          onPlus: () {
            if (_sleepHours < 12) {
              setState(() => _sleepHours = (_sleepHours + 0.5).clamp(4, 12));
            }
          },
        ),
        const SizedBox(height: 22),
        const _SectionLabel('Sun Exposure'),
        const SizedBox(height: 4),
        const _Question('How much time were you in sun?'),
        const SizedBox(height: 10),
        _SegmentRow(
          labels: const ['None', '< 15 min', '15-30 min', '> 30 min'],
          selected: _sunIndex,
          onSelect: (i) => setState(() => _sunIndex = i),
        ),
      ],
    );
  }

  Widget _buildLifestyleStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionLabel('Diet Quality'),
        const SizedBox(height: 4),
        const _Question('How was your diet today?'),
        const SizedBox(height: 10),
        _EmojiRow(
          items: const [
            ('🍲', 'Poor'),
            ('😐', 'Average'),
            ('😋', 'Good'),
            ('🥗', 'Excellent'),
          ],
          selected: _dietIndex,
          onSelect: (i) => setState(() => _dietIndex = i),
        ),
        const SizedBox(height: 22),
        const _SectionLabel('Exercise'),
        const SizedBox(height: 4),
        const _Question('Did you exercise today?'),
        const SizedBox(height: 10),
        _EmojiRow(
          items: const [
            ('🚶', 'No'),
            ('🚶', 'Light'),
            ('🏋️', 'Moderate'),
            ('🏃', 'Intense'),
          ],
          selected: _exerciseIndex,
          onSelect: (i) => setState(() => _exerciseIndex = i),
        ),
        const SizedBox(height: 22),
        const _SectionLabel('Water Intake Goal'),
        const SizedBox(height: 4),
        const _Question('Did you complete your water goal?'),
        const SizedBox(height: 10),
        _YesNoRow(
          value: _hitWaterGoal,
          onChanged: (v) => setState(() => _hitWaterGoal = v),
        ),
        const SizedBox(height: 22),
        const _SectionLabel('Supplements'),
        const SizedBox(height: 4),
        const _Question('Did you take your supplements?'),
        const SizedBox(height: 10),
        _YesNoRow(
          value: _tookSupplements,
          onChanged: (v) => setState(() => _tookSupplements = v),
        ),
      ],
    );
  }

  Widget _buildMoodStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionLabel('Stress Level'),
        const SizedBox(height: 4),
        const _Question('How stressed were you today?'),
        const SizedBox(height: 10),
        _EmojiRow(
          items: const [
            ('🌿', 'Low'),
            ('😟', 'Mild'),
            ('😰', 'Moderate'),
            ('😫', 'High'),
          ],
          selected: _stressIndex,
          onSelect: (i) => setState(() => _stressIndex = i),
        ),
        const SizedBox(height: 22),
        const _SectionLabel('Mood'),
        const SizedBox(height: 4),
        const _Question('What was your overall mood?'),
        const SizedBox(height: 10),
        _EmojiRow(
          items: const [
            ('☹️', 'Bad'),
            ('😐', 'Okay'),
            ('😊', 'Good'),
            ('😁', 'Great'),
            ('😍', 'Amazing'),
          ],
          selected: _moodIndex,
          onSelect: (i) => setState(() => _moodIndex = i),
        ),
        const SizedBox(height: 22),
        const _SectionLabel('Notes (Optional)'),
        const SizedBox(height: 4),
        const _Question('How was your day?'),
        const SizedBox(height: 8),
        TextField(
          controller: _notesCtrl,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: 'Write a few words...',
            hintStyle: const TextStyle(color: AppColors.skipGrey),
            filled: true,
            fillColor: AppColors.white,
            contentPadding: const EdgeInsets.all(14),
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
              borderSide:
                  const BorderSide(color: AppColors.magenta, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    const labels = ['Skin', 'Lifestyle', 'Mood & Stress'];
    return Row(
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.only(bottom: 18),
                color: i <= step ? AppColors.magenta : AppColors.mistPink,
              ),
            ),
          Column(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < step
                      ? AppColors.magenta
                      : i == step
                          ? AppColors.magenta
                          : Colors.transparent,
                  border: Border.all(
                    color: i <= step ? AppColors.magenta : AppColors.skipGrey,
                    width: 2,
                  ),
                ),
                child: i < step
                    ? const Icon(Icons.check, size: 18, color: AppColors.white)
                    : Text(
                        '${i + 1}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: i == step
                              ? AppColors.white
                              : AppColors.skipGrey,
                        ),
                      ),
              ),
              const SizedBox(height: 6),
              Text(
                labels[i],
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: i <= step ? AppColors.magenta : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: AppColors.textDark,
      ),
    );
  }
}

class _Question extends StatelessWidget {
  const _Question(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: AppColors.textMuted,
      ),
    );
  }
}

class _EmojiRow extends StatelessWidget {
  const _EmojiRow({
    required this.items,
    required this.selected,
    required this.onSelect,
  });

  final List<(String, String)> items;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Material(
              color: selected == i ? AppColors.softPink : AppColors.white,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: () => onSelect(i),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected == i
                          ? AppColors.magenta
                          : AppColors.mistPink,
                      width: selected == i ? 1.8 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(items[i].$1, style: const TextStyle(fontSize: 26)),
                      const SizedBox(height: 6),
                      Text(
                        items[i].$2,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: selected == i
                              ? AppColors.magenta
                              : AppColors.textDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SegmentRow extends StatelessWidget {
  const _SegmentRow({
    required this.labels,
    required this.selected,
    required this.onSelect,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Material(
              color: selected == i ? AppColors.magenta : AppColors.white,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () => onSelect(i),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected == i
                          ? AppColors.magenta
                          : AppColors.mistPink,
                    ),
                  ),
                  child: Text(
                    labels[i],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected == i
                          ? AppColors.white
                          : AppColors.textDark,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.mistPink),
      ),
      child: Row(
        children: [
          _CircleBtn(icon: Icons.remove, onTap: onMinus),
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
          ),
          _CircleBtn(icon: Icons.add, onTap: onPlus, filled: true),
        ],
      ),
    );
  }
}

class _CircleBtn extends StatelessWidget {
  const _CircleBtn({
    required this.icon,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled ? AppColors.magenta : AppColors.softPink,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(
            icon,
            size: 18,
            color: filled ? AppColors.white : AppColors.magenta,
          ),
        ),
      ),
    );
  }
}

class _YesNoRow extends StatelessWidget {
  const _YesNoRow({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget button(String label, bool selected, VoidCallback onTap) {
      return Expanded(
        child: Material(
          color: selected ? AppColors.softPink : AppColors.white,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? AppColors.magenta : AppColors.mistPink,
                  width: selected ? 1.6 : 1,
                ),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: selected ? AppColors.magenta : AppColors.textDark,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        button('No', !value, () => onChanged(false)),
        const SizedBox(width: 10),
        button('Yes', value, () => onChanged(true)),
      ],
    );
  }
}
