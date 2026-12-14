import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

class _HelpNeed {
  const _HelpNeed({
    required this.id,
    required this.label,
    required this.icon,
  });

  final String id;
  final String label;
  final IconData icon;
}

/// New-mother only: request practical help from community groups.
class NewMotherCommunityHelpRequestScreen extends StatefulWidget {
  const NewMotherCommunityHelpRequestScreen({
    super.key,
    this.journeyId = 'new_mother',
    this.groupNames = const ['My Local Moms Group'],
    this.groupIdsByName = const {},
  });

  final String journeyId;
  final List<String> groupNames;
  final Map<String, String> groupIdsByName;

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
    ),
  ];

  static const _maxChars = 200;
  static const _suggestions = {
    'meals': 'I need simple dinners for the next few evenings.',
    'groceries': 'I need milk, fruit, and a few everyday essentials.',
    'baby': 'I need diapers, wipes, or formula this week.',
    'errands': 'I need a pickup from the pharmacy or a short errand.',
    'emotional': 'I would like a short visit or someone to talk with.',
  };

  String _selectedNeed = 'meals';
  final _details = TextEditingController();
  DateTimeRange? _dates;
  String _when = '3 days';
  late String _shareWith;
  bool _posting = false;

  String get _suggestion => _suggestions[_selectedNeed] ?? '';

  @override
  void initState() {
    super.initState();
    final groups = _shareOptions;
    _shareWith = groups.first;
    final start = DateTime.now();
    final today = DateTime(start.year, start.month, start.day);
    _dates = DateTimeRange(
      start: today,
      end: today.add(const Duration(days: 2)),
    );
  }

  void _selectNeed(String id) {
    setState(() {
      final previous = _suggestions[_selectedNeed];
      _selectedNeed = id;
      if (_details.text.trim().isEmpty || _details.text.trim() == previous) {
        _details.clear();
      }
    });
  }

  void _applyWhen(String label) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    setState(() {
      _when = label;
      _dates = switch (label) {
        'Today' => DateTimeRange(start: today, end: today),
        'This week' => DateTimeRange(
            start: today,
            end: today.add(const Duration(days: 6)),
          ),
        _ => DateTimeRange(
            start: today,
            end: today.add(const Duration(days: 2)),
          ),
      };
    });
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
    final named = <String>[];
    for (final entry in widget.groupIdsByName.entries) {
      final name = entry.key.trim();
      if (name.isEmpty || entry.value.trim().isEmpty) continue;
      if (named.contains(name)) continue;
      named.add(name);
    }
    if (named.isNotEmpty) return named;
    final groups = widget.groupNames.where((e) => e.trim().isNotEmpty).toList();
    if (groups.isEmpty) return const ['My Local Moms Group'];
    return groups;
  }

  String get _selectedGroupId =>
      widget.groupIdsByName[_shareWith]?.trim() ?? '';

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final initial =
        _dates ??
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
    setState(() {
      _dates = picked;
      _when = '';
    });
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
    if (_selectedGroupId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Choose a community to send this request to'),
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
        groupId: _selectedGroupId,
        startMs: range.start.millisecondsSinceEpoch,
        endMs: range.end.millisecondsSinceEpoch,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Help request posted'),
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
                    'What do you need?',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final width = (constraints.maxWidth - 10) / 2;
                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final need in _needs)
                            SizedBox(
                              width: width,
                              child: _NeedTile(
                                need: need,
                                selected: _selectedNeed == need.id,
                                onTap: () => _selectNeed(need.id),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'When do you need it?',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final label in ['Today', '3 days', 'This week'])
                        ChoiceChip(
                          label: Text(label),
                          selected: _when == label,
                          onSelected: (_) => _applyWhen(label),
                          selectedColor: AppColors.magenta,
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: _when == label
                                ? AppColors.white
                                : AppColors.textDark,
                          ),
                          side: BorderSide(
                            color: _when == label
                                ? AppColors.magenta
                                : AppColors.ringPink,
                          ),
                          backgroundColor: AppColors.white,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'A short note',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => setState(() => _details.text = _suggestion),
                      child: const Text('Use a suggestion'),
                    ),
                  ),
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
                      hintText: _suggestion,
                      hintStyle: const TextStyle(
                        color: AppColors.skipGrey,
                        fontWeight: FontWeight.w500,
                      ),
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
                          borderSide: const BorderSide(
                            color: AppColors.ringPink,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                            color: AppColors.ringPink,
                          ),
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
                    'Send to community',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _shareOptions.contains(_shareWith)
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
                    disabledBackgroundColor: AppColors.magenta.withValues(
                      alpha: 0.55,
                    ),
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
                          'Ask the community',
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
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.magenta : AppColors.ringPink,
              width: selected ? 1.6 : 1.1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                need.icon,
                color: selected ? AppColors.magenta : AppColors.textMuted,
                size: 24,
              ),
              const SizedBox(height: 8),
              Text(
                need.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.25,
                  fontWeight: FontWeight.w800,
                  color: selected ? AppColors.magenta : AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
