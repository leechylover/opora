import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// SOS: помощь при тревоге. Работает без интернета —
/// всё внутри приложения, никаких запросов.
class SosScreen extends StatefulWidget {
  const SosScreen({super.key});

  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen>
    with SingleTickerProviderStateMixin {
  int _tab = 0;

  // Фазы дыхания 4-4-4-4 (box breathing).
  static const _phases = [
    ('Вдох', 4, 'Наполняй живот воздухом'),
    ('Задержка', 4, 'Мягко, без напряжения'),
    ('Выдох', 4, 'Отпускай медленно'),
    ('Пауза', 4, 'Пусто и спокойно'),
  ];

  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  );

  bool _running = false;
  int _phase = 0;
  int _cycles = 0;
  Timer? _ticker;
  int _phaseLeft = 4;

  @override
  void initState() {
    super.initState();
    _breath.addListener(_onTick);
  }

  void _onTick() {
    // 16 секунд / 4 фазы = 4 секунды на фазу.
    final totalPhase = (_breath.value * 4).floor().clamp(0, 3);
    if (totalPhase != _phase) {
      setState(() {
        _phase = totalPhase;
        _phaseLeft = 4;
      });
    }
  }

  void _startStop() {
    if (_running) {
      _stop();
    } else {
      context.read<AppState>().registerSosSession();
      setState(() {
        _running = true;
        _phase = 0;
        _cycles = 0;
        _phaseLeft = 4;
      });
      _breath.repeat();
      _ticker?.cancel();
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {
          _phaseLeft--;
          if (_phaseLeft <= 0) {
            _phaseLeft = 4;
            if (_phase == 3) _cycles++;
          }
        });
      });
    }
  }

  void _stop() {
    _breath.stop();
    _breath.value = 0;
    _ticker?.cancel();
    setState(() {
      _running = false;
      _phase = 0;
      _phaseLeft = 4;
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _breath.removeListener(_onTick);
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SoftTap(
                    scale: 0.9,
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: p.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: p.border),
                      ),
                      child: Icon(Icons.close_rounded,
                          color: p.textPrimary, size: 23),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'работает без интернета',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: p.textSecondary.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.wifi_off_rounded,
                      size: 15, color: p.textSecondary.withValues(alpha: 0.8)),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                'Ты в безопасности',
                style: Theme.of(context).textTheme.displayMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'Это пройдёт. Давай подышим вместе.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 22),
              _Tabs(
                index: _tab,
                onChanged: (i) {
                  setState(() => _tab = i);
                  if (_tab != 0) _stop();
                },
              ),
              const SizedBox(height: 22),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  child: switch (_tab) {
                    0 => _BreathingTab(
                        key: const ValueKey('breath'),
                        running: _running,
                        phaseIndex: _phase,
                        phaseLeft: _phaseLeft,
                        cycles: _cycles,
                        animation: _breath,
                        phases: _phases,
                        onStartStop: _startStop,
                      ),
                    1 => const _GroundingTab(key: ValueKey('ground')),
                    _ => const _FactsTab(key: ValueKey('facts')),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  static const _labels = ['Дыхание', 'Заземление', 'Факты'];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        children: List.generate(_labels.length, (i) {
          final selected = index == i;
          return Expanded(
            child: SoftTap(
              onTap: () => onChanged(i),
              scale: 0.96,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(vertical: 13),
                decoration: BoxDecoration(
                  color: selected ? p.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: p.shadow,
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          )
                        ]
                      : null,
                ),
                child: Text(
                  _labels[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? p.textPrimary : p.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ─────────────────────────── Дыхание ───────────────────────────

class _BreathingTab extends StatelessWidget {
  const _BreathingTab({
    super.key,
    required this.running,
    required this.phaseIndex,
    required this.phaseLeft,
    required this.cycles,
    required this.animation,
    required this.phases,
    required this.onStartStop,
  });

  final bool running;
  final int phaseIndex;
  final int phaseLeft;
  final int cycles;
  final Animation<double> animation;
  final List<(String, int, String)> phases;
  final VoidCallback onStartStop;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final phase = phases[phaseIndex];

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          const SizedBox(height: 8),
          // Круг дыхания
          SizedBox(
            height: 240,
            width: 240,
            child: AnimatedBuilder(
              animation: animation,
              builder: (context, child) {
                // 0→1→0 по всему циклу, но с учётом фаз:
                // вдох растёт, задержка держит, выдох сжимает, пауза мала.
                final v = animation.value;
                double scale;
                if (v < 0.25) {
                  scale = 0.62 + 0.38 * Curves.easeInOut.transform(v / 0.25);
                } else if (v < 0.5) {
                  scale = 1.0;
                } else if (v < 0.75) {
                  scale =
                      1.0 - 0.38 * Curves.easeInOut.transform((v - 0.5) / 0.25);
                } else {
                  scale = 0.62;
                }
                if (!running) scale = 0.72;

                return Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Мягкий ореол
                      Transform.scale(
                        scale: scale * 1.22,
                        child: Container(
                          width: 190,
                          height: 190,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: p.sageSoft.withValues(alpha: 0.55),
                          ),
                        ),
                      ),
                      Transform.scale(
                        scale: scale,
                        child: Container(
                          width: 190,
                          height: 190,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: p.sage.withValues(alpha: 0.18),
                            border: Border.all(
                              color: p.sage.withValues(alpha: 0.45),
                              width: 1.6,
                            ),
                          ),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            running ? phase.$1 : 'Готов?',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            running ? '$phaseLeft' : '4 · 4 · 4 · 4',
                            style: TextStyle(
                              fontSize: running ? 40 : 17,
                              fontWeight:
                                  running ? FontWeight.w800 : FontWeight.w700,
                              height: 1.1,
                              color: running ? p.sage : p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 10),

          Text(
            running ? phase.$3 : 'Квадратное дыхание: 4 секунды на каждую фазу',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              height: 1.45,
              color: p.textSecondary,
            ),
          ),

          if (running && cycles > 0) ...[
            const SizedBox(height: 10),
            Text(
              'Циклов: $cycles',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: p.sage,
              ),
            ),
          ],

          const SizedBox(height: 26),

          PrimaryButton(
            label: running ? 'Закончить' : 'Начать дыхание',
            icon: running ? Icons.pause_rounded : Icons.play_arrow_rounded,
            onPressed: onStartStop,
            color: running ? p.surfaceAlt : p.textPrimary,
            textColor: running ? p.textPrimary : p.background,
          ),

          const SizedBox(height: 22),

          Text(
            'Если дыхание неприятно — просто остановись.\nТы уже делаешь достаточно.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.6,
              fontWeight: FontWeight.w600,
              color: p.textSecondary.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ─────────────────────────── Заземление ───────────────────────────

class _GroundingTab extends StatefulWidget {
  const _GroundingTab({super.key});

  @override
  State<_GroundingTab> createState() => _GroundingTabState();
}

class _GroundingTabState extends State<_GroundingTab> {
  int _step = 0;

  static const _items = [
    (5, 'вещей', 'которые видишь', Icons.visibility_outlined),
    (4, 'вещи', 'которые можешь потрогать', Icons.pan_tool_outlined),
    (3, 'звука', 'которые слышишь', Icons.hearing_outlined),
    (2, 'запаха', 'которые чувствуешь', Icons.air_outlined),
    (
      1,
      'вещь',
      'которую можешь попробовать на вкус',
      Icons.local_cafe_outlined
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final item = _items[_step];
    final done = _step >= _items.length;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          const SizedBox(height: 4),
          Text(
            '5-4-3-2-1',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              letterSpacing: 2.2,
              color: p.textSecondary,
            ),
          ),
          const SizedBox(height: 26),
          if (!done) ...[
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Column(
                key: ValueKey(_step),
                children: [
                  Container(
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      color: p.skySoft,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(item.$4, size: 42, color: p.lavender),
                  ),
                  const SizedBox(height: 26),
                  Text(
                    '${item.$1}',
                    style: TextStyle(
                      fontSize: 68,
                      fontWeight: FontWeight.w800,
                      height: 1,
                      letterSpacing: -2,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.$2,
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.$3,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            PrimaryButton(
              label: _step == _items.length - 1 ? 'Готово' : 'Дальше',
              icon: Icons.arrow_forward_rounded,
              onPressed: () => setState(() => _step++),
            ),
            const SizedBox(height: 12),
            GhostButton(
              label: 'Вернуться в начало',
              onPressed: () => setState(() => _step = 0),
            ),
          ] else ...[
            Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                color: p.sageSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.done_all_rounded, size: 42, color: p.sage),
            ),
            const SizedBox(height: 26),
            Text(
              'Ты здесь',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: p.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Ты вернул себя в комнату. Это работает.\nМожно повторить ещё раз, если нужно.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15.5,
                height: 1.55,
                color: p.textSecondary,
              ),
            ),
            const SizedBox(height: 32),
            GhostButton(
              label: 'Пройти снова',
              icon: Icons.refresh_rounded,
              onPressed: () => setState(() => _step = 0),
            ),
          ],
          const SizedBox(height: 26),
        ],
      ),
    );
  }
}

// ─────────────────────────── Факты ───────────────────────────

class _FactsTab extends StatelessWidget {
  const _FactsTab({super.key});

  static const _facts = [
    (
      'Тревога не опасна сама по себе',
      'Это просто адреналин и кортизол. Пик проходит за 10–20 минут, даже если ничего не делать.'
    ),
    (
      'Мозг врёт о вероятностях',
      'При тревоге мозг переоценивает риск и недооценивает твою способность справиться. Это не интуиция — это симптом.'
    ),
    (
      'Ты уже переживал это раньше',
      'Каждый прошлый раз заканчивался. Ни один ещё не длился вечно.'
    ),
    (
      'Выдох длиннее вдоха — это ключ',
      'Долгий выдох включает парасимпатическую систему. Физиология, а не сила воли.'
    ),
    (
      'ADHD-мозг ищет стимуляции',
      'Тревога иногда «громче» от скуки. Иногда помогает просто сменить обстановку на 5 минут.'
    ),
    (
      'Не надо «успокаиваться»',
      'Достаточно перестать бороться. Разрешить тревоге быть — уже снижает её.'
    ),
    (
      'Тело первым выходит из тревоги',
      'Холодная вода на запястья, тёплые носки, тяжёлое одеяло. Через тело быстрее, чем через мысли.'
    ),
    (
      'Одна маленькая задача лучше плана',
      'СДВГ-мозг перегружается от «надо всё». Один шаг на 5 минут — реально выполнимо.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 30),
      itemCount: _facts.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final fact = _facts[i];
        return SoftCard(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    margin: const EdgeInsets.only(top: 2, right: 12),
                    decoration: BoxDecoration(
                      color: p.sageSoft,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(Icons.check_rounded, size: 15, color: p.sage),
                  ),
                  Expanded(
                    child: Text(
                      fact.$1,
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Padding(
                padding: const EdgeInsets.only(left: 38),
                child: Text(
                  fact.$2,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    fontWeight: FontWeight.w400,
                    color: p.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
