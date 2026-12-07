import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';

class PregnantProfileData {
  const PregnantProfileData({
    required this.name,
    required this.bio,
    required this.age,
    required this.heightCm,
    required this.prePregnancyWeightKg,
    required this.weightKg,
    required this.bloodGroup,
    required this.location,
  });

  final String name;
  final String bio;
  final int age;
  final int heightCm;
  final double prePregnancyWeightKg;
  final double weightKg;
  final String bloodGroup;
  final String location;
}

class PregnantProfileEditScreen extends StatefulWidget {
  const PregnantProfileEditScreen({super.key, required this.data});

  final PregnantProfileData data;

  @override
  State<PregnantProfileEditScreen> createState() =>
      _PregnantProfileEditScreenState();
}

class _PregnantProfileEditScreenState extends State<PregnantProfileEditScreen> {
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
  late final _bioController = TextEditingController(text: widget.data.bio);
  late final _locationController =
      TextEditingController(text: widget.data.location);
  late final _preWeightController = TextEditingController(
    text: widget.data.prePregnancyWeightKg > 0
        ? widget.data.prePregnancyWeightKg.toStringAsFixed(0)
        : '',
  );
  late final _weightController = TextEditingController(
    text: widget.data.weightKg > 0
        ? widget.data.weightKg.toStringAsFixed(0)
        : '',
  );
  late int _age = widget.data.age > 0 ? widget.data.age : 25;
  late int _heightCm = widget.data.heightCm > 0 ? widget.data.heightCm : 160;
  late String _bloodGroup = _bloodGroups.contains(widget.data.bloodGroup)
      ? widget.data.bloodGroup
      : 'Unknown';

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    _locationController.dispose();
    _preWeightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your name')),
      );
      return;
    }
    final preWeight = double.tryParse(_preWeightController.text.trim()) ??
        widget.data.prePregnancyWeightKg;
    final weight =
        double.tryParse(_weightController.text.trim()) ?? widget.data.weightKg;

    Navigator.of(context).pop(
      PregnantProfileData(
        name: name,
        bio: _bioController.text.trim().isEmpty
            ? widget.data.bio
            : _bioController.text.trim(),
        age: _age,
        heightCm: _heightCm,
        prePregnancyWeightKg: preWeight,
        weightKg: weight,
        bloodGroup: _bloodGroup,
        location: _locationController.text.trim(),
      ),
    );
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
          'Edit profile',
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
            child: TextField(
              controller: _bioController,
              maxLines: 2,
              decoration: const InputDecoration(border: InputBorder.none),
            ),
          ),
          const SizedBox(height: 12),
          _field(
            label: 'Age',
            child: Row(
              children: [
                IconButton(
                  onPressed: () =>
                      setState(() => _age = (_age - 1).clamp(16, 55)),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text(
                  '$_age years',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                IconButton(
                  onPressed: () =>
                      setState(() => _age = (_age + 1).clamp(16, 55)),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _field(
            label: 'Height ($_heightCm cm)',
            child: Slider(
              value: _heightCm.toDouble(),
              min: 140,
              max: 185,
              divisions: 45,
              activeColor: AppColors.magenta,
              label: '$_heightCm cm',
              onChanged: (v) => setState(() => _heightCm = v.round()),
            ),
          ),
          const SizedBox(height: 12),
          _field(
            label: 'Pre-pregnancy weight (kg)',
            child: TextField(
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              controller: _preWeightController,
              decoration: const InputDecoration(
                border: InputBorder.none,
                suffixText: 'kg',
              ),
            ),
          ),
          const SizedBox(height: 12),
          _field(
            label: 'Current weight (kg)',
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
            label: 'Location',
            child: TextField(
              controller: _locationController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: 'City, Country',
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
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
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
