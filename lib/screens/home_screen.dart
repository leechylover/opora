import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'mood_screen.dart';
import 'sos_screen.dart';
import 'task_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  String _greeting() {
    final h = DateTime.now().hour;
    if (h >= 5 && h < 12) return 'Доброе утро';
    if (h >= 12 && h < 18) return 'Добрый день';
    if (h >= 18 && h < 23) return 'Добрый вечер';
    return 'Тихой ночи';
  }

  String _subtitle(AppState state) {
    if (state.todayMood != null) {
      return 'Ты уже отметил настроение сегодня. Спасибо, что заглянул.';
    }
    return 'Как ты сейчас? Выбери одно — этого достаточно.';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final state = context.watch<AppState>();

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Верхняя строка: бренд + настройки
              Row(
                children: [
                  Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: p.sage,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Text(
                    'opora',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                      color: p.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  SoftTap(
                    scale: 0.9,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const SettingsScreen()),
                    ),
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: p.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: p.border),
                      ),
                      child: Icon(Icons.tune_rounded,
                          size: 21, color: p.textSecondary),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // ── Приветствие
              FadeSlideIn(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _greeting(),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: p.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      state.displayName,
                      style: Theme.of(context).textTheme.displayLarge,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _subtitle(state),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 34),

              // ── Три больших действия
              FadeSlideIn(
                delay: const Duration(milliseconds: 80),
                child: BigActionButton(
                  label: 'Отметить настроение',
                  caption: 'Один тап. 5 emoji',
                  icon: Icons.sentiment_satisfied_rounded,
                  tint: p.sageSoft,
                  iconColor: p.sage,
                  highlight: state.todayMood == null,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const MoodScreen()),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              FadeSlideIn(
                delay: const Duration(milliseconds: 150),
                child: BigActionButton(
                  label: 'Разбить задачу',
                  caption: '2–3 шага по 5–10 минут',
                  icon: Icons.checklist_rounded,
                  tint: p.lavenderSoft,
                  iconColor: p.lavender,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TaskScreen()),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              FadeSlideIn(
                delay: const Duration(milliseconds: 220),
                child: BigActionButton(
                  label: 'SOS: успокоить тревогу',
                  caption: 'Дыхание и заземление',
                  icon: Icons.spa_rounded,
                  tint: p.blushSoft,
                  iconColor: p.blush,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SosScreen()),
                  ),
                ),
              ),

              const SizedBox(height: 26),

              // ── Тихая карточка с сегодняшним настроением
              if (state.todayMood != null)
                FadeSlideIn(
                  delay: const Duration(milliseconds: 260),
                  child: _TodayMoodCard(entry: state.todayMood!),
                ),

              if (state.tasks.isNotEmpty) ...[
                const SizedBox(height: 14),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 300),
                  child: _ActiveTaskCard(
                    task: state.tasks.firstWhere(
                      (t) => !t.isComplete,
                      orElse: () => state.tasks.first,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 30),

              Center(
                child: Text(
                  state.streakDays > 0
                      ? '${state.streakDays} ${_plural(state.streakDays)} подряд — мягко и без давления'
                      : 'Всё в порядке. Можно просто быть здесь.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary.withValues(alpha: 0.75),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  String _plural(int n) {
    final mod10 = n % 10;
    final mod100 = n % 100;
    if (mod10 == 1 && mod100 != 11) return 'день';
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) return 'дня';
    return 'дней';
  }
}

class _TodayMoodCard extends StatelessWidget {
  const _TodayMoodCard({required this.entry});

  final MoodEntry entry;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SoftCard(
      color: p.surface,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      child: Row(
        children: [
          Text(entry.emoji, style: const TextStyle(fontSize: 34)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Сегодня · ${entry.label}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                if (entry.note.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    entry.note,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveTaskCard extends StatelessWidget {
  const _ActiveTaskCard({required this.task});

  final BrokenTask task;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final done = task.steps.where((s) => s.done).length;
    return SoftCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const TaskScreen()),
      ),
      child: Row(
        children: [
          Icon(Icons.playlist_add_check_circle_rounded,
              size: 30, color: p.lavender),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.source,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$done из ${task.steps.length} шагов',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: p.textSecondary, size: 22),
        ],
      ),
    );
  }
}
