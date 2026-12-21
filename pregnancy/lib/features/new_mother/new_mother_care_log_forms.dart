import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

const _kCalendar = 'assets/images/log_icon_calendar.png';
const _kMoisturizer = 'assets/images/log_icon_moisturizer.png';
const _kObserve = 'assets/images/log_icon_observe.png';
const _kOther = 'assets/images/log_icon_other.png';
const _kBaby = 'assets/images/oral_icon_baby.png';
const _kGum = 'assets/images/log_icon_gum.png';
const _kTooth = 'assets/images/log_icon_tooth_blue.png';
const _kBorder = Color(0xFFF0D5DE);
const _kBg = Color(0xFFFFF5F7);

String careAgeLabel(int daysPostpartum) {
  final days = daysPostpartum.clamp(0, 9999);
  if (days < 14) return days == 1 ? '1 day' : '$days days';
  if (days < 60) {
    final weeks = (days / 7).floor();
    return weeks == 1 ? '1 week' : '$weeks weeks';
  }
  final months = (days / 30).floor().clamp(2, 36);
  return months == 1 ? '1 month' : '$months months';
}

String _whenLabel(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  final period = d.hour >= 12 ? 'PM' : 'AM';
  final clock = '$h:$m $period';
  if (day == today) return 'Today, $clock';
  if (day == today.subtract(const Duration(days: 1))) {
    return 'Yesterday, $clock';
  }
  return '${d.day}/${d.month}/${d.year}, $clock';
}

Future<DateTime?> _pickWhen(BuildContext context, DateTime current) async {
  final date = await showDatePicker(
    context: context,
    initialDate: current,
    firstDate: DateTime.now().subtract(const Duration(days: 90)),
    lastDate: DateTime.now(),
    builder: (context, child) {
      return Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.magenta,
            onPrimary: Colors.white,
            surface: Colors.white,
            onSurface: AppColors.textDark,
          ),
        ),
        child: child!,
      );
    },
  );
  if (date == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(current),
    builder: (context, child) {
      return Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.magenta,
            onPrimary: Colors.white,
            surface: Colors.white,
            onSurface: AppColors.textDark,
          ),
        ),
        child: child!,
      );
    },
  );
  if (time == null) return null;
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}

class LogSkinCareScreen extends StatefulWidget {
  const LogSkinCareScreen({super.key});

  @override
  State<LogSkinCareScreen> createState() => _LogSkinCareScreenState();
}

class _LogSkinCareScreenState extends State<LogSkinCareScreen> {
  DateTime _at = DateTime.now();
  String _type = 'moisturizer';
  final _notesCtrl = TextEditingController();
  final _productCtrl = TextEditingController();

  @override
  void dispose() {
    _notesCtrl.dispose();
    _productCtrl.dispose();
    super.dispose();
  }

  String get _title => switch (_type) {
        'observation' => 'Skin observation',
        'other' => 'Other skin care',
        _ => 'Moisturizer applied',
      };

  void _save() {
    final notes = _notesCtrl.text.trim();
    final product = _productCtrl.text.trim();
    if (_type == 'observation' && notes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add a note about the skin condition'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    Navigator.of(context).pop(<String, dynamic>{
      'id': 'skin_${_at.millisecondsSinceEpoch}',
      'title': _title,
      'note': notes,
      'observation': notes.isEmpty
          ? (_type == 'moisturizer' ? 'Looks good' : '')
          : notes,
      'products': [
        if (_type == 'moisturizer') 'moisturizer',
        if (_type == 'other') 'other',
        if (product.isNotEmpty) product,
      ],
      'productName': product,
      'done': true,
      'dateMs': _at.millisecondsSinceEpoch,
      'hour': _at.hour,
      'minute': _at.minute,
      'dateKey': UserRepository.dailyTaskDateKey(_at),
      'kind': 'baby_skin_care',
    });
  }

  @override
  Widget build(BuildContext context) {
    return _LogScaffold(
      title: 'Log Skin Care',
      saveLabel: 'Save Skin Care',
      onSave: _save,
      children: [
        const _FieldLabel('Date & Time'),
        const SizedBox(height: 8),
        _DateTimeField(
          label: _whenLabel(_at),
          onTap: () async {
            final next = await _pickWhen(context, _at);
            if (next != null) setState(() => _at = next);
          },
        ),
        const SizedBox(height: 18),
        const _FieldLabel('Type'),
        const SizedBox(height: 8),
        _TypeRow(
          icon: _kMoisturizer,
          label: 'Moisturizer',
          selected: _type == 'moisturizer',
          onTap: () => setState(() => _type = 'moisturizer'),
        ),
        const SizedBox(height: 10),
        _TypeRow(
          icon: _kObserve,
          label: 'Skin Observation',
          selected: _type == 'observation',
          onTap: () => setState(() => _type = 'observation'),
        ),
        const SizedBox(height: 10),
        _TypeRow(
          icon: _kOther,
          label: 'Other',
          selected: _type == 'other',
          onTap: () => setState(() => _type = 'other'),
        ),
        const SizedBox(height: 18),
        const _FieldLabel('Notes / Observed Skin Condition'),
        const SizedBox(height: 8),
        _NoteField(
          controller: _notesCtrl,
          hint: 'e.g., skin is soft, slight dryness on cheeks',
          maxLines: 3,
        ),
        const SizedBox(height: 18),
        const _FieldLabel('Product Used (optional)'),
        const SizedBox(height: 8),
        _NoteField(
          controller: _productCtrl,
          hint: 'e.g., brand or product name',
          maxLines: 1,
        ),
      ],
    );
  }
}

class LogOralCareScreen extends StatefulWidget {
  const LogOralCareScreen({
    super.key,
    this.daysPostpartum = 14,
  });

  final int daysPostpartum;

  @override
  State<LogOralCareScreen> createState() => _LogOralCareScreenState();
}

class _LogOralCareScreenState extends State<LogOralCareScreen> {
  DateTime _at = DateTime.now();
  String _type = 'gum';
  final _notesCtrl = TextEditingController();

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final notes = _notesCtrl.text.trim();
    Navigator.of(context).pop(<String, dynamic>{
      'id': 'oral_${_at.millisecondsSinceEpoch}',
      'title': _type == 'brush' ? 'Teeth brushed' : 'Gum cleaned',
      'note': notes,
      'observation': _type,
      'products': <String>[],
      'done': true,
      'dateMs': _at.millisecondsSinceEpoch,
      'hour': _at.hour,
      'minute': _at.minute,
      'dateKey': UserRepository.dailyTaskDateKey(_at),
      'kind': 'baby_oral_care',
    });
  }

  @override
  Widget build(BuildContext context) {
    return _LogScaffold(
      title: 'Log Oral Care',
      saveLabel: 'Save Oral Care',
      onSave: _save,
      children: [
        const _FieldLabel('Date & Time'),
        const SizedBox(height: 8),
        _DateTimeField(
          label: _whenLabel(_at),
          onTap: () async {
            final next = await _pickWhen(context, _at);
            if (next != null) setState(() => _at = next);
          },
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFEDE7F8),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Image.asset(_kBaby, width: 22, height: 22),
              const SizedBox(width: 8),
              Text(
                'Age: ${careAgeLabel(widget.daysPostpartum)}',
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF5B4B8A),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const _FieldLabel('Oral Care Type'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _OralTypeCard(
                icon: _kGum,
                label: 'Gum Cleaning',
                selected: _type == 'gum',
                onTap: () => setState(() => _type = 'gum'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _OralTypeCard(
                icon: _kTooth,
                label: 'Tooth Brushing',
                selected: _type == 'brush',
                onTap: () => setState(() => _type = 'brush'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const _FieldLabel('Notes (optional)'),
        const SizedBox(height: 8),
        _NoteField(
          controller: _notesCtrl,
          hint: 'e.g., gums look healthy',
          maxLines: 3,
        ),
      ],
    );
  }
}

class _LogScaffold extends StatelessWidget {
  const _LogScaffold({
    required this.title,
    required this.saveLabel,
    required this.onSave,
    required this.children,
  });

  final String title;
  final String saveLabel;
  final VoidCallback onSave;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
              child: SizedBox(
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2C2430),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: Color(0xFF2C2430),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                children: children,
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton(
                    onPressed: onSave,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFC24D7F),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                    child: Text(
                      saveLabel,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: Color(0xFF2C2430),
      ),
    );
  }
}

class _DateTimeField extends StatelessWidget {
  const _DateTimeField({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFF8E4EC),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Image.asset(_kCalendar, width: 20, height: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2C2430),
                  ),
                ),
              ),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: Color(0xFF8A7A84),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeRow extends StatelessWidget {
  const _TypeRow({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFF8E4EC) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.magenta : _kBorder,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Image.asset(icon, width: 26, height: 26),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2C2430),
                  ),
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? AppColors.magenta : const Color(0xFFB0A4AC),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OralTypeCard extends StatelessWidget {
  const _OralTypeCard({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 118,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFF8E4EC) : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? AppColors.magenta : _kBorder,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Stack(
            children: [
              Align(
                alignment: Alignment.topRight,
                child: Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  size: 20,
                  color: selected ? AppColors.magenta : const Color(0xFFB0A4AC),
                ),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(icon, width: 36, height: 36),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2C2430),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoteField extends StatelessWidget {
  const _NoteField({
    required this.controller,
    required this.hint,
    required this.maxLines,
  });

  final TextEditingController controller;
  final String hint;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kBorder),
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: hint,
          hintStyle: const TextStyle(
            color: AppColors.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        style: const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
          color: Color(0xFF2C2430),
        ),
      ),
    );
  }
}
