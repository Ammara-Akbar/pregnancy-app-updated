import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

enum BrideProfileToolType { reminders, notes, bookmarks, calendar }

extension BrideProfileToolTypeX on BrideProfileToolType {
  String get firestoreKey => switch (this) {
        BrideProfileToolType.reminders => 'reminders',
        BrideProfileToolType.notes => 'notes',
        BrideProfileToolType.bookmarks => 'bookmarks',
        BrideProfileToolType.calendar => 'calendar',
      };
}

class BrideProfileToolsScreen extends StatefulWidget {
  const BrideProfileToolsScreen({
    super.key,
    required this.type,
    this.journeyId = 'bride',
    this.onCountChanged,
  });

  final BrideProfileToolType type;
  final String journeyId;
  final ValueChanged<int>? onCountChanged;

  @override
  State<BrideProfileToolsScreen> createState() =>
      _BrideProfileToolsScreenState();
}

class _BrideProfileToolsScreenState extends State<BrideProfileToolsScreen> {
  bool _loading = true;
  List<_ToolItem> _items = [];
  List<_ReminderItem> _reminders = [];

  bool get _isReminders => widget.type == BrideProfileToolType.reminders;

  String get _title => switch (widget.type) {
        BrideProfileToolType.reminders => 'My Reminders',
        BrideProfileToolType.notes => 'My Notes',
        BrideProfileToolType.bookmarks => 'My Bookmarks',
        BrideProfileToolType.calendar => 'My Calendar',
      };

  String get _emptyLabel => switch (widget.type) {
        BrideProfileToolType.reminders =>
          'No reminders yet. Set them from Vitamins, Meals, Workout, Daily Plan, Checkups, or Water Tracker.',
        BrideProfileToolType.notes =>
          'Save personal notes for doctors, outfits, and plans.',
        BrideProfileToolType.bookmarks =>
          'Bookmark articles and tips you want to revisit.',
        BrideProfileToolType.calendar =>
          'Track appointments and wedding-prep dates.',
      };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      if (_isReminders) {
        final maps = await UserRepository.instance.getAllUserReminders(
          journeyId: widget.journeyId,
        );
        if (!mounted) return;
        setState(() {
          _reminders = maps.map(_ReminderItem.fromMap).toList();
          _loading = false;
        });
        _notifyCount();
        return;
      }

      final maps = await UserRepository.instance.getProfileToolItems(
        journeyId: widget.journeyId,
        toolType: widget.type.firestoreKey,
      );
      if (!mounted) return;
      setState(() {
        _items = maps.map(_ToolItem.fromMap).toList();
        _loading = false;
      });
      _notifyCount();
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _persist() async {
    try {
      await UserRepository.instance.saveProfileToolItems(
        journeyId: widget.journeyId,
        toolType: widget.type.firestoreKey,
        items: _items.map((e) => e.toMap()).toList(),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    }
  }

  void _notifyCount() {
    final count = _isReminders
        ? _reminders.where((e) => e.enabled).length
        : _items.length;
    widget.onCountChanged?.call(count);
  }

  Future<void> _addItem() async {
    if (_isReminders) {
      final saved = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const _AddToolItemSheet(title: 'Add custom reminder'),
      );
      if (saved == null || saved.trim().isEmpty || !mounted) return;

      final custom = await UserRepository.instance.getProfileToolItems(
        journeyId: widget.journeyId,
        toolType: 'reminders',
      );
      final now = TimeOfDay.now();
      custom.insert(0, {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'title': saved.trim(),
        'subtitle': 'Custom',
        'enabled': true,
        'hour': now.hour,
        'minute': now.minute,
      });
      await UserRepository.instance.saveProfileToolItems(
        journeyId: widget.journeyId,
        toolType: 'reminders',
        items: custom,
      );
      await _load();
      return;
    }

    final saved = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddToolItemSheet(title: 'Add to $_title'),
    );
    if (saved == null || saved.trim().isEmpty || !mounted) return;

                    setState(() {
                      _items = [
        _ToolItem(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          title: saved.trim(),
          subtitle: 'Just added',
          enabled: true,
        ),
                        ..._items,
                      ];
                    });
                    _notifyCount();
    await _persist();
  }

  Future<void> _toggleReminder(_ReminderItem item, bool enabled) async {
    final index = _reminders.indexWhere(
      (e) => e.id == item.id && e.source == item.source,
    );
    if (index < 0) return;
    setState(() {
      _reminders[index] = item.copyWith(enabled: enabled);
    });
    _notifyCount();
    try {
      await UserRepository.instance.setUserReminderEnabled(
        journeyId: widget.journeyId,
        source: item.source,
        reminderId: item.id,
        enabled: enabled,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _reminders[index] = item.copyWith(enabled: !enabled);
      });
      _notifyCount();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _removeReminder(_ReminderItem item) async {
    if (item.source == 'water') {
      await _toggleReminder(item, false);
      return;
    }
    setState(() {
      _reminders.removeWhere((e) => e.id == item.id && e.source == item.source);
    });
    _notifyCount();
    try {
      await UserRepository.instance.deleteUserReminder(
        journeyId: widget.journeyId,
        source: item.source,
        reminderId: item.id,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
      await _load();
    }
  }

  Future<void> _removeAt(int index) async {
    setState(() => _items.removeAt(index));
    _notifyCount();
    await _persist();
  }

  IconData _iconForSource(String source) {
    return switch (source) {
      'vitamins' => Icons.medication_outlined,
      'nutrition' => Icons.restaurant_outlined,
      'workout' => Icons.fitness_center_outlined,
      'plan' => Icons.checklist_rounded,
      'checkups' => Icons.medical_services_outlined,
      'water' => Icons.water_drop_outlined,
      _ => Icons.notifications_outlined,
    };
  }

  Color _colorForSource(String source) {
    return switch (source) {
      'vitamins' => AppColors.iconMedicine,
      'nutrition' => const Color(0xFFE8A84A),
      'workout' => AppColors.iconHealth,
      'plan' => AppColors.iconBlue,
      'checkups' => AppColors.magenta,
      'water' => const Color(0xFF5BA8D8),
      _ => AppColors.magenta,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isEmpty = _isReminders ? _reminders.isEmpty : _items.isEmpty;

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
        title: Text(
          _title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2C3A55),
          ),
        ),
        centerTitle: true,
        actions: [
          if (!_isReminders)
          IconButton(
            onPressed: _addItem,
            icon: const Icon(Icons.add_rounded, color: AppColors.magenta),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.magenta),
            )
          : RefreshIndicator(
              color: AppColors.magenta,
              onRefresh: _load,
              child: isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(28),
                      children: [
                        const SizedBox(height: 80),
                        const Icon(
                          Icons.inbox_outlined,
                          size: 40,
                          color: AppColors.skipGrey,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _emptyLabel,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (!_isReminders) ...[
                          const SizedBox(height: 16),
                          Center(
                            child: FilledButton(
                              onPressed: _addItem,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.magenta,
                                foregroundColor: AppColors.white,
                              ),
                              child: const Text('Add first item'),
                            ),
                          ),
                        ],
                      ],
                    )
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                      itemCount: _isReminders ? _reminders.length : _items.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 10),
        itemBuilder: (context, index) {
                        if (_isReminders) {
                          final item = _reminders[index];
                          final color = _colorForSource(item.source);
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.mistPink),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    _iconForSource(item.source),
                                    color: color,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF2C3A55),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        item.subtitle,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: item.enabled,
                                  activeThumbColor: AppColors.magenta,
                                  onChanged: (v) => _toggleReminder(item, v),
                                ),
                                if (item.source != 'water')
                                  IconButton(
                                    onPressed: () => _removeReminder(item),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: AppColors.skipGrey,
                                    ),
                                  ),
                              ],
                            ),
                          );
                        }

          final item = _items[index];
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2C3A55),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.subtitle,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                  IconButton(
                                onPressed: () => _removeAt(index),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.skipGrey,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
            ),
    );
  }
}

class _AddToolItemSheet extends StatefulWidget {
  const _AddToolItemSheet({required this.title});

  final String title;

  @override
  State<_AddToolItemSheet> createState() => _AddToolItemSheetState();
}

class _AddToolItemSheetState extends State<_AddToolItemSheet> {
  late final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2C3A55),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Title',
                filled: true,
                fillColor: const Color(0xFFFFF5F7),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () =>
                    Navigator.pop(context, _controller.text.trim()),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.magenta,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReminderItem {
  const _ReminderItem({
    required this.id,
    required this.source,
    required this.title,
    required this.subtitle,
    required this.enabled,
  });

  final String id;
  final String source;
  final String title;
  final String subtitle;
  final bool enabled;

  _ReminderItem copyWith({bool? enabled}) {
    return _ReminderItem(
      id: id,
      source: source,
      title: title,
      subtitle: subtitle,
      enabled: enabled ?? this.enabled,
    );
  }

  factory _ReminderItem.fromMap(Map<String, dynamic> map) {
    return _ReminderItem(
      id: map['id']?.toString() ?? '',
      source: map['source']?.toString() ?? 'custom',
      title: map['title']?.toString() ?? 'Reminder',
      subtitle: map['subtitle']?.toString() ?? '',
      enabled: map['enabled'] == true,
    );
  }
}

class _ToolItem {
  const _ToolItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.enabled,
  });

  final String id;
  final String title;
  final String subtitle;
  final bool enabled;

  _ToolItem copyWith({
    String? id,
    String? title,
    String? subtitle,
    bool? enabled,
  }) {
    return _ToolItem(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      enabled: enabled ?? this.enabled,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'enabled': enabled,
      };

  factory _ToolItem.fromMap(Map<String, dynamic> map) {
    return _ToolItem(
      id: map['id']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      title: map['title']?.toString() ?? '',
      subtitle: map['subtitle']?.toString() ?? '',
      enabled: map['enabled'] == true,
    );
  }
}
