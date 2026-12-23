import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/task_breakdown_engine.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class TaskScreen extends StatefulWidget {
  const TaskScreen({super.key});

  @override
  State<TaskScreen> createState() => _TaskScreenState();
}

class _TaskScreenState extends State<TaskScreen> {
  final TextEditingController _input = TextEditingController();
  final FocusNode _focus = FocusNode();
  final _engine = const TaskBreakdownEngine();

  bool _thinking = false;
  BrokenTask? _current;
  String? _error;

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _breakDown() async {
    final text = _input.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Напиши задачу — хотя бы пару слов');
      return;
    }

    _focus.unfocus();
    setState(() {
      _thinking = true;
      _error = null;
      _current = null;
    });

    // Короткая пауза — чтобы переход не был резким.
    await Future.delayed(const Duration(milliseconds: 720));
    if (!mounted) return;

    final steps = _engine.breakdown(text);
    if (steps.isEmpty) {
      setState(() {
        _thinking = false;
        _error = 'Не получилось разбить. Попробуй описать иначе';
      });
      return;
    }

    final task = BrokenTask(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      source: text,
      steps: steps,
      createdAt: DateTime.now(),
    );

    await context.read<AppState>().addTask(task);
    if (!mounted) return;
    setState(() {
      _current = task;
      _thinking = false;
    });
  }

  void _reset() {
    setState(() {
      _current = null;
      _error = null;
      _input.clear();
    });
    Future.delayed(const Duration(milliseconds: 120), () {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final state = context.watch<AppState>();
    final active =
        _current ?? state.tasks.where((t) => !t.isComplete).firstOrNull;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ScreenHeader(
                title: 'Разбить задачу',
                subtitle: 'Большое станет маленьким. Дальше — только шаг №1.',
              ),
              const SizedBox(height: 28),

              if (active == null || _current != null) ...[
                TextField(
                  controller: _input,
                  focusNode: _focus,
                  minLines: 1,
                  maxLines: 3,
                  maxLength: 160,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _breakDown(),
                  style: TextStyle(
                    fontSize: 17,
                    height: 1.4,
                    color: p.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Что кажется огромным?',
                    counterText: '',
                    fillColor: p.surface,
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: p.blush,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                PrimaryButton(
                  label: _thinking ? 'Думаю…' : 'Разбить на шаги',
                  icon: _thinking ? null : Icons.auto_awesome_rounded,
                  onPressed: _thinking ? null : _breakDown,
                  enabled: !_thinking,
                ),
                if (_thinking) ...[
                  const SizedBox(height: 26),
                  const _ThinkingIndicator(),
                ],
              ],

              // ── Результат
              if (_current != null && !_thinking) ...[
                const SizedBox(height: 6),
                FadeSlideIn(
                    child: _TaskCard(task: _current!, showSource: true)),
                const SizedBox(height: 18),
                GhostButton(
                  label: 'Разбить другую задачу',
                  icon: Icons.add_rounded,
                  onPressed: _reset,
                ),
              ],

              // ── Прошлые задачи
              if (_current == null && state.tasks.isNotEmpty) ...[
                const SizedBox(height: 34),
                Text(
                  'Незаконченные',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                ...state.tasks
                    .where((t) => !t.isComplete)
                    .take(6)
                    .map((t) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _TaskCard(task: t),
                        )),
                if (state.tasks.where((t) => !t.isComplete).isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Все шаги пройдены. Это большое дело.',
                      style: TextStyle(
                        fontSize: 15,
                        color: p.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({required this.task, this.showSource = false});

  final BrokenTask task;
  final bool showSource;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final done = task.steps.where((s) => s.done).length;

    return SoftCard(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showSource) ...[
            Text(
              task.source,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                height: 1.3,
                color: p.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${task.steps.length} шага · около ${task.steps.fold<int>(0, (a, s) => a + s.minutes)} минут всего',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: p.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
          ],
          ...List.generate(task.steps.length, (i) {
            final step = task.steps[i];
            return Padding(
              padding:
                  EdgeInsets.only(bottom: i == task.steps.length - 1 ? 0 : 12),
              child: _StepRow(
                index: i,
                step: step,
                onToggle: () => context.read<AppState>().toggleStep(task.id, i),
              ),
            );
          }),
          if (!showSource) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: task.steps.isEmpty ? 0 : done / task.steps.length,
                minHeight: 6,
                backgroundColor: p.surfaceAlt,
                valueColor: AlwaysStoppedAnimation(p.sage),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.index,
    required this.step,
    required this.onToggle,
  });

  final int index;
  final MicroStep step;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SoftTap(
      onTap: onToggle,
      scale: 0.98,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        decoration: BoxDecoration(
          color: step.done ? p.sageSoft.withValues(alpha: 0.55) : p.background,
          borderRadius: BorderRadius.circular(AppRadius.chip),
          border: Border.all(
            color: step.done ? p.sage.withValues(alpha: 0.35) : p.border,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: step.done ? p.sage : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: step.done ? p.sage : p.border,
                  width: 1.8,
                ),
              ),
              child: step.done
                  ? Icon(Icons.check_rounded, size: 18, color: p.surface)
                  : Center(
                      child: Text(
                        '${index + 1}',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: p.textSecondary,
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.title,
                    style: TextStyle(
                      fontSize: 15.5,
                      height: 1.38,
                      fontWeight: FontWeight.w600,
                      color: step.done ? p.textSecondary : p.textPrimary,
                      decoration: step.done ? TextDecoration.lineThrough : null,
                      decorationColor: p.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Icon(Icons.schedule_rounded,
                          size: 13, color: p.textSecondary),
                      const SizedBox(width: 5),
                      Text(
                        '${step.minutes} мин',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThinkingIndicator extends StatefulWidget {
  const _ThinkingIndicator();

  @override
  State<_ThinkingIndicator> createState() => _ThinkingIndicatorState();
}

class _ThinkingIndicatorState extends State<_ThinkingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Center(
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (context, child) => Transform.scale(
              scale: 1 + 0.12 * Curves.easeInOut.transform(_c.value),
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: p.lavenderSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.auto_awesome_rounded,
                    size: 25, color: p.lavender),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Делю на маленькие шаги…',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: p.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
