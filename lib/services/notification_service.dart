import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Локальные напоминания о настроении.
/// Полностью на устройстве, без сервера. На web тихо отключается.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _ready = false;
  bool get isSupported => !kIsWeb;

  static const String _channelId = 'opora_reminders';
  static const String _channelName = 'Напоминания Opora';
  static const String _channelDesc =
      'Мягкие напоминания отметить настроение и позаботиться о себе';

  /// Мягкие, короткие фразы. Без давления и без вины.
  static const List<List<String>> _messages = [
    ['Как ты?', 'Одна минутка — отметить настроение.'],
    ['Маленькая пауза', 'Что сейчас с тобой? Это займёт 20 секунд.'],
    ['Тихое напоминание', 'Можно просто ткнуть в emoji. Этого достаточно.'],
    ['Проверка на доброту', 'Как ты сегодня держишься?'],
    ['Без спешки', 'Отметь настроение, если есть силы. Если нет — тоже ок.'],
    ['Ты молодец, что зашёл', 'Как ощущается этот момент?'],
  ];

  /// Тексты для трёх слотов в течение дня.
  static const List<List<String>> _slotMessages = [
    ['Доброе утро', 'Как ты проснулся? Отметь настроение.'],
    ['Середина дня', 'Маленькая пауза. Что сейчас с тобой?'],
    ['Вечер', 'Как прошёл день? Одна строчка для себя.'],
  ];

  Future<void> init() async {
    if (!isSupported) return;
    try {
      tz_data.initializeTimeZones();
      try {
        final name = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(name));
      } catch (_) {
        // Фолбэк: остаёмся в UTC — время просто сдвинется,
        // но приложение не упадёт.
      }

      // Отдельная монохромная иконка для строки статуса: цветная
      // launcher-иконка превращается в белое пятно.
      const androidInit =
          AndroidInitializationSettings('@drawable/ic_notification');
      const init = InitializationSettings(android: androidInit);

      await _plugin.initialize(init);

      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        await android.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: _channelDesc,
            importance: Importance.defaultImportance,
            playSound: true,
            enableVibration: true,
          ),
        );
        _ready = true;
      }
    } catch (e) {
      if (kDebugMode) debugPrint('NotificationService.init: $e');
    }
  }

  Future<bool> requestPermission() async {
    if (!isSupported) return false;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? false;
    } catch (e) {
      if (kDebugMode) debugPrint('requestPermission: $e');
      return false;
    }
  }

  Future<bool> hasPermission() async {
    if (!isSupported) return false;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.areNotificationsEnabled() ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> cancelAll() async {
    if (!isSupported || !_ready) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {/* тихо */}
  }

  /// Планирует ежедневные напоминания на указанное время.
  Future<void> scheduleDaily(List<int> minutesFromMidnight) async {
    if (!isSupported || !_ready) return;
    await cancelAll();

    // Не более 3 напоминаний в день — чтобы не стать ещё одним шумом.
    final slots = minutesFromMidnight.take(3).toList();

    for (var i = 0; i < slots.length; i++) {
      final minuteOfDay = slots[i].clamp(0, 23 * 60 + 59);
      final copy = i < _slotMessages.length
          ? _slotMessages[i]
          : _messages[i % _messages.length];

      final scheduled = _nextInstanceOf(minuteOfDay);

      try {
        await _plugin.zonedSchedule(
          i + 100,
          copy[0],
          copy[1],
          scheduled,
          NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId,
              _channelName,
              channelDescription: _channelDesc,
              importance: Importance.defaultImportance,
              priority: Priority.defaultPriority,
              styleInformation: const BigTextStyleInformation(''),
              category: AndroidNotificationCategory.reminder,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } catch (e) {
        if (kDebugMode) debugPrint('scheduleDaily slot $i: $e');
      }
    }
  }

  /// Дополнительное «мягкое» напоминание через N минут (для демо-проверки).
  Future<void> scheduleTestIn({int minutes = 1}) async {
    if (!isSupported || !_ready) return;
    try {
      final when = tz.TZDateTime.now(tz.local).add(Duration(minutes: minutes));
      await _plugin.zonedSchedule(
        999,
        _messages[0][0],
        _messages[0][1],
        when,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: _channelDesc,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('scheduleTest: $e');
    }
  }

  tz.TZDateTime _nextInstanceOf(int minuteOfDay) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      minuteOfDay ~/ 60,
      minuteOfDay % 60,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
