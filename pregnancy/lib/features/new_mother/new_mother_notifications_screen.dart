import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../pregnant/pregnant_medicine_reminder_screen.dart';
import '../pregnant/pregnant_reminders_screen.dart';
import '../pregnant/pregnant_water_tracker_screen.dart';
import 'new_mother_feeding_tracker_screen.dart';
import 'new_mother_plan_screen.dart';
import 'new_mother_private_chat_screen.dart';
import 'new_mother_postpartum_checkup_screen.dart';
import 'new_mother_postpartum_exercises_screen.dart';

abstract final class _NmNotif {
  static const bgTop = Color(0xFFFFF0F5);
  static const bg = Color(0xFFFFF7FA);
  static const line = Color(0xFFF3D6E2);
  static const ink = Color(0xFF3A2A35);
  static const muted = Color(0xFF8A7A84);
  static const magenta = Color(0xFFC24D7F);
  static const plum = Color(0xFF8B4F9A);
  static const teal = Color(0xFF2F8F8A);
  static const amber = Color(0xFFD49A3A);
}

/// New mother notifications inbox — Firebase-backed.
class NewMotherNotificationsScreen extends StatefulWidget {
  const NewMotherNotificationsScreen({
    super.key,
    this.daysPostpartum,
  });

  final int? daysPostpartum;

  @override
  State<NewMotherNotificationsScreen> createState() =>
      _NewMotherNotificationsScreenState();
}

class _NewMotherNotificationsScreenState
    extends State<NewMotherNotificationsScreen> {
  static const _journeyId = 'new_mother';

  StreamSubscription<List<Map<String, dynamic>>>? _sub;
  List<Map<String, dynamic>> _items = const [];
  bool _loading = false;
  bool _syncing = false;
  bool _markingAll = false;
  String? _decidingId;
  List<Map<String, dynamic>> _incoming = const [];

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _listenInbox();
    _bootstrapInBackground();
    _loadIncoming();
  }

  Future<void> _loadIncoming() async {
    try {
      final rows =
          await UserRepository.instance.getPartnerLocalSupportRequests();
      if (!mounted) return;
      setState(() {
        _incoming = [
          for (final row in rows)
            if ((row['status']?.toString() ?? '') == 'submitted')
              {
                'id': 'live_${row['id']}',
                'title': 'New request for your offer',
                'body':
                    '${(row['authorName']?.toString().trim().isNotEmpty ?? false) ? row['authorName'] : 'A mother'} asked for "${row['title'] ?? 'your offer'}".',
                'type': 'offer_request',
                'sourceId': row['id']?.toString() ?? '',
                'actionStatus': 'pending',
                'isRead': false,
                'createdAtMs': (row['createdAtMs'] as num?)?.toInt() ?? 0,
              },
        ];
      });
    } catch (_) {}
  }

  List<Map<String, dynamic>> get _visible {
    final known = <String>{
      for (final item in _items)
        if ((item['sourceId']?.toString() ?? '').isNotEmpty)
          item['sourceId'].toString(),
    };
    final extra = [
      for (final item in _incoming)
        if (!known.contains(item['sourceId']?.toString())) item,
    ];
    final all = [...extra, ..._items];
    all.sort((a, b) {
      final aMs = (a['createdAtMs'] as num?)?.toInt() ?? 0;
      final bMs = (b['createdAtMs'] as num?)?.toInt() ?? 0;
      return bMs.compareTo(aMs);
    });
    return all;
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _listenInbox() {
    _sub?.cancel();
    _sub = UserRepository.instance
        .watchJourneyNotifications(journeyId: _journeyId)
        .listen(
      (items) {
        if (!mounted) return;
        setState(() {
          _items = List<Map<String, dynamic>>.from(items)
            ..sort((a, b) {
              final aMs = (a['createdAtMs'] as num?)?.toInt() ?? 0;
              final bMs = (b['createdAtMs'] as num?)?.toInt() ?? 0;
              return bMs.compareTo(aMs);
            });
          _loading = false;
        });
      },
      onError: (_) {
        if (!mounted) return;
        setState(() => _loading = false);
      },
    );
  }

  Future<void> _bootstrapInBackground() async {
    if (mounted) setState(() => _syncing = true);
    try {
      await UserRepository.instance.syncJourneyNotificationsInbox(
        journeyId: _journeyId,
      );
    } catch (_) {
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _refresh() async {
    setState(() => _syncing = true);
    try {
      await UserRepository.instance.syncJourneyNotificationsInbox(
        journeyId: _journeyId,
      );
      await _loadIncoming();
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
        journeyId: _journeyId,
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

  Future<void> _decideOfferRequest(
    Map<String, dynamic> item,
    String status,
  ) async {
    final requestId = item['sourceId']?.toString() ?? '';
    final notificationId = item['id']?.toString() ?? '';
    if (requestId.isEmpty || _decidingId != null) return;
    setState(() => _decidingId = notificationId);
    try {
      await UserRepository.instance.updateLocalSupportStatus(
        requestId: requestId,
        status: status,
      );
      await _loadIncoming();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'approved'
                ? 'Request accepted. Her My Requests now shows Preparing.'
                : 'Request cancelled. Her My Requests now shows Declined.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _decidingId = null);
    }
  }

  Future<void> _openItem(Map<String, dynamic> item) async {
    final id = item['id']?.toString() ?? '';
    if (id.isNotEmpty && item['isRead'] != true) {
      try {
        await UserRepository.instance.markNotificationRead(
          journeyId: _journeyId,
          notificationId: id,
        );
      } catch (_) {}
    }

    final deepLink = item['deepLink']?.toString() ?? '';
    final type = item['type']?.toString() ?? '';
    if (!mounted) return;

    Widget? page;
    if (type == 'checkup' ||
        deepLink == 'checkups' ||
        deepLink == 'baby_checkups') {
      page = NewMotherPostpartumCheckupScreen(
        daysPostpartum: widget.daysPostpartum ?? 0,
      );
    } else if (deepLink == 'water') {
      page = const PregnantWaterTrackerScreen(journeyId: _journeyId);
    } else if (deepLink == 'medicine' || deepLink == 'meds') {
      page = const PregnantMedicineReminderScreen(journeyId: _journeyId);
    } else if (deepLink == 'feed' || deepLink == 'feeding') {
      page = const NewMotherFeedingTrackerScreen();
    } else if (deepLink == 'plan' || deepLink == 'insights' || type == 'tip') {
      page = NewMotherPlanScreen(
        showBack: true,
        daysPostpartum: widget.daysPostpartum,
      );
    } else if (deepLink == 'workout' || deepLink == 'recovery') {
      page = const NewMotherPostpartumExercisesScreen();
    } else if (type == 'reminder' ||
        deepLink == 'vitamins' ||
        deepLink == 'meals' ||
        deepLink == 'custom') {
      page = const PregnantRemindersScreen(journeyId: _journeyId);
    } else if (type == 'help_message') {
      final sourceId = item['sourceId']?.toString() ?? '';
      final peer = item['peerName']?.toString().trim() ?? '';
      final name = peer.isEmpty ? 'Mother' : peer;
      final requestThread =
          (item['id']?.toString() ?? '').startsWith('help_req_msg_');
      if (sourceId.isNotEmpty) {
        page = NewMotherPrivateChatScreen(
          offerId: requestThread ? null : sourceId,
          helpRequestId: requestThread ? sourceId : null,
          peerName: name,
          peerInitial: name[0].toUpperCase(),
        );
      }
    } else if (type == 'support_message' || deepLink == 'support_chat') {
      final requestId = item['sourceId']?.toString() ?? '';
      final peer = item['peerName']?.toString().trim() ?? '';
      final name = peer.isEmpty ? 'Support chat' : peer;
      if (requestId.isNotEmpty) {
        page = NewMotherPrivateChatScreen(
          supportRequestId: requestId,
          peerName: name,
          peerInitial: name[0].toUpperCase(),
        );
      }
    }

    if (page != null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => page!),
      );
    }
  }

  int get _unreadCount => _visible.where((e) => e['isRead'] != true).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _NmNotif.bgTop,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _NmNotif.bgTop,
              _NmNotif.bg,
              _NmNotif.bg,
            ],
            stops: [0, 0.22, 1],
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
                        color: _NmNotif.ink,
                      ),
                    ),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Notifications',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: _NmNotif.ink,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Offer requests, reminders & tips',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: _NmNotif.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Manage reminders',
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const PregnantRemindersScreen(
                              journeyId: _journeyId,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.alarm_rounded,
                        color: _NmNotif.ink,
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
                                  color: _NmNotif.magenta,
                                ),
                              )
                            : const Text(
                                'Mark all',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: _NmNotif.magenta,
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
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _NmNotif.magenta.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '$_unreadCount unread',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: _NmNotif.magenta,
                        ),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: _NmNotif.magenta,
                        ),
                      )
                    : RefreshIndicator(
                        color: _NmNotif.magenta,
                        onRefresh: _refresh,
                        child: _visible.isEmpty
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
                                              const PregnantRemindersScreen(
                                            journeyId: _journeyId,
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
                                itemCount: _visible.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final item = _visible[index];
                                  final isOffer =
                                      item['type']?.toString() == 'offer_request';
                                  final action =
                                      item['actionStatus']?.toString() ?? '';
                                  final pending = isOffer &&
                                      (action.isEmpty || action == 'pending');
                                  return _NotificationTile(
                                    item: item,
                                    onTap: pending ? null : () => _openItem(item),
                                    deciding: _decidingId == item['id']?.toString(),
                                    onAccept: pending
                                        ? () => _decideOfferRequest(
                                              item,
                                              'approved',
                                            )
                                        : null,
                                    onCancel: pending
                                        ? () => _decideOfferRequest(
                                              item,
                                              'declined',
                                            )
                                        : null,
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
    this.onAccept,
    this.onCancel,
    this.deciding = false,
  });

  final Map<String, dynamic> item;
  final VoidCallback? onTap;
  final VoidCallback? onAccept;
  final VoidCallback? onCancel;
  final bool deciding;

  IconData get _icon {
    switch (item['type']?.toString()) {
      case 'checkup':
        return Icons.event_available_rounded;
      case 'reminder':
        return Icons.alarm_rounded;
      case 'tip':
        return Icons.auto_awesome_rounded;
      case 'offer_request':
        return Icons.volunteer_activism_rounded;
      case 'support_message':
        return Icons.chat_bubble_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  Color get _accent {
    switch (item['type']?.toString()) {
      case 'checkup':
        return _NmNotif.plum;
      case 'reminder':
        return _NmNotif.teal;
      case 'tip':
        return _NmNotif.amber;
      default:
        return _NmNotif.magenta;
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
    final title = item['title']?.toString() ?? 'Notification';
    final body = item['body']?.toString() ?? '';
    final time = _timeLabel((item['createdAtMs'] as num?)?.toInt() ?? 0);
    final action = item['actionStatus']?.toString() ?? '';
    final showActions = onAccept != null && onCancel != null;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: unread
                  ? _NmNotif.magenta.withValues(alpha: 0.3)
                  : _NmNotif.line,
            ),
            color: unread ? const Color(0xFFFFE8F0) : Colors.white,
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
                              color: _NmNotif.ink,
                            ),
                          ),
                        ),
                        if (unread)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: _NmNotif.magenta,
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
                          color: _NmNotif.muted,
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
                          color: _NmNotif.muted.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                    if (showActions) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              onPressed: deciding ? null : onAccept,
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF2F9E6B),
                                foregroundColor: Colors.white,
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(vertical: 8),
                              ),
                              child: const Text(
                                'Accept',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: deciding ? null : onCancel,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _NmNotif.magenta,
                                side: const BorderSide(color: _NmNotif.magenta),
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(vertical: 8),
                              ),
                              child: const Text(
                                'Cancel',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ] else if (item['type']?.toString() == 'offer_request' &&
                        (action == 'accepted' || action == 'declined')) ...[
                      const SizedBox(height: 8),
                      Text(
                        action == 'accepted' ? 'Accepted' : 'Cancelled',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: action == 'accepted'
                              ? const Color(0xFF2F9E6B)
                              : _NmNotif.magenta,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (!showActions) ...[
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: _NmNotif.muted,
                  size: 20,
                ),
              ],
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
        border: Border.all(color: _NmNotif.line),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: _NmNotif.bgTop,
              shape: BoxShape.circle,
              border: Border.all(color: _NmNotif.line),
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              color: _NmNotif.magenta,
              size: 30,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'You’re all caught up',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: _NmNotif.ink,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Due reminders, checkup alerts, and recovery tips appear here. Set schedules in Reminders.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.4,
              color: _NmNotif.muted,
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
                    color: _NmNotif.magenta,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton(
                onPressed: onOpenReminders,
                child: const Text(
                  'Reminders',
                  style: TextStyle(
                    color: _NmNotif.plum,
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
