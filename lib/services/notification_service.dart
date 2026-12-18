import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/reminder_event.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();
  static const String _channelId = 'event_countdown_channel';
  static const int _maxSlots = 365;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    _channelId,
    'Event countdowns',
    description: 'Daily reminders for upcoming event deadlines',
    importance: Importance.max,
  );

  Future<void> initialize() async {
    tz_data.initializeTimeZones();
    try {
      final localTimeZone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(localTimeZone));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(_channel);
    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();
  }

  Future<void> scheduleCountdownForEvent(ReminderEvent event) async {
    await cancelCountdownForEvent(event.id);

    final occurrences = <DateTime>[];
    var occurrence = event.createdAt.add(const Duration(hours: 24));

    while (!occurrence.isAfter(event.targetDateTime) &&
        occurrences.length < _maxSlots) {
      occurrences.add(occurrence);
      occurrence = occurrence.add(const Duration(hours: 24));
    }

    if ((occurrences.isEmpty ||
            !occurrences.last.isAtSameMomentAs(event.targetDateTime)) &&
        occurrences.length < _maxSlots) {
      occurrences.add(event.targetDateTime);
    }

    final now = DateTime.now();
    for (var index = 0; index < occurrences.length; index++) {
      final scheduledAt = occurrences[index];
      if (!scheduledAt.isAfter(now)) {
        continue;
      }

      final remaining = event.targetDateTime.difference(scheduledAt);
      final body = remaining <= Duration.zero
          ? 'Due now.'
          : _formatRemaining(remaining);

      await _plugin.zonedSchedule(
        _notificationId(event.id, index),
        event.title,
        body,
        tz.TZDateTime.from(scheduledAt, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            'Event countdowns',
            channelDescription: 'Daily reminders for upcoming event deadlines',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    }
  }

  Future<void> cancelCountdownForEvent(
    String eventId, {
    int maxSlots = _maxSlots,
  }) async {
    for (var index = 0; index < maxSlots; index++) {
      await _plugin.cancel(_notificationId(eventId, index));
    }

    // Remove schedules created by the earlier integer-ID implementation.
    final legacyId = int.tryParse(eventId);
    if (legacyId != null) {
      for (var index = 0; index < 60; index++) {
        await _plugin.cancel(legacyId * 100 + index);
      }
    }
  }

  int _notificationId(String eventId, int occurrenceIndex) {
    var hash = 0x811c9dc5;
    for (final codeUnit in eventId.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return (hash + occurrenceIndex) & 0x7fffffff;
  }

  String _formatRemaining(Duration remaining) {
    final days = remaining.inDays;
    final hours = remaining.inHours.remainder(24);
    if (days > 0) {
      return '${days}d ${hours}h left';
    }

    final minutes = remaining.inMinutes;
    if (hours > 0) {
      return '${hours}h ${minutes.remainder(60)}m left';
    }
    if (minutes > 0) {
      return '${minutes}m left';
    }
    return 'Less than a minute left';
  }
}
