import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';

class MiscarriageProfileData {
  const MiscarriageProfileData({
    required this.name,
    required this.bio,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.bloodGroup,
    required this.lmpDate,
    required this.miscarriageDate,
    required this.cycleLength,
    required this.goal,
  });

  final String name;
  final String bio;
  final int age;
  final int heightCm;
  final double weightKg;
  final String bloodGroup;
  final DateTime lmpDate;
  final DateTime miscarriageDate;
  final int cycleLength;
  final String goal;
}

/// Edit miscarriage profile fields — saved via the profile screen.
class MiscarriageProfileEditScreen extends StatefulWidget {
  const MiscarriageProfileEditScreen({super.key, required this.data});

  final MiscarriageProfileData data;

  @override
  State<MiscarriageProfileEditScreen> createState() =>
      _MiscarriageProfileEditScreenState();
}

class _MiscarriageProfileEditScreenState
    extends State<MiscarriageProfileEditScreen> {
  static const _bioMaxWords = 12;
  static const _goalMaxWords = 6;

  static const _bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
    'Unknown',
  ];

  late final _nameController = TextEditingController(text: widget.data.name);
  late final _bioController = TextEditingController(
    text: _WordLimitFormatter.clampWords(widget.data.bio, _bioMaxWords),
  );
  late final _goalController = TextEditingController(
    text: _WordLimitFormatter.clampWords(widget.data.goal, _goalMaxWords),
  );
  late final _weightController = TextEditingController(
    text: widget.data.weightKg > 0
        ? widget.data.weightKg.toStringAsFixed(0)
        : '',
  );
  late int _age = widget.data.age > 0 ? widget.data.age : 26;
  late int _heightCm = widget.data.heightCm > 0 ? widget.data.heightCm : 160;
  late String _bloodGroup = _bloodGroups.contains(widget.data.bloodGroup)
      ? widget.data.bloodGroup
      : 'Unknown';
  late DateTime _lmpDate = widget.data.lmpDate;
  late DateTime _miscarriageDate = widget.data.miscarriageDate;
  late int _cycleLength =
      widget.data.cycleLength.clamp(21, 45);

  @override
  void initState() {
    super.initState();
    _bioController.addListener(() => setState(() {}));
    _goalController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    _goalController.dispose();
    _weightController.dispose();
    super.dispose();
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

  Future<void> _pickDate({
    required DateTime initial,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(DateTime.now()) ? DateTime.now() : initial,
      firstDate: DateTime.now().subtract(const Duration(days: 365 * 3)),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.magenta,
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) onPicked(picked);
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your name')),
      );
      return;
    }
    final weight = double.tryParse(_weightController.text.trim()) ??
        widget.data.weightKg;
    final goal = _goalController.text.trim().isEmpty
        ? widget.data.goal
        : _goalController.text.trim();

    Navigator.of(context).pop(
      MiscarriageProfileData(
        name: name,
        bio: _bioController.text.trim().isEmpty
            ? widget.data.bio
            : _bioController.text.trim(),
        age: _age,
        heightCm: _heightCm,
        weightKg: weight,
        bloodGroup: _bloodGroup,
        lmpDate: _lmpDate,
        miscarriageDate: _miscarriageDate,
        cycleLength: _cycleLength,
        goal: goal,
      ),
    );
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
          'Edit profile',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          _field(
            label: 'Name',
            child: TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(border: InputBorder.none),
            ),
          ),
          const SizedBox(height: 12),
          _field(
            label: 'Bio',
            counter:
                '${_WordLimitFormatter.wordCount(_bioController.text)} / $_bioMaxWords words',
            child: TextField(
              controller: _bioController,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [_WordLimitFormatter(_bioMaxWords)],
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: "You're stronger than you think.",
              ),
            ),
          ),
          const SizedBox(height: 12),
          _field(
            label: 'Age',
            child: Row(
              children: [
                IconButton(
                  onPressed: () {
                    if (_age > 14) setState(() => _age--);
                  },
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                  color: AppColors.magenta,
                ),
                Expanded(
                  child: Text(
                    '$_age years',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    if (_age < 60) setState(() => _age++);
                  },
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  color: AppColors.magenta,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _field(
            label: 'Height (cm)',
            child: Row(
              children: [
                IconButton(
                  onPressed: () {
                    if (_heightCm > 120) setState(() => _heightCm--);
                  },
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                  color: AppColors.magenta,
                ),
                Expanded(
                  child: Text(
                    '$_heightCm cm',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    if (_heightCm < 220) setState(() => _heightCm++);
                  },
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  color: AppColors.magenta,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _field(
            label: 'Weight (kg)',
            child: TextField(
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              controller: _weightController,
              decoration: const InputDecoration(
                border: InputBorder.none,
                suffixText: 'kg',
              ),
            ),
          ),
          const SizedBox(height: 12),
          _field(
            label: 'Blood group',
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _bloodGroup,
                isExpanded: true,
                items: [
                  for (final g in _bloodGroups)
                    DropdownMenuItem(value: g, child: Text(g)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _bloodGroup = v);
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          _field(
            label: 'Last menstrual period',
            child: InkWell(
              onTap: () => _pickDate(
                initial: _lmpDate,
                onPicked: (d) => setState(() => _lmpDate = d),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _formatDate(_lmpDate),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.calendar_today_rounded,
                      size: 18,
                      color: AppColors.magenta,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _field(
            label: 'Miscarriage date',
            child: InkWell(
              onTap: () => _pickDate(
                initial: _miscarriageDate,
                onPicked: (d) => setState(() => _miscarriageDate = d),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _formatDate(_miscarriageDate),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.calendar_today_rounded,
                      size: 18,
                      color: AppColors.magenta,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _field(
            label: 'Cycle length',
            child: Row(
              children: [
                IconButton(
                  onPressed: () {
                    if (_cycleLength > 21) {
                      setState(() => _cycleLength--);
                    }
                  },
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                  color: AppColors.magenta,
                ),
                Expanded(
                  child: Text(
                    '$_cycleLength days',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    if (_cycleLength < 45) {
                      setState(() => _cycleLength++);
                    }
                  },
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  color: AppColors.magenta,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _field(
            label: 'Goal',
            counter:
                '${_WordLimitFormatter.wordCount(_goalController.text)} / $_goalMaxWords words',
            child: TextField(
              controller: _goalController,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [_WordLimitFormatter(_goalMaxWords)],
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: 'e.g. Healthy Pregnancy',
              ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.magenta,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Save changes',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field({
    required String label,
    required Widget child,
    String? counter,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ),
            if (counter != null)
              Text(
                counter,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Material(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: child,
          ),
        ),
      ],
    );
  }
}

class _WordLimitFormatter extends TextInputFormatter {
  _WordLimitFormatter(this.maxWords);

  final int maxWords;

  static int wordCount(String text) {
    final t = text.trim();
    if (t.isEmpty) return 0;
    return t.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
  }

  static String clampWords(String text, int maxWords) {
    final parts = text
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (parts.length <= maxWords) return text.trim();
    return parts.take(maxWords).join(' ');
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (wordCount(newValue.text) <= maxWords) return newValue;
    if (newValue.text.length < oldValue.text.length) return newValue;
    return oldValue;
  }
}
