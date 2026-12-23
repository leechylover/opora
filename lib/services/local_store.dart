import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

/// Локальное хранилище Opora. Ничего не уходит в сеть —
/// всё остаётся на телефоне пользователя.
class LocalStore {
  LocalStore(this._prefs);

  final SharedPreferences _prefs;

  static Future<LocalStore> open() async {
    final prefs = await SharedPreferences.getInstance();
    return LocalStore(prefs);
  }

  static const _kName = 'opora.user_name';
  static const _kOnboarded = 'opora.onboarded';
  static const _kMoods = 'opora.mood_entries';
  static const _kTasks = 'opora.broken_tasks';
  static const _kTheme = 'opora.theme_mode';
  static const _kRemindersOn = 'opora.reminders_enabled';
  static const _kReminderTimes = 'opora.reminder_times';
  static const _kSosCount = 'opora.sos_sessions';

  // ---------- Профиль ----------
  String? get userName => _prefs.getString(_kName);

  Future<void> setUserName(String name) =>
      _prefs.setString(_kName, name.trim());

  bool get isOnboarded => _prefs.getBool(_kOnboarded) ?? false;

  Future<void> completeOnboarding() => _prefs.setBool(_kOnboarded, true);

  // ---------- Тема ----------
  /// 'system' | 'light' | 'dark'
  String get themeMode => _prefs.getString(_kTheme) ?? 'system';

  Future<void> setThemeMode(String mode) => _prefs.setString(_kTheme, mode);

  // ---------- Настроение ----------
  List<MoodEntry> loadMoods() {
    final raw = _prefs.getString(_kMoods);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      final entries = list
          .whereType<Map>()
          .map((e) => MoodEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      entries.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return entries;
    } catch (_) {
      return [];
    }
  }

  Future<void> saveMoods(List<MoodEntry> entries) async {
    final raw = jsonEncode(entries.map((e) => e.toJson()).toList());
    await _prefs.setString(_kMoods, raw);
  }

  // ---------- Задачи ----------
  List<BrokenTask> loadTasks() {
    final raw = _prefs.getString(_kTasks);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      final tasks = list
          .whereType<Map>()
          .map((e) => BrokenTask.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      tasks.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return tasks;
    } catch (_) {
      return [];
    }
  }

  Future<void> saveTasks(List<BrokenTask> tasks) async {
    final raw = jsonEncode(tasks.map((e) => e.toJson()).toList());
    await _prefs.setString(_kTasks, raw);
  }

  // ---------- Напоминания ----------
  bool get remindersEnabled => _prefs.getBool(_kRemindersOn) ?? true;

  Future<void> setRemindersEnabled(bool value) =>
      _prefs.setBool(_kRemindersOn, value);

  /// Время напоминаний в минутах от полуночи. По умолчанию 3 раза в день.
  List<int> get reminderMinutes {
    final raw = _prefs.getString(_kReminderTimes);
    if (raw == null || raw.isEmpty) return defaultReminderMinutes;
    try {
      final list = (jsonDecode(raw) as List)
          .whereType<num>()
          .map((e) => e.toInt())
          .toList();
      return list.isEmpty ? defaultReminderMinutes : list;
    } catch (_) {
      return defaultReminderMinutes;
    }
  }

  Future<void> setReminderMinutes(List<int> minutes) => _prefs.setString(
        _kReminderTimes,
        jsonEncode(minutes..sort()),
      );

  static const List<int> defaultReminderMinutes = [10 * 60, 15 * 60, 20 * 60];

  static const List<String> reminderLabels = ['Утро', 'День', 'Вечер'];

  // ---------- SOS ----------
  int get sosSessions => _prefs.getInt(_kSosCount) ?? 0;

  Future<void> incrementSosSessions() =>
      _prefs.setInt(_kSosCount, sosSessions + 1);
}
