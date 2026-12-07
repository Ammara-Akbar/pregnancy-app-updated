import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

class _HelpNeed {
  const _HelpNeed({
    required this.id,
    required this.label,
    required this.icon,
    this.detail,
  });

  final String id;
  final String label;
  final IconData icon;
  final String? detail;
}

/// New-mother only: request practical help from community groups.
class NewMotherCommunityHelpRequestScreen extends StatefulWidget {
  const NewMotherCommunityHelpRequestScreen({
    super.key,
    this.journeyId = 'new_mother',
    this.groupNames = const ['My Local Moms Group'],
  });

  final String journeyId;
  final List<String> groupNames;

  @override
  State<NewMotherCommunityHelpRequestScreen> createState() =>
      _NewMotherCommunityHelpRequestScreenState();
}

class _NewMotherCommunityHelpRequestScreenState
    extends State<NewMotherCommunityHelpRequestScreen> {
  static const _needs = [
    _HelpNeed(
      id: 'meals',
      label: 'Home-cooked meals',
      icon: Icons.dinner_dining_rounded,
    ),
    _HelpNeed(
      id: 'groceries',
      label: 'Groceries & essentials',
      icon: Icons.shopping_cart_outlined,
    ),
    _HelpNeed(
      id: 'baby',
      label: 'Baby supplies',
      icon: Icons.child_care_outlined,
      detail: '(diapers, wipes, formula, etc.)',
    ),
    _HelpNeed(
      id: 'errands',
      label: 'Errands / pickup',
      icon: Icons.directions_car_outlined,
    ),
    _HelpNeed(
      id: 'emotional',
      label: 'Emotional support',
      icon: Icons.favorite_border_rounded,
      detail: '(chat, a visit, etc.)',
    ),
  ];

  static const _maxChars = 200;

  String _selectedNeed = 'meals';
  final _details = TextEditingController(
    text: 'I just delivered and need dinner for the next 3 days.',
  );
  DateTimeRange? _dates;
  late String _shareWith;
  bool _posting = false;

  @override
  void initState() {
    super.initState();
    final groups = widget.groupNames.where((e) => e.trim().isNotEmpty).toList();
    _shareWith = groups.isEmpty ? 'My Local Moms Group' : groups.first;
    final now = DateTime.now();
    _dates = DateTimeRange(
      start: DateTime(now.year, now.month, now.day + 1),
      end: DateTime(now.year, now.month, now.day + 3),
    );
  }

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  String get _dateLabel {
    final range = _dates;
    if (range == null) return 'Pick preferred dates';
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
    String fmt(DateTime d) => '${d.day} ${months[d.month - 1]} ${d.year}';
    if (range.start.year == range.end.year &&
        range.start.month == range.end.month &&
        range.start.day == range.end.day) {
      return fmt(range.start);
    }
    if (range.start.year == range.end.year &&
        range.start.month == range.end.month) {
      return '${range.start.day} – ${range.end.day} ${months[range.start.month - 1]} ${range.start.year}';
    }
    return '${fmt(range.start)} – ${fmt(range.end)}';
  }

  List<String> get _shareOptions {
    final groups = widget.groupNames.where((e) => e.trim().isNotEmpty).toList();
    if (groups.isEmpty) return const ['My Local Moms Group'];
    return groups;
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final initial = _dates ??
        DateTimeRange(
          start: DateTime(now.year, now.month, now.day + 1),
          end: DateTime(now.year, now.month, now.day + 3),
        );
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
      initialDateRange: initial,
      helpText: 'Preferred date(s)',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.magenta,
                  onPrimary: AppColors.white,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() => _dates = picked);
  }

  Future<void> _post() async {
    if (_posting) return;
    final details = _details.text.trim();
    if (details.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add a short note so helpers know what you need'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final range = _dates;
    if (range == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pick preferred dates'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() => _posting = true);
    try {
      final need = _needs.firstWhere(
        (n) => n.id == _selectedNeed,
        orElse: () => _needs.first,
      );
      await UserRepository.instance.createHelpRequest(
        journeyId: widget.journeyId,
        needId: need.id,
        needLabel: need.label,
        details: details,
        shareWith: _shareWith,
        startMs: range.start.millisecondsSinceEpoch,
        endMs: range.end.millisecondsSinceEpoch,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Help request posted to your group'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(UserRepository.instance.messageFor(e)),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = _details.text.characters.length.clamp(0, _maxChars);

    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: SizedBox(
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Text(
                      'Request Community Help',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 20,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 2, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Let trusted members nearby support you.',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  const Text(
                    'What do you need help with?',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final need in _needs) ...[
                    _NeedTile(
                      need: need,
                      selected: _selectedNeed == need.id,
                      onTap: () => setState(() => _selectedNeed = need.id),
                    ),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 10),
                  const Text(
                    'Tell us more (optional)',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _details,
                    maxLength: _maxChars,
                    maxLines: 4,
                    minLines: 3,
                    onChanged: (_) => setState(() {}),
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(_maxChars),
                    ],
                    decoration: InputDecoration(
                      counterText: '$count/$_maxChars',
                      counterStyle: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                      filled: true,
                      fillColor: AppColors.white,
                      contentPadding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.ringPink),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.ringPink),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: AppColors.magenta,
                          width: 1.4,
                        ),
                      ),
                    ),
                    style: const TextStyle(
                      fontSize: 14.5,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Preferred date(s)',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: _pickDates,
                    borderRadius: BorderRadius.circular(16),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        prefixIcon: const Icon(
                          Icons.calendar_month_rounded,
                          color: AppColors.magenta,
                        ),
                        filled: true,
                        fillColor: AppColors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide:
                              const BorderSide(color: AppColors.ringPink),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide:
                              const BorderSide(color: AppColors.ringPink),
                        ),
                      ),
                      child: Text(
                        _dateLabel,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Share with',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _shareOptions.contains(_shareWith)
                        ? _shareWith
                        : _shareOptions.first,
                    items: [
                      for (final g in _shareOptions)
                        DropdownMenuItem(value: g, child: Text(g)),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() => _shareWith = v);
                    },
                    icon: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppColors.textMuted,
                    ),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppColors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.ringPink),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.ringPink),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: AppColors.magenta,
                          width: 1.4,
                        ),
                      ),
                    ),
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                16 + MediaQuery.paddingOf(context).bottom,
              ),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _posting ? null : _post,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: AppColors.white,
                    disabledBackgroundColor:
                        AppColors.magenta.withValues(alpha: 0.55),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _posting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: AppColors.white,
                          ),
                        )
                      : const Text(
                          'Post Request',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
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

class _NeedTile extends StatelessWidget {
  const _NeedTile({
    required this.need,
    required this.selected,
    required this.onTap,
  });

  final _HelpNeed need;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.softPink : AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.magenta : AppColors.ringPink,
              width: selected ? 1.6 : 1.1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                need.icon,
                color: selected ? AppColors.magenta : AppColors.textMuted,
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      need.label,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? AppColors.magenta
                            : AppColors.textDark,
                      ),
                    ),
                    if (need.detail != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        need.detail!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? AppColors.magenta : AppColors.ringPink,
                    width: 2,
                  ),
                  color: selected ? AppColors.magenta : Colors.transparent,
                ),
                child: selected
                    ? const Icon(Icons.circle, size: 10, color: AppColors.white)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
