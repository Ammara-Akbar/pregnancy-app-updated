import 'dart:async';

import '../services/reminder_notification_service.dart';
import '../services/user_repository.dart';

/// Watches community messages and offer updates for the bottom-bar dot
/// and a phone alert. The dot stays until each related screen is opened.
class CommunityAttention {
  StreamSubscription<List<Map<String, dynamic>>>? _sub;
  var _ready = false;
  final Set<String> _seen = {};

  void attach({
    required String journeyId,
    required void Function(bool hasDot) onDot,
  }) {
    _sub?.cancel();
    _ready = false;
    _seen.clear();
    _sub = UserRepository.instance
        .watchJourneyNotifications(journeyId: journeyId)
        .listen((items) {
      final alerts = [
        for (final item in items)
          if (UserRepository.instance.isCommunityAlert(item)) item,
      ];
      onDot(alerts.isNotEmpty);
      if (!_ready) {
        _ready = true;
        for (final item in alerts) {
          final id = item['id']?.toString() ?? '';
          if (id.isNotEmpty) _seen.add(id);
        }
        return;
      }
      for (final item in alerts) {
        final id = item['id']?.toString() ?? '';
        if (id.isEmpty || !_seen.add(id)) continue;
        ReminderNotificationService.instance.showInstant(
          id: id.hashCode & 0x7fffffff,
          title: item['title']?.toString() ?? 'Community',
          body: item['body']?.toString() ?? 'Open Community to see it.',
        );
      }
    });
  }

  void dispose() {
    _sub?.cancel();
  }
}
