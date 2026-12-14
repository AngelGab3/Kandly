import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ReminderPreference {
  const ReminderPreference({
    required this.enabled,
    required this.hour,
    required this.minute,
  });

  final bool enabled;
  final int hour;
  final int minute;
}

/// Daily reminder scheduler for macOS, iOS, and iPadOS.
/// Uses native `UNCalendarNotificationTrigger` at the user's chosen `hour:minute`
/// with graceful `flutter_local_notifications` fallback.
class LocalNotificationService {
  static const MethodChannel _nativeChannel = MethodChannel(
    'com.kandly.studio/native',
  );
  static const _kEnabledKey = 'kandly_daily_notif_enabled';
  static const _kHourKey = 'kandly_daily_notif_hour';
  static const _kMinuteKey = 'kandly_daily_notif_minute';
  static const int _dailyNotificationId = 6001;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  bool get supportsNativeScheduling {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  Future<void> _ensureInitialized() async {
    if (_initialized || !supportsNativeScheduling) return;
    const darwinSettings = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      iOS: darwinSettings,
      macOS: darwinSettings,
    );
    await _plugin.initialize(settings: initSettings);
    _initialized = true;
  }

  Future<ReminderPreference> loadPreference() async {
    final prefs = await SharedPreferences.getInstance();
    return ReminderPreference(
      enabled: prefs.getBool(_kEnabledKey) ?? false,
      hour: (prefs.getInt(_kHourKey) ?? 9).clamp(0, 23),
      minute: (prefs.getInt(_kMinuteKey) ?? 0).clamp(0, 59),
    );
  }

  Future<ReminderPreference> configureDailyReminder({
    required bool enabled,
    required int hour,
    required int minute,
  }) async {
    final safeH = hour.clamp(0, 23);
    final safeM = minute.clamp(0, 59);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kEnabledKey, enabled);
    await prefs.setInt(_kHourKey, safeH);
    await prefs.setInt(_kMinuteKey, safeM);

    if (supportsNativeScheduling) {
      var scheduledNatively = false;
      try {
        final ok = await _nativeChannel.invokeMethod<bool>(
          'scheduleDailyReminder',
          {
            'enabled': enabled,
            'hour': safeH,
            'minute': safeM,
            'title': 'Kandly · Momento de repasar',
            'body': 'Tus tarjetas de hoy están listas para repasar.',
          },
        );
        scheduledNatively = ok == true;
      } catch (_) {}

      if (!scheduledNatively) {
        try {
          await _ensureInitialized();
          if (enabled) {
            const details = NotificationDetails(
              iOS: DarwinNotificationDetails(),
              macOS: DarwinNotificationDetails(),
            );
            await _plugin.periodicallyShow(
              id: _dailyNotificationId,
              title: 'Kandly · Momento de repasar',
              body: 'Tus tarjetas de hoy están listas para repasar.',
              repeatInterval: RepeatInterval.daily,
              notificationDetails: details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            );
          } else {
            await _plugin.cancel(id: _dailyNotificationId);
          }
        } catch (_) {}
      }
    }

    return ReminderPreference(enabled: enabled, hour: safeH, minute: safeM);
  }

  Future<void> showImmediateNotification({
    required String title,
    required String body,
    int id = 6099,
  }) async {
    if (!supportsNativeScheduling) return;
    try {
      await _ensureInitialized();
      const details = NotificationDetails(
        iOS: DarwinNotificationDetails(),
        macOS: DarwinNotificationDetails(),
      );
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
      );
    } catch (_) {
      // Ignore in test harnesses or if notification permission wasn't granted
    }
  }
}
