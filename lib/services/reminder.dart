import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// 매일 저녁 감사 알림
abstract final class Reminder {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static const _id = 1;
  static bool _ready = false;

  static Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation((await FlutterTimezone.getLocalTimezone()).identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Asia/Seoul'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_reminder'),
        iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
      ),
    );
    _ready = true;
  }

  /// 권한이 없거나 실패하면 false
  static Future<bool> schedule(int minutes) async {
    if (kIsWeb) return false;
    try {
      await _init();
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      final ok = await android?.requestNotificationsPermission() ?? await ios?.requestPermissions(alert: true, sound: true) ?? false;
      if (!ok) return false;
      final now = tz.TZDateTime.now(tz.local);
      var at = tz.TZDateTime(tz.local, now.year, now.month, now.day, minutes ~/ 60, minutes % 60);
      if (!at.isAfter(now)) at = tz.TZDateTime(tz.local, now.year, now.month, now.day + 1, minutes ~/ 60, minutes % 60);
      await _plugin.zonedSchedule(
        id: _id,
        title: '오늘 감사한 일 세 가지',
        body: '짧게 적어도 괜찮아요.',
        scheduledDate: at,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails('daily', '매일 감사 알림', channelDescription: '정한 시각에 하루 한 번 알려요'),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      return true;
    } catch (e) {
      debugPrint('알림 예약 실패: $e');
      return false;
    }
  }

  static Future<void> cancel() async {
    if (kIsWeb) return;
    try {
      await _init();
      await _plugin.cancel(id: _id);
    } catch (e) {
      debugPrint('알림 취소 실패: $e');
    }
  }
}
