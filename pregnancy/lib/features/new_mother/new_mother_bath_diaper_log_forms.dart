import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

const _kCalendar = 'assets/images/log_icon_calendar.png';
const _kRegularBath = 'assets/images/log_icon_regular_bath.png';
const _kSpongeBath = 'assets/images/log_icon_sponge_bath.png';
const _kWet = 'assets/images/log_icon_wet.png';
const _kDirty = 'assets/images/log_icon_dirty.png';
const _kMixed = 'assets/images/log_icon_mixed.png';
const _kCheckbox = 'assets/images/log_icon_checkbox.png';
const _kBorder = Color(0xFFF0D5DE);
const _kBg = Color(0xFFFFF5F7);
const _kSelected = Color(0xFFF8E4EC);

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

DateTime _seedWhen(DateTime? day) {
  final now = DateTime.now();
  if (day == null) return now;
  return DateTime(day.year, day.month, day.day, now.hour, now.minute);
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

class LogBathScreen extends StatefulWidget {
  const LogBathScreen({super.key, this.initialDay});

  final DateTime? initialDay;

  @override
  State<LogBathScreen> createState() => _LogBathScreenState();
}

class _LogBathScreenState extends State<LogBathScreen> {
  late DateTime _at;
  String _bathType = 'regular';
  final Set<String> _products = {'moisturizer'};
  final _notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _at = _seedWhen(widget.initialDay);
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  void _save() {
    Navigator.of(context).pop(<String, dynamic>{
      'id': 'bath_${_at.millisecondsSinceEpoch}',
      'title': _bathType == 'sponge' ? 'Sponge bath' : 'Regular bath',
      'note': _notesCtrl.text.trim(),
      'done': true,
      'dateMs': _at.millisecondsSinceEpoch,
      'hour': _at.hour,
      'minute': _at.minute,
      'bathType': _bathType,
      'skinCare': _products.toList(),
      'dateKey': UserRepository.dailyTaskDateKey(_at),
      'kind': 'baby_bath',
    });
  }

  @override
  Widget build(BuildContext context) {
    return _LogScaffold(
      title: 'Log Bath',
      saveLabel: 'Save Bath',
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
        const _FieldLabel('Bath Type'),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _BathTypeCard(
                icon: _kRegularBath,
                title: 'Regular Bath',
                subtitle: 'Full tub bath with warm water',
                selected: _bathType == 'regular',
                onTap: () => setState(() => _bathType = 'regular'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _BathTypeCard(
                icon: _kSpongeBath,
                title: 'Sponge Bath',
                subtitle: 'Gentle wipe-down with a soft cloth',
                selected: _bathType == 'sponge',
                onTap: () => setState(() => _bathType = 'sponge'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const _FieldLabel('Care Products Used (optional)'),
        const SizedBox(height: 8),
        _CheckRow(
          label: 'Moisturizer',
          checked: _products.contains('moisturizer'),
          onTap: () => setState(() {
            if (_products.contains('moisturizer')) {
              _products.remove('moisturizer');
            } else {
              _products.add('moisturizer');
            }
          }),
        ),
        const SizedBox(height: 10),
        _CheckRow(
          label: 'Other',
          checked: _products.contains('other'),
          onTap: () => setState(() {
            if (_products.contains('other')) {
              _products.remove('other');
            } else {
              _products.add('other');
            }
          }),
        ),
        const SizedBox(height: 18),
        const _FieldLabel('Notes (optional)'),
        const SizedBox(height: 8),
        _NoteField(
          controller: _notesCtrl,
          hint: 'e.g., skin looks good, enjoyed the bath',
        ),
      ],
    );
  }
}

class LogDiaperScreen extends StatefulWidget {
  const LogDiaperScreen({
    super.key,
    this.initialType = 'wet',
    this.initialDay,
  });

  final String initialType;
  final DateTime? initialDay;

  @override
  State<LogDiaperScreen> createState() => _LogDiaperScreenState();
}

class _LogDiaperScreenState extends State<LogDiaperScreen> {
  late DateTime _at;
  late String _type;
  final _notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _at = _seedWhen(widget.initialDay);
    _type = widget.initialType;
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  void _save() {
    Navigator.of(context).pop(<String, dynamic>{
      'createdAtMs': _at.millisecondsSinceEpoch,
      'dateKey': UserRepository.dailyTaskDateKey(_at),
      'type': _type,
      'rash': false,
      'note': _notesCtrl.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return _LogScaffold(
      title: 'Log Diaper',
      saveLabel: 'Save Diaper',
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
        const _FieldLabel('Diaper Status'),
        const SizedBox(height: 8),
        _StatusRow(
          icon: _kWet,
          label: 'Wet',
          selected: _type == 'wet',
          onTap: () => setState(() => _type = 'wet'),
        ),
        const SizedBox(height: 10),
        _StatusRow(
          icon: _kDirty,
          label: 'Dirty',
          selected: _type == 'dirty',
          onTap: () => setState(() => _type = 'dirty'),
        ),
        const SizedBox(height: 10),
        _StatusRow(
          icon: _kMixed,
          label: 'Mixed',
          selected: _type == 'mixed',
          wideIcon: true,
          onTap: () => setState(() => _type = 'mixed'),
        ),
        const SizedBox(height: 18),
        const _FieldLabel('Notes (optional)'),
        const SizedBox(height: 8),
        _NoteField(
          controller: _notesCtrl,
          hint: 'e.g., amount, stool color or consistency',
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
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _kSelected,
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

class _BathTypeCard extends StatelessWidget {
  const _BathTypeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: const BoxConstraints(minHeight: 148),
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          decoration: BoxDecoration(
            color: selected ? _kSelected : Colors.white,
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
              Column(
                children: [
                  const SizedBox(height: 8),
                  Image.asset(icon, width: 42, height: 42),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF2C2430),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11.5,
                      height: 1.25,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF8A7A84),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.wideIcon = false,
  });

  final String icon;
  final String label;
  final bool selected;
  final bool wideIcon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: selected ? _kSelected : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.magenta : _kBorder,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Image.asset(
                icon,
                width: wideIcon ? 42 : 26,
                height: 26,
                fit: BoxFit.contain,
              ),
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

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.label,
    required this.checked,
    required this.onTap,
  });

  final String label;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              if (checked)
                Image.asset(_kCheckbox, width: 22, height: 22)
              else
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: const Color(0xFFD7C4CC),
                      width: 1.5,
                    ),
                  ),
                ),
              const SizedBox(width: 12),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2C2430),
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
  const _NoteField({required this.controller, required this.hint});

  final TextEditingController controller;
  final String hint;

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
        maxLines: 3,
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
