import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/reminder_notification_service.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../miscarriage/miscarriage_checkup_screen.dart';
import '../miscarriage/miscarriage_plan_screen.dart';
import '../miscarriage/miscarriage_recovery_workout_screen.dart';
import '../miscarriage/nutrition/screens/recovery_nutrition_screen.dart';
import 'pregnant_checkups_screen.dart';
import 'pregnant_medicine_reminder_screen.dart';
import 'pregnant_reminders_screen.dart';
import 'pregnant_water_tracker_screen.dart';

abstract final class _NotifUi {
  static const bgTop = Color(0xFFFFE8DC);
  static const bg = Color(0xFFFFF9F5);
  static const line = Color(0xFFFFD2C2);
  static const ink = Color(0xFF4A2A24);
  static const muted = Color(0xFF8A6A62);
  static const magenta = Color(0xFFC24D7F);
  static const coral = Color(0xFFE06A45);
  static const teal = Color(0xFF2F8F8A);
  static const amber = Color(0xFFD49A3A);
}

/// Journey notifications inbox — Firebase-backed, with phone alerts + delete.
class PregnantNotificationsScreen extends StatefulWidget {
  const PregnantNotificationsScreen({
    super.key,
    this.journeyId = 'pregnant',
    this.daysSinceLoss,
    this.daysPostpartum,
  });

  final String journeyId;
  final int? daysSinceLoss;
  final int? daysPostpartum;

  @override
  State<PregnantNotificationsScreen> createState() =>
      _PregnantNotificationsScreenState();
}

class _PregnantNotificationsScreenState
    extends State<PregnantNotificationsScreen> {
  StreamSubscription<List<Map<String, dynamic>>>? _sub;
  List<Map<String, dynamic>> _items = const [];
  bool _loading = false;
  bool _syncing = false;
  bool _markingAll = false;

  bool get _isMiscarriage => widget.journeyId == 'miscarriage_support';
  bool get _isNewMother => widget.journeyId == 'new_mother';

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(widget.journeyId);
    _listenInbox();
    _bootstrapInBackground();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  List<Map<String, dynamic>> _sortedNewestFirst(
    List<Map<String, dynamic>> items,
  ) {
    final next = List<Map<String, dynamic>>.from(items);
    next.sort((a, b) {
      final aMs = (a['createdAtMs'] as num?)?.toInt() ?? 0;
      final bMs = (b['createdAtMs'] as num?)?.toInt() ?? 0;
      if (aMs != bMs) return bMs.compareTo(aMs);
      // Stable fallback: unread first when timestamps match.
      final aRead = a['isRead'] == true ? 1 : 0;
      final bRead = b['isRead'] == true ? 1 : 0;
      return aRead.compareTo(bRead);
    });
    return next;
  }

  void _listenInbox() {
    _sub?.cancel();
    _sub = UserRepository.instance
        .watchJourneyNotifications(journeyId: widget.journeyId)
        .listen(
      (items) {
        if (!mounted) return;
        setState(() {
          _items = _sortedNewestFirst(items);
          _loading = false;
        });
      },
      onError: (_) {
        if (!mounted) return;
        setState(() => _loading = false);
      },
    );
  }

  /// Inbox seed + device schedule — never block first paint.
  Future<void> _bootstrapInBackground() async {
    if (mounted) setState(() => _syncing = true);
    try {
      await UserRepository.instance.syncJourneyNotificationsInbox(
        journeyId: widget.journeyId,
      );
      ReminderNotificationService.instance.init().then((_) {
        return ReminderNotificationService.instance.syncFromRepository(
          journeyId: widget.journeyId,
        );
      }).catchError((_) => 0);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _refresh() async {
    setState(() => _syncing = true);
    try {
      await UserRepository.instance.syncJourneyNotificationsInbox(
        journeyId: widget.journeyId,
      );
      ReminderNotificationService.instance
          .syncFromRepository(journeyId: widget.journeyId)
          .catchError((_) => 0);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _markAllRead() async {
    if (_markingAll) return;
    setState(() => _markingAll = true);
    try {
      await UserRepository.instance.markAllNotificationsRead(
        journeyId: widget.journeyId,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  Future<void> _deleteItem(Map<String, dynamic> item) async {
    final id = item['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final title = item['title']?.toString() ?? 'this notification';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete notification?'),
        content: Text('Remove “$title” from your inbox?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: _NotifUi.magenta),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await UserRepository.instance.deleteJourneyNotification(
        journeyId: widget.journeyId,
        notificationId: id,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _toggleItem(Map<String, dynamic> item, bool enabled) async {
    final id = item['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final type = item['type']?.toString() ?? '';
    final sourceId = item['sourceId']?.toString() ?? '';
    final deepLink = item['deepLink']?.toString() ?? '';

    try {
      await UserRepository.instance.setJourneyNotificationEnabled(
        journeyId: widget.journeyId,
        notificationId: id,
        enabled: enabled,
      );

      // Mirror reminder / checkup schedules so phone alerts match.
      if ((type == 'reminder' || type == 'checkup') && sourceId.isNotEmpty) {
        final source = type == 'checkup'
            ? 'checkups'
            : (deepLink.isNotEmpty ? deepLink : 'custom');
        try {
          await UserRepository.instance.setUserReminderEnabled(
            journeyId: widget.journeyId,
            source: source,
            reminderId: sourceId,
            enabled: enabled,
          );
        } catch (_) {}
      }

      if (!enabled) {
        // Off = remove from inbox (same as reminders off).
        await UserRepository.instance.deleteJourneyNotification(
          journeyId: widget.journeyId,
          notificationId: id,
        );
      }

      await ReminderNotificationService.instance.syncFromRepository(
        journeyId: widget.journeyId,
      );
      if (!enabled) {
        await UserRepository.instance.syncJourneyNotificationsInbox(
          journeyId: widget.journeyId,
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _openItem(Map<String, dynamic> item) async {
    final id = item['id']?.toString() ?? '';
    if (id.isNotEmpty && item['isRead'] != true) {
      try {
        await UserRepository.instance.markNotificationRead(
          journeyId: widget.journeyId,
          notificationId: id,
        );
      } catch (_) {}
    }

    final deepLink = item['deepLink']?.toString() ?? '';
    final type = item['type']?.toString() ?? '';
    if (!mounted) return;

    Widget? page;

    if (_isMiscarriage) {
      if (type == 'checkup' || deepLink == 'checkups') {
        page = MiscarriageCheckupScreen(
          daysSinceLoss: widget.daysSinceLoss ?? 18,
        );
      } else if (deepLink == 'water') {
        page = PregnantWaterTrackerScreen(journeyId: widget.journeyId);
      } else if (deepLink == 'medicine' || deepLink == 'meds') {
        page = PregnantMedicineReminderScreen(journeyId: widget.journeyId);
      } else if (deepLink == 'workout' || deepLink == 'recovery') {
        page = MiscarriageRecoveryWorkoutScreen(
          daysSinceLoss: widget.daysSinceLoss,
        );
      } else if (deepLink == 'nutrition' || deepLink == 'meals') {
        page = const RecoveryNutritionScreen();
      } else if (deepLink == 'plan' || type == 'tip') {
        page = MiscarriagePlanScreen(
          showBack: true,
          daysSinceLoss: widget.daysSinceLoss,
        );
      } else {
        page = PregnantRemindersScreen(journeyId: widget.journeyId);
      }
    } else if (type == 'checkup' || deepLink == 'checkups') {
      page = PregnantCheckupsScreen(
        weeksPregnant: UserPreferences.instance.weeksPregnant,
      );
    } else if (deepLink == 'water') {
      page = PregnantWaterTrackerScreen(journeyId: widget.journeyId);
    } else if (deepLink == 'medicine' || deepLink == 'meds') {
      page = PregnantMedicineReminderScreen(journeyId: widget.journeyId);
    } else if (type == 'reminder' ||
        deepLink == 'vitamins' ||
        deepLink == 'meals' ||
        deepLink == 'plan' ||
        deepLink == 'workout' ||
        deepLink == 'custom' ||
        deepLink == 'nutrition') {
      page = PregnantRemindersScreen(
        journeyId: widget.journeyId,
        weeksPregnant: UserPreferences.instance.weeksPregnant,
      );
    }

    if (page != null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => page!),
      );
      if (mounted) await _refresh();
    }
  }

  int get _unreadCount => _items.where((e) => e['isRead'] != true).length;

  String get _subtitle {
    if (_isMiscarriage) return 'Recovery alerts & checkup reminders';
    if (_isNewMother) return 'Reminders, checkups & recovery tips';
    return 'Today’s alerts & updates';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _isMiscarriage || _isNewMother
          ? AppColors.softPink
          : _NotifUi.bgTop,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: _isMiscarriage || _isNewMother
                ? const [
                    AppColors.softPink,
                    Color(0xFFFFF7FA),
                    Color(0xFFFFF7FA),
                  ]
                : const [
                    _NotifUi.bgTop,
                    _NotifUi.bg,
                    _NotifUi.bg,
                  ],
            stops: const [0, 0.2, 1],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: _NotifUi.ink,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Notifications',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: _NotifUi.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _subtitle,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: _NotifUi.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Manage reminder schedules',
                      onPressed: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PregnantRemindersScreen(
                              journeyId: widget.journeyId,
                              weeksPregnant:
                                  UserPreferences.instance.weeksPregnant,
                            ),
                          ),
                        );
                        if (mounted) await _refresh();
                      },
                      icon: const Icon(
                        Icons.alarm_rounded,
                        color: _NotifUi.ink,
                      ),
                    ),
                    if (_unreadCount > 0)
                      TextButton(
                        onPressed: _markingAll ? null : _markAllRead,
                        child: _markingAll
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: _NotifUi.magenta,
                                ),
                              )
                            : const Text(
                                'Mark all',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: _NotifUi.magenta,
                                  fontSize: 13,
                                ),
                              ),
                      ),
                  ],
                ),
              ),
              if (_unreadCount > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '$_unreadCount unread',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _NotifUi.muted,
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: _NotifUi.magenta,
                        ),
                      )
                    : RefreshIndicator(
                        color: _NotifUi.magenta,
                        onRefresh: _refresh,
                        child: _items.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding:
                                    const EdgeInsets.fromLTRB(20, 8, 20, 28),
                                children: [
                                  _EmptyInbox(
                                    syncing: _syncing,
                                    onRefresh: _refresh,
                                    onOpenReminders: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) =>
                                              PregnantRemindersScreen(
                                            journeyId: widget.journeyId,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              )
                            : ListView.separated(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding:
                                    const EdgeInsets.fromLTRB(20, 4, 20, 28),
                                itemCount: _items.length,
                                separatorBuilder: (context, index) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final item = _items[index];
                                  return Dismissible(
                                    key: ValueKey(item['id']?.toString() ??
                                        'n_$index'),
                                    direction: DismissDirection.endToStart,
                                    background: Container(
                                      alignment: Alignment.centerRight,
                                      padding: const EdgeInsets.only(right: 20),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFE4E8),
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                      child: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: _NotifUi.magenta,
                                      ),
                                    ),
                                    confirmDismiss: (_) async {
                                      await _deleteItem(item);
                                      return false;
                                    },
                                    child: _NotificationTile(
                                      item: item,
                                      onTap: () => _openItem(item),
                                      onToggle: (v) => _toggleItem(item, v),
                                      onDelete: () => _deleteItem(item),
                                    ),
                                  );
                                },
                              ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.item,
    required this.onTap,
    required this.onToggle,
    required this.onDelete,
  });

  final Map<String, dynamic> item;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  IconData get _icon {
    switch (item['type']?.toString()) {
      case 'checkup':
        return Icons.event_available_rounded;
      case 'reminder':
        return Icons.alarm_rounded;
      case 'tip':
        return Icons.auto_awesome_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  Color get _accent {
    switch (item['type']?.toString()) {
      case 'checkup':
        return _NotifUi.coral;
      case 'reminder':
        return _NotifUi.teal;
      case 'tip':
        return _NotifUi.amber;
      default:
        return _NotifUi.magenta;
    }
  }

  String _timeLabel(int ms) {
    if (ms <= 0) return '';
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(dt.year, dt.month, dt.day);
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final clock = '$h:$m $period';
    if (day == today) return 'Today · $clock';
    if (day == today.subtract(const Duration(days: 1))) {
      return 'Yesterday · $clock';
    }
    return '${dt.day}/${dt.month}/${dt.year} · $clock';
  }

  @override
  Widget build(BuildContext context) {
    final unread = item['isRead'] != true;
    final enabled = item['enabled'] != false;
    final title = item['title']?.toString() ?? 'Notification';
    final body = item['body']?.toString() ?? '';
    final time = _timeLabel((item['createdAtMs'] as num?)?.toInt() ?? 0);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: unread
                  ? _NotifUi.magenta.withValues(alpha: 0.28)
                  : _NotifUi.line,
            ),
            color: unread ? const Color(0xFFFFF3EC) : Colors.white,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(_icon, color: _accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight:
                                  unread ? FontWeight.w800 : FontWeight.w700,
                              color: _NotifUi.ink,
                            ),
                          ),
                        ),
                        if (unread)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: _NotifUi.magenta,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    if (body.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        body,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          fontWeight: FontWeight.w500,
                          color: _NotifUi.muted,
                        ),
                      ),
                    ],
                    if (time.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        time,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: _NotifUi.muted.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Text(
                          'Alert',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _NotifUi.muted,
                          ),
                        ),
                        const Spacer(),
                        Switch.adaptive(
                          value: enabled,
                          activeThumbColor: _NotifUi.magenta,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          onChanged: onToggle,
                        ),
                        IconButton(
                          tooltip: 'Delete',
                          onPressed: onDelete,
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                            color: _NotifUi.muted,
                          ),
                        ),
                      ],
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

class _EmptyInbox extends StatelessWidget {
  const _EmptyInbox({
    required this.syncing,
    required this.onRefresh,
    required this.onOpenReminders,
  });

  final bool syncing;
  final Future<void> Function() onRefresh;
  final VoidCallback onOpenReminders;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _NotifUi.line),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: _NotifUi.bgTop,
              shape: BoxShape.circle,
              border: Border.all(color: _NotifUi.line),
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              color: _NotifUi.magenta,
              size: 30,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'You’re all caught up',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: _NotifUi.ink,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Due reminders, checkup alerts, and tips for your journey appear here. Newest notifications stay on top.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.4,
              color: _NotifUi.muted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: syncing ? null : onRefresh,
                child: Text(
                  syncing ? 'Refreshing…' : 'Refresh',
                  style: const TextStyle(
                    color: _NotifUi.magenta,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton(
                onPressed: onOpenReminders,
                child: const Text(
                  'Reminders',
                  style: TextStyle(
                    color: _NotifUi.teal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
