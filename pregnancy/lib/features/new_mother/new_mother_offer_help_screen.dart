import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

class _HelpOption {
  const _HelpOption({
    required this.id,
    required this.label,
  });

  final String id;
  final String label;
}

/// New-mother only: publish what you can offer the community.
class NewMotherOfferHelpScreen extends StatefulWidget {
  const NewMotherOfferHelpScreen({
    super.key,
    this.journeyId = 'new_mother',
    this.requestId,
    this.needId,
    this.requesterName,
    this.groupNames = const [],
    this.groupIdsByName = const {},
  });

  final String journeyId;
  final String? requestId;
  final String? needId;
  final String? requesterName;
  final List<String> groupNames;
  final Map<String, String> groupIdsByName;

  @override
  State<NewMotherOfferHelpScreen> createState() =>
      _NewMotherOfferHelpScreenState();
}

class _NewMotherOfferHelpScreenState extends State<NewMotherOfferHelpScreen> {
  static const _options = [
    _HelpOption(id: 'meals', label: 'Home-cooked meals'),
    _HelpOption(id: 'groceries', label: 'Groceries and essentials'),
    _HelpOption(id: 'baby', label: 'Baby supplies'),
    _HelpOption(id: 'errands', label: 'Errands and pickup'),
    _HelpOption(id: 'emotional', label: 'A visit or a chat'),
  ];

  late final Set<String> _selected;
  final _note = TextEditingController();
  bool _publishing = false;
  late String _shareWith;

  bool get _forRequest => (widget.requestId ?? '').trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    final need = widget.needId?.trim() ?? '';
    _selected = {need.isEmpty ? 'meals' : need};
    _shareWith = _shareOptions.first;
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

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _toggle(String id) {
    if (_forRequest) return;
    setState(() {
      if (_selected.contains(id)) {
        if (_selected.length == 1) return;
        _selected.remove(id);
      } else {
        _selected.add(id);
      }
    });
  }

  Future<void> _publish() async {
    if (_publishing || _selected.isEmpty) return;
    if (!_forRequest && _selectedGroupId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Choose a community to send this offer to'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() => _publishing = true);
    try {
      final labels = [
        for (final option in _options)
          if (_selected.contains(option.id)) option.label,
      ];
      await UserRepository.instance.createHelpOffer(
        journeyId: widget.journeyId,
        optionIds: _selected.toList(),
        optionLabels: labels,
        note: _note.text.trim(),
        requestId: widget.requestId,
        groupId: _forRequest ? '' : _selectedGroupId,
        shareWith: _forRequest ? '' : _shareWith,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _forRequest
                ? 'Your offer was sent. They can accept it from My Requests.'
                : 'Your offer is posted',
          ),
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
      if (mounted) setState(() => _publishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                    Text(
                      _forRequest ? 'Offer to help' : 'Offer help',
                      style: const TextStyle(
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
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  Text(
                    _forRequest
                        ? '${(widget.requesterName ?? '').trim().isEmpty ? 'A mother' : widget.requesterName!.trim()} asked for help. Send an offer for this need.'
                        : 'Choose what you can offer. Other mothers can see it and accept.',
                    style: const TextStyle(
                      fontSize: 14.5,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'How would you like to help?',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (final option in _options)
                    if (!_forRequest || _selected.contains(option.id)) ...[
                    _HelpCheckRow(
                      label: option.label,
                      checked: _selected.contains(option.id),
                      onTap: () => _toggle(option.id),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (!_forRequest) ...[
                    const SizedBox(height: 6),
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
                        for (final name in _shareOptions)
                          DropdownMenuItem(value: name, child: Text(name)),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _shareWith = value);
                      },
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
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  const SizedBox(height: 10),
                  const Text(
                    'Add a note (optional)',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _note,
                    maxLines: 4,
                    minLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Say when you can help, and anything they should know.',
                      filled: true,
                      fillColor: const Color(0xFFF3F3F5),
                      contentPadding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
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
                height: 54,
                child: FilledButton(
                  onPressed: _publishing ? null : _publish,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: AppColors.white,
                    disabledBackgroundColor:
                        AppColors.magenta.withValues(alpha: 0.55),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: _publishing
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: AppColors.white,
                          ),
                        )
                      : Text(
                          _forRequest ? 'Send offer' : 'Publish offer',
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

class _HelpCheckRow extends StatelessWidget {
  const _HelpCheckRow({
    required this.label,
    required this.checked,
    required this.onTap,
  });

  final String label;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: checked ? AppColors.magenta : AppColors.white,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(
                color: checked ? AppColors.magenta : Colors.grey.shade400,
                width: 1.6,
              ),
            ),
            child: checked
                ? const Icon(Icons.check_rounded, size: 18, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
