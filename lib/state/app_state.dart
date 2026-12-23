import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/local_store.dart';
import '../services/notification_service.dart';

/// Единое состояние приложения. Достаточно просто для СДВГ:
/// один контроллер, никаких глубоких деревьев.
class AppState extends ChangeNotifier {
  AppState(this._store);

  final LocalStore _store;

  // ---------- Профиль ----------
  String _name = '';
  String get name => _name;

  bool _onboarded = false;
  bool get onboarded => _onboarded;

  // ---------- Тема ----------
  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  // ---------- Данные ----------
  List<MoodEntry> _moods = [];
  List<MoodEntry> get moods => List.unmodifiable(_moods);

  List<BrokenTask> _tasks = [];
  List<BrokenTask> get tasks => List.unmodifiable(_tasks);

  // ---------- Напоминания ----------
  bool _remindersEnabled = true;
  bool get remindersEnabled => _remindersEnabled;

  List<int> _reminderMinutes = LocalStore.defaultReminderMinutes;
  List<int> get reminderMinutes => List.unmodifiable(_reminderMinutes);

  int _sosSessions = 0;
  int get sosSessions => _sosSessions;

  static Future<AppState> load() async {
    final store = await LocalStore.open();
    final state = AppState(store);
    state._hydrate();
    return state;
  }

  void _hydrate() {
    _name = _store.userName ?? '';
    _onboarded = _store.isOnboarded;
    _themeMode = switch (_store.themeMode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    _moods = _store.loadMoods();
    _tasks = _store.loadTasks();
    _remindersEnabled = _store.remindersEnabled;
    _reminderMinutes = _store.reminderMinutes;
    _sosSessions = _store.sosSessions;
  }

  /// Имя для приветствия — с большой буквы.
  String get displayName {
    if (_name.isEmpty) return 'друг';
    return _name[0].toUpperCase() + _name.substring(1);
  }

  /// Запись настроения за сегодня (последняя).
  MoodEntry? get todayMood {
    final now = DateTime.now();
    for (final entry in _moods) {
      final d = entry.timestamp;
      if (d.year == now.year && d.month == now.month && d.day == now.day) {
        return entry;
      }
    }
    return null;
  }

  /// Сколько дней подряд есть записи — мягкая метрика, без давления.
  int get streakDays {
    if (_moods.isEmpty) return 0;
    final days = <String>{};
    for (final e in _moods) {
      days.add('${e.timestamp.year}-${e.timestamp.month}-${e.timestamp.day}');
    }
    var streak = 0;
    var cursor = DateTime.now();
    // Сегодня может быть ещё не отмечено — начинаем с сегодня или вчера.
    if (!days.contains(_key(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!days.contains(_key(cursor))) return 0;
    }
    while (days.contains(_key(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  String _key(DateTime d) => '${d.year}-${d.month}-${d.day}';

  // ---------- Действия ----------
  Future<void> completeOnboarding(String name) async {
    _name = name.trim();
    _onboarded = true;
    await _store.setUserName(_name);
    await _store.completeOnboarding();
    notifyListeners();

    if (_remindersEnabled) {
      await NotificationService.instance.requestPermission();
      await NotificationService.instance.scheduleDaily(_reminderMinutes);
    }
  }

  Future<void> updateName(String name) async {
    _name = name.trim();
    await _store.setUserName(_name);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final raw = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _store.setThemeMode(raw);
    notifyListeners();
  }

  Future<MoodEntry> addMood({required int moodIndex, String note = ''}) async {
    final entry = MoodEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      moodIndex: moodIndex,
      timestamp: DateTime.now(),
      note: note.trim(),
    );
    _moods = [entry, ..._moods];
    await _store.saveMoods(_moods);
    notifyListeners();
    return entry;
  }

  Future<void> deleteMood(String id) async {
    _moods = _moods.where((e) => e.id != id).toList();
    await _store.saveMoods(_moods);
    notifyListeners();
  }

  Future<void> addTask(BrokenTask task) async {
    _tasks = [task, ..._tasks];
    await _store.saveTasks(_tasks);
    notifyListeners();
  }

  Future<void> toggleStep(String taskId, int stepIndex) async {
    _tasks = _tasks.map((t) {
      if (t.id != taskId) return t;
      final steps = [...t.steps];
      if (stepIndex < 0 || stepIndex >= steps.length) return t;
      steps[stepIndex] =
          steps[stepIndex].copyWith(done: !steps[stepIndex].done);
      return t.copyWith(steps: steps);
    }).toList();
    await _store.saveTasks(_tasks);
    notifyListeners();
  }

  Future<void> deleteTask(String id) async {
    _tasks = _tasks.where((t) => t.id != id).toList();
    await _store.saveTasks(_tasks);
    notifyListeners();
  }

  Future<void> setRemindersEnabled(bool enabled) async {
    _remindersEnabled = enabled;
    await _store.setRemindersEnabled(enabled);
    notifyListeners();
    if (!enabled) {
      await NotificationService.instance.cancelAll();
    } else {
      await NotificationService.instance.requestPermission();
      await NotificationService.instance.scheduleDaily(_reminderMinutes);
    }
  }

  Future<void> setReminderMinutes(List<int> minutes) async {
    _reminderMinutes = [...minutes]..sort();
    await _store.setReminderMinutes(_reminderMinutes);
    notifyListeners();
    if (_remindersEnabled) {
      await NotificationService.instance.scheduleDaily(_reminderMinutes);
    }
  }

  Future<void> registerSosSession() async {
    _sosSessions++;
    await _store.incrementSosSessions();
    notifyListeners();
  }
}
