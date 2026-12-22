import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'user_repository.dart';

/// Schedules enabled pregnancy reminders as real device notifications.
class ReminderNotificationService {
  ReminderNotificationService._();

  static final ReminderNotificationService instance =
      ReminderNotificationService._();

  static const _channelId = 'pregnancy_reminders_v2';
  static const _channelName = 'Pregnancy reminders';
  static const _channelDesc =
      'Scheduled alerts for water, vitamins, meals, checkups, and more.';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _ready = false;
  String? _lastError;

  bool get isReady => _ready;
  String? get lastError => _lastError;

  static bool _isMissingPlugin(Object e) =>
      e is MissingPluginException ||
      e.toString().contains('MissingPluginException');

  static const _rebuildHint =
      'Phone alerts need a full app rebuild. Stop the app, then run: flutter clean && flutter run';

  Future<void> init() async {
    if (_ready || kIsWeb) return;
    if (!(Platform.isAndroid || Platform.isIOS)) {
      _lastError = 'Phone notifications only work on Android/iOS.';
      return;
    }

    try {
      _configureLocalTimeZone();

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      );

      final ok = await _plugin.initialize(settings: initSettings);
      if (ok == false) {
        _lastError = 'Notification plugin failed to initialize.';
        return;
      }

      await _createAndroidChannel();
      await _requestPermissions();
      _ready = true;
      _lastError = null;
      debugPrint('[Reminders] notification service ready');
    } catch (e, st) {
      if (_isMissingPlugin(e)) {
        _lastError = _rebuildHint;
        debugPrint(
          '[Reminders] init failed: native plugins not linked.\n$_rebuildHint',
        );
      } else {
        _lastError = e.toString();
        debugPrint('[Reminders] init failed: $e\n$st');
      }
    }
  }

  /// Uses the timezone database with the device wall clock — no native plugin.
  void _configureLocalTimeZone() {
    tz_data.initializeTimeZones();
    try {
      // Prefer a named zone when the offset matches; otherwise UTC + absolute ms.
      final offset = DateTime.now().timeZoneOffset;
      final name = DateTime.now().timeZoneName;
      debugPrint('[Reminders] device clock zone=$name offset=$offset');
      // Keep default location; schedule builders use wall-clock DateTime.
    } catch (e) {
      debugPrint('[Reminders] timezone setup note: $e');
    }
  }

  Future<void> _createAndroidChannel() async {
    if (!Platform.isAndroid) return;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDesc,
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ),
    );
  }

  Future<void> _requestPermissions() async {
    await _askOsPermissions();
  }

  /// Asks the OS for notification permission. Returns false if denied.
  Future<bool> ensurePermissions() async {
    if (kIsWeb) return false;
    if (!_ready) await init();
    return _askOsPermissions();
  }

  Future<bool> _askOsPermissions() async {
    if (kIsWeb) return false;
    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final notifications =
          await android?.requestNotificationsPermission() ?? true;
      final exact = await android?.requestExactAlarmsPermission() ?? true;
      debugPrint(
        '[Reminders] android permissions notifications=$notifications exact=$exact',
      );
      if (notifications == false) {
        _lastError =
            'Notification permission denied. Enable it in system settings.';
        return false;
      }
      return true;
    }
    if (Platform.isIOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      final granted =
          await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
      debugPrint('[Reminders] ios permissions granted=$granted');
      if (!granted) {
        _lastError =
            'Notification permission denied. Enable it in iPhone Settings.';
        return false;
      }
      return true;
    }
    return false;
  }

  NotificationDetails get _details => NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      icon: '@mipmap/ic_launcher',
      channelShowBadge: true,
      visibility: NotificationVisibility.public,
    ),
    iOS: const DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
  );

  /// Shows a phone alert right away, for example when an offer request arrives.
  Future<bool> showInstant({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!_ready) await init();
    if (!_ready) return false;
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _details,
        payload: 'offer_request',
      );
      return true;
    } catch (e) {
      _lastError = e.toString();
      return false;
    }
  }

  /// Instant notification so the user can verify device alerts work.
  Future<bool> showTestNotification({
    String title = 'Reminder test',
    String body = 'Phone alerts are working for your pregnancy reminders.',
  }) async {
    if (!_ready) await init();
    if (!_ready) return false;
    try {
      await _plugin.show(
        id: 999001,
        title: title,
        body: body,
        notificationDetails: _details,
        payload: 'test',
      );
      return true;
    } catch (e) {
      _lastError = e.toString();
      debugPrint('[Reminders] showTest failed: $e');
      return false;
    }
  }

  List<int> _parseDays(dynamic daysRaw) {
    final days = <int>[];
    if (daysRaw is List) {
      for (final d in daysRaw) {
        if (d == null) continue;
        final v = d is num ? d.toInt() : int.tryParse(d.toString());
        if (v != null && v >= 1 && v <= 7) days.add(v);
      }
    }
    final unique = days.toSet().toList()..sort();
    return unique.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : unique;
  }

  bool _sourceAllowedBySettings({
    required String source,
    required String journeyId,
    Map<String, dynamic>? settings,
  }) {
    if (settings == null || journeyId != 'new_mother') return true;
    final s = source.toLowerCase();
    final feeding =
        s.contains('feed') ||
        s.contains('diaper') ||
        s.contains('sleep') ||
        s.contains('baby');
    final recovery =
        s.contains('water') ||
        s.contains('vitamin') ||
        s.contains('exercise') ||
        s.contains('workout') ||
        s.contains('recovery');
    final appointment =
        s.contains('checkup') ||
        s.contains('appointment') ||
        s.contains('visit');
    final habitLike = feeding || recovery;
    if (habitLike && settings['habitReminders'] == false) return false;
    if (feeding && settings['feedingReminders'] == false) return false;
    if (recovery && settings['recoveryReminders'] == false) return false;
    if (appointment && settings['appointmentAlerts'] == false) return false;
    return true;
  }

  /// Cancels all scheduled reminders, then schedules enabled ones by weekday.
  /// Returns how many weekday notification slots were scheduled.
  Future<int> syncFromRepository({
    String journeyId = 'pregnant',
    bool alsoShowSmokeTest = false,
  }) async {
    if (kIsWeb) return 0;
    if (!_ready) await init();
    if (!_ready) return 0;

    await _plugin.cancelAll();

    Map<String, dynamic>? settings;
    // Respect settings when present, but never block forever on a bad read.
    try {
      settings = await UserRepository.instance.getAppSettings(
        journeyId: journeyId,
      );
      if (settings['pushNotifications'] == false) {
        debugPrint('[Reminders] push notifications disabled in App Settings');
        if (alsoShowSmokeTest) {
          await showTestNotification(
            title: 'Phone alerts are off',
            body: 'Turn on push notifications in App Settings.',
          );
        }
        return 0;
      }
      // Pregnancy / bride: master habit switch cancels all habit schedules.
      if (journeyId != 'new_mother' && settings['habitReminders'] == false) {
        debugPrint('[Reminders] habit reminders disabled in App Settings');
        if (alsoShowSmokeTest) {
          await showTestNotification(
            title: 'Habit reminders are off',
            body: 'Turn on habit reminders in App Settings.',
          );
        }
        return 0;
      }
    } catch (_) {}

    List<Map<String, dynamic>> reminders = const [];
    try {
      reminders = await UserRepository.instance.getAllUserReminders(
        journeyId: journeyId,
      );
    } catch (e) {
      _lastError = 'Could not load reminders: $e';
      debugPrint('[Reminders] load failed: $e');
      return 0;
    }

    var scheduled = 0;
    for (final r in reminders) {
      if (r['enabled'] == false) continue;
      final id = r['id']?.toString() ?? '';
      final source = r['source']?.toString() ?? 'reminder';
      if (id.isEmpty) continue;
      if (!_sourceAllowedBySettings(
        source: source,
        journeyId: journeyId,
        settings: settings,
      )) {
        continue;
      }

      final hour = (r['hour'] as num?)?.toInt() ?? 9;
      final minute = (r['minute'] as num?)?.toInt() ?? 0;
      final title = r['title']?.toString() ?? 'Reminder';
      final rawSubtitle = (r['subtitle']?.toString() ?? '').trim();
      final body = rawSubtitle.isNotEmpty
          ? rawSubtitle
          : 'Time for your reminder';

      // Water: schedule every interval between start and end.
      if (source == 'water') {
        final waterScheduled = await _scheduleWaterSlots(
          id: id,
          source: source,
          title: title,
          body: body.isNotEmpty ? body : 'Time for a glass of water',
          startHour: hour,
          startMinute: minute,
          reminder: r,
        );
        scheduled += waterScheduled;
        continue;
      }

      // Date-specific checkup: one-shot on selected day (+ morning-of alert).
      final dateMs = (r['dateMs'] as num?)?.toInt() ?? 0;
      if (source == 'vaccines' && dateMs > 0) {
        final day = DateTime.fromMillisecondsSinceEpoch(dateMs);
        final appointment = DateTime(
          day.year,
          day.month,
          day.day,
          hour.clamp(0, 23),
          minute.clamp(0, 59),
        );
        final now = DateTime.now();
        if (appointment.isAfter(now)) {
          final ok = await _scheduleOneShot(
            id: _stableId('$source:$id:at'),
            when: appointment,
            title: title,
            body: body,
            payload: '$source|$id|at',
          );
          if (ok) scheduled++;
        }
        final beforeDays = (r['remindBeforeDays'] as num?)?.toInt() ?? 0;
        if (beforeDays > 0) {
          final earlier = appointment.subtract(Duration(days: beforeDays));
          if (earlier.isAfter(now)) {
            final ok = await _scheduleOneShot(
              id: _stableId('$source:$id:before'),
              when: earlier,
              title: title,
              body: beforeDays == 1
                  ? '$title is tomorrow at ${_clock(hour, minute)}.'
                  : '$title is in $beforeDays days.',
              payload: '$source|$id|before',
            );
            if (ok) scheduled++;
          }
        }
        continue;
      }
      final oneShot = r['oneShot'] == true || source == 'checkups';
      if (oneShot && dateMs > 0) {
        final day = DateTime.fromMillisecondsSinceEpoch(dateMs);
        final appointment = DateTime(
          day.year,
          day.month,
          day.day,
          hour.clamp(0, 23),
          minute.clamp(0, 59),
        );
        final now = DateTime.now();

        // Exact appointment time
        if (appointment.isAfter(now)) {
          final ok = await _scheduleOneShot(
            id: _stableId('$source:$id:at'),
            when: appointment,
            title: title,
            body: body,
            payload: '$source|$id|at',
          );
          if (ok) {
            scheduled++;
            debugPrint(
              '[Reminders] one-shot #$id "$title" at ${appointment.toIso8601String()}',
            );
          }
        }

        // Morning-of reminder (9:00) if appointment is later that day
        final morning = DateTime(day.year, day.month, day.day, 9, 0);
        if (morning.isAfter(now) &&
            appointment.difference(morning).inMinutes >= 60) {
          final ok = await _scheduleOneShot(
            id: _stableId('$source:$id:morning'),
            when: morning,
            title: 'Checkup today',
            body:
                '$title is today at ${_clock(hour, minute)}. You’ve got this.',
            payload: '$source|$id|morning',
          );
          if (ok) scheduled++;
        }

        // Day-before reminder at 18:00
        final eve = DateTime(
          day.year,
          day.month,
          day.day,
          18,
          0,
        ).subtract(const Duration(days: 1));
        if (eve.isAfter(now)) {
          final ok = await _scheduleOneShot(
            id: _stableId('$source:$id:eve'),
            when: eve,
            title: 'Checkup tomorrow',
            body: '$title is tomorrow at ${_clock(hour, minute)}.',
            payload: '$source|$id|eve',
          );
          if (ok) scheduled++;
        }
        continue;
      }

      final activeDays = _parseDays(r['days']);

      // Every day → one daily repeating notification (more reliable).
      if (activeDays.length >= 7) {
        final notifId = _stableId('$source:$id:daily');
        final when = _nextInstanceOfTime(hour, minute);
        final ok = await _scheduleRepeating(
          id: notifId,
          when: when,
          title: title,
          body: body,
          payload: '$source|$id|daily',
          match: DateTimeComponents.time,
        );
        if (ok) {
          scheduled++;
          debugPrint(
            '[Reminders] scheduled daily #$notifId "$title" at ${when.toIso8601String()}',
          );
        }
        continue;
      }

      for (final weekday in activeDays) {
        final notifId = _stableId('$source:$id:d$weekday');
        final when = _nextInstanceOfWeekday(weekday, hour, minute);
        final ok = await _scheduleRepeating(
          id: notifId,
          when: when,
          title: title,
          body: body,
          payload: '$source|$id|$weekday',
          match: DateTimeComponents.dayOfWeekAndTime,
        );
        if (ok) {
          scheduled++;
          debugPrint(
            '[Reminders] scheduled #$notifId "$title" weekday=$weekday at ${when.toIso8601String()}',
          );
        }
      }
    }

    if (alsoShowSmokeTest) {
      await showTestNotification(
        title: scheduled > 0
            ? '$scheduled alert${scheduled == 1 ? '' : 's'} scheduled'
            : 'No active reminders yet',
        body: scheduled > 0
            ? 'You’ll get phone alerts on the days and times you set.'
            : 'Turn on a reminder first, then tap Test again.',
      );
    }

    debugPrint('[Reminders] sync done — scheduled=$scheduled');
    return scheduled;
  }

  Future<int> _scheduleWaterSlots({
    required String id,
    required String source,
    required String title,
    required String body,
    required int startHour,
    required int startMinute,
    required Map<String, dynamic> reminder,
  }) async {
    final raw = reminder['raw'];
    final settings = raw is Map
        ? Map<String, dynamic>.from(raw)
        : <String, dynamic>{};
    final endHour =
        (reminder['endHour'] as num?)?.toInt() ??
        (settings['endHour'] as num?)?.toInt() ??
        22;
    final endMinute =
        (reminder['endMinute'] as num?)?.toInt() ??
        (settings['endMinute'] as num?)?.toInt() ??
        0;
    final frequency =
        reminder['frequency']?.toString() ??
        settings['frequency']?.toString() ??
        '1 Hour';
    final intervalMin = switch (frequency) {
      '30 Minutes' => 30,
      '2 Hours' => 120,
      '3 Hours' => 180,
      _ => 60,
    };

    final slots = <(int hour, int minute)>[];
    var cursor = startHour.clamp(0, 23) * 60 + startMinute.clamp(0, 59);
    final end = endHour.clamp(0, 23) * 60 + endMinute.clamp(0, 59);
    // Cap slots so we don't schedule hundreds of notifications.
    while (cursor <= end && slots.length < 24) {
      slots.add((cursor ~/ 60, cursor % 60));
      cursor += intervalMin;
    }
    if (slots.isEmpty) {
      slots.add((startHour.clamp(0, 23), startMinute.clamp(0, 59)));
    }

    final activeDays = _parseDays(reminder['days'] ?? settings['days']);
    var scheduled = 0;
    final waterBody = body.contains('Every')
        ? 'Sip water to stay hydrated'
        : body;

    for (var i = 0; i < slots.length; i++) {
      final slot = slots[i];
      final slotTitle = i == 0 ? title : 'Drink water';
      final slotBody = i == 0
          ? waterBody
          : 'Hydration check · ${_clock(slot.$1, slot.$2)}';

      if (activeDays.length >= 7) {
        final notifId = _stableId('$source:$id:slot$i:daily');
        final when = _nextInstanceOfTime(slot.$1, slot.$2);
        final ok = await _scheduleRepeating(
          id: notifId,
          when: when,
          title: slotTitle,
          body: slotBody,
          payload: '$source|$id|slot$i',
          match: DateTimeComponents.time,
        );
        if (ok) scheduled++;
        continue;
      }

      for (final weekday in activeDays) {
        final notifId = _stableId('$source:$id:slot$i:d$weekday');
        final when = _nextInstanceOfWeekday(weekday, slot.$1, slot.$2);
        final ok = await _scheduleRepeating(
          id: notifId,
          when: when,
          title: slotTitle,
          body: slotBody,
          payload: '$source|$id|slot$i|$weekday',
          match: DateTimeComponents.dayOfWeekAndTime,
        );
        if (ok) scheduled++;
      }
    }

    debugPrint(
      '[Reminders] water "$title" slots=${slots.length} scheduled=$scheduled '
      'freq=$frequency window=${_clock(startHour, startMinute)}-${_clock(endHour, endMinute)}',
    );
    return scheduled;
  }

  Future<bool> _scheduleOneShot({
    required int id,
    required DateTime when,
    required String title,
    required String body,
    required String payload,
  }) async {
    if (!when.isAfter(DateTime.now())) return false;
    final tzWhen = _toTz(when);
    final modes = <AndroidScheduleMode>[
      AndroidScheduleMode.exactAllowWhileIdle,
      AndroidScheduleMode.alarmClock,
      AndroidScheduleMode.inexactAllowWhileIdle,
    ];

    for (final mode in modes) {
      try {
        await _plugin.zonedSchedule(
          id: id,
          scheduledDate: tzWhen,
          notificationDetails: _details,
          androidScheduleMode: mode,
          title: title,
          body: body,
          payload: payload,
        );
        return true;
      } catch (e) {
        debugPrint('[Reminders] one-shot mode $mode failed: $e');
        _lastError = e.toString();
      }
    }
    return false;
  }

  String _clock(int hour, int minute) {
    final h = hour % 12 == 0 ? 12 : hour % 12;
    final m = minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }

  Future<bool> _scheduleRepeating({
    required int id,
    required tz.TZDateTime when,
    required String title,
    required String body,
    required String payload,
    required DateTimeComponents match,
  }) async {
    final modes = <AndroidScheduleMode>[
      AndroidScheduleMode.exactAllowWhileIdle,
      AndroidScheduleMode.alarmClock,
      AndroidScheduleMode.inexactAllowWhileIdle,
    ];

    for (final mode in modes) {
      try {
        await _plugin.zonedSchedule(
          id: id,
          scheduledDate: when,
          notificationDetails: _details,
          androidScheduleMode: mode,
          title: title,
          body: body,
          payload: payload,
          matchDateTimeComponents: match,
        );
        return true;
      } catch (e) {
        debugPrint('[Reminders] schedule mode $mode failed: $e');
        _lastError = e.toString();
      }
    }
    return false;
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = DateTime.now();
    var scheduled = DateTime(
      now.year,
      now.month,
      now.day,
      hour.clamp(0, 23),
      minute.clamp(0, 59),
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return _toTz(scheduled);
  }

  /// Next occurrence of [weekday] (1=Mon … 7=Sun) at local [hour]:[minute].
  tz.TZDateTime _nextInstanceOfWeekday(int weekday, int hour, int minute) {
    final now = DateTime.now();
    var scheduled = DateTime(
      now.year,
      now.month,
      now.day,
      hour.clamp(0, 23),
      minute.clamp(0, 59),
    );
    while (scheduled.weekday != weekday || !scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return _toTz(scheduled);
  }

  /// Prefer true local TZ when available; otherwise absolute ms (wall clock).
  tz.TZDateTime _toTz(DateTime localWallClock) {
    try {
      final nowTz = tz.TZDateTime.now(tz.local);
      // If tz.local matches device offset, construct in that location.
      if (nowTz.timeZoneOffset == DateTime.now().timeZoneOffset) {
        return tz.TZDateTime(
          tz.local,
          localWallClock.year,
          localWallClock.month,
          localWallClock.day,
          localWallClock.hour,
          localWallClock.minute,
          localWallClock.second,
        );
      }
    } catch (_) {}
    return tz.TZDateTime.fromMillisecondsSinceEpoch(
      tz.local,
      localWallClock.millisecondsSinceEpoch,
    );
  }

  int _stableId(String key) {
    var hash = 0;
    for (final unit in key.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }
}
