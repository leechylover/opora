import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/notification_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  String _timeLabel(int minutes) {
    final h = (minutes ~/ 60) % 24;
    final m = minutes % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final state = context.watch<AppState>();

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 34),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ScreenHeader(title: 'Настройки'),
              const SizedBox(height: 28),

              // ── Имя
              _SectionLabel('Имя'),
              SoftCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: SoftTap(
                  onTap: () => _editName(context, state),
                  child: Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Как к тебе обращаться',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: p.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                state.name.isEmpty ? 'Не задано' : state.name,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: p.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Icon(Icons.edit_outlined,
                          size: 19, color: p.textSecondary),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 26),

              // ── Тема
              _SectionLabel('Оформление'),
              SoftCard(
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: [
                    _ThemeOption(
                      label: 'Как в системе',
                      icon: Icons.brightness_auto_rounded,
                      selected: state.themeMode == ThemeMode.system,
                      onTap: () => state.setThemeMode(ThemeMode.system),
                    ),
                    _ThemeOption(
                      label: 'Светлая и тёплая',
                      icon: Icons.light_mode_rounded,
                      selected: state.themeMode == ThemeMode.light,
                      onTap: () => state.setThemeMode(ThemeMode.light),
                    ),
                    _ThemeOption(
                      label: 'Мягкая тёмная',
                      icon: Icons.dark_mode_rounded,
                      selected: state.themeMode == ThemeMode.dark,
                      onTap: () => state.setThemeMode(ThemeMode.dark),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 26),

              // ── Напоминания
              _SectionLabel('Напоминания'),
              SoftCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Мягкие напоминания',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: p.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '2–3 раза в день',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: p.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: state.remindersEnabled,
                            onChanged: (v) async {
                              await state.setRemindersEnabled(v);
                              if (v && context.mounted) {
                                await NotificationService.instance
                                    .requestPermission();
                                await NotificationService.instance
                                    .scheduleDaily(state.reminderMinutes);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    if (state.remindersEnabled) ...[
                      Divider(color: p.border, height: 1),
                      ...List.generate(state.reminderMinutes.length, (i) {
                        return _TimeRow(
                          label: LocalStateLabels.slotLabel(i),
                          time: _timeLabel(state.reminderMinutes[i]),
                          onTap: () => _pickTime(context, state, i),
                        );
                      }),
                      const SizedBox(height: 4),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'Напоминания приходят с телефона, без интернета. '
                  'Текст всегда короткий — чтобы не добавлять шума.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.5,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary.withValues(alpha: 0.85),
                  ),
                ),
              ),

              const SizedBox(height: 26),

              // ── Данные
              _SectionLabel('Твои данные'),
              SoftCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.shield_outlined, size: 18, color: p.sage),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Всё остаётся на этом телефоне',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${state.moods.length} записей настроения · '
                      '${state.tasks.length} разбитых задач',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: p.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SoftTap(
                      onTap: () => _confirmDelete(context, state),
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline_rounded,
                              size: 18, color: p.blush),
                          const SizedBox(width: 10),
                          Text(
                            'Очистить дневник',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: p.blush,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 34),

              Center(
                child: Column(
                  children: [
                    Text(
                      'opora',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2,
                        color: p.textSecondary.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Не заменяет терапию или врача.\nЕсли очень тяжело — обратись за помощью.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.6,
                        fontWeight: FontWeight.w600,
                        color: p.textSecondary.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editName(BuildContext context, AppState state) async {
    final controller = TextEditingController(text: state.name);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final p = ctx.palette;
        return AlertDialog(
          title: const Text('Как тебя зовут?'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 24,
            textCapitalization: TextCapitalization.words,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'Имя или ник',
              counterText: '',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Отмена',
                  style: TextStyle(
                    color: p.textSecondary,
                    fontWeight: FontWeight.w700,
                  )),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, controller.text),
              child: Text('Сохранить',
                  style: TextStyle(
                    color: p.sage,
                    fontWeight: FontWeight.w800,
                  )),
            ),
          ],
        );
      },
    );
    if (result != null) {
      await state.updateName(result);
    }
  }

  Future<void> _pickTime(
      BuildContext context, AppState state, int index) async {
    final current = state.reminderMinutes[index];
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: (current ~/ 60) % 24, minute: current % 60),
      helpText: 'Время напоминания',
      cancelText: 'Отмена',
      confirmText: 'Готово',
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          timePickerTheme: TimePickerThemeData(
            backgroundColor: ctx.palette.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      final list = [...state.reminderMinutes];
      list[index] = picked.hour * 60 + picked.minute;
      await state.setReminderMinutes(list);
    }
  }

  Future<void> _confirmDelete(BuildContext context, AppState state) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final p = ctx.palette;
        return AlertDialog(
          title: const Text('Очистить дневник?'),
          content: const Text(
            'Все записи настроения удалятся. Задачи останутся. '
            'Это нельзя отменить.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Оставить',
                  style: TextStyle(
                    color: p.textSecondary,
                    fontWeight: FontWeight.w700,
                  )),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('Удалить',
                  style: TextStyle(
                    color: p.blush,
                    fontWeight: FontWeight.w800,
                  )),
            ),
          ],
        );
      },
    );
    if (ok == true) {
      for (final entry in state.moods) {
        await state.deleteMood(entry.id);
      }
    }
  }
}

/// Подписи слотов напоминаний (утро/день/вечер).
class LocalStateLabels {
  static String slotLabel(int i) => switch (i) {
        0 => 'Утро',
        1 => 'День',
        2 => 'Вечер',
        _ => 'Ещё',
      };
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.3,
          color: p.textSecondary,
        ),
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SoftTap(
      onTap: onTap,
      scale: 0.98,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          color:
              selected ? p.sageSoft.withValues(alpha: 0.6) : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        child: Row(
          children: [
            Icon(icon, size: 21, color: selected ? p.sage : p.textSecondary),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
            ),
            if (selected)
              Icon(Icons.check_circle_rounded, size: 21, color: p.sage),
          ],
        ),
      ),
    );
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({
    required this.label,
    required this.time,
    required this.onTap,
  });

  final String label;
  final String time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SoftTap(
      onTap: onTap,
      scale: 0.98,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 2),
        child: Row(
          children: [
            Icon(Icons.notifications_none_rounded,
                size: 19, color: p.textSecondary),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: p.surfaceAlt,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                time,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: p.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
