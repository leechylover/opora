import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'mood_history_screen.dart';

class MoodScreen extends StatefulWidget {
  const MoodScreen({super.key});

  @override
  State<MoodScreen> createState() => _MoodScreenState();
}

class _MoodScreenState extends State<MoodScreen> {
  int? _selected;
  final TextEditingController _note = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_selected == null || _saving) return;
    setState(() => _saving = true);

    await context.read<AppState>().addMood(
          moodIndex: _selected!,
          note: _note.text,
        );

    if (!mounted) return;
    // Короткое тёплое подтверждение и возврат домой.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(milliseconds: 2100),
        content: const Text('Записано. Спасибо, что заметил себя.'),
        margin: const EdgeInsets.all(18),
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ScreenHeader(
                title: 'Как ты сейчас?',
                subtitle: 'Выбери одно лицо. Без объяснений.',
                trailing: _HistoryButton(),
              ),
              const SizedBox(height: 32),

              // ── 5 больших emoji
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(5, (i) {
                  return _MoodFace(
                    index: i,
                    selected: _selected == i,
                    onTap: () => setState(() => _selected = i),
                  );
                }),
              ),

              const SizedBox(height: 18),

              // ── Подпись выбранного настроения
              Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Text(
                    _selected == null
                        ? 'Нажми на любое'
                        : MoodEntry.labels[_selected!],
                    key: ValueKey(_selected),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color:
                          _selected == null ? p.textSecondary : p.textPrimary,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 34),

              // ── Поле «что случилось» (необязательное)
              Row(
                children: [
                  Text(
                    'Что случилось?',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'необязательно',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _note,
                minLines: 2,
                maxLines: 5,
                maxLength: 280,
                textCapitalization: TextCapitalization.sentences,
                style: TextStyle(
                  fontSize: 16.5,
                  height: 1.45,
                  color: p.textPrimary,
                  fontWeight: FontWeight.w400,
                ),
                decoration: InputDecoration(
                  hintText: 'Пара слов для себя…',
                  counterText: '',
                  fillColor: p.surface,
                ),
              ),

              const SizedBox(height: 28),

              PrimaryButton(
                label: _saving ? 'Сохраняю…' : 'Сохранить',
                icon: Icons.check_rounded,
                enabled: _selected != null && !_saving,
                color: _selected == null ? p.surfaceAlt : p.textPrimary,
                onPressed: _selected == null ? null : _save,
              ),

              const SizedBox(height: 14),
              Center(
                child: Text(
                  'Записывается только на этом телефоне',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary.withValues(alpha: 0.8),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryButton extends StatelessWidget {
  const _HistoryButton();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SoftTap(
      scale: 0.9,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const MoodHistoryScreen()),
      ),
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: p.surface,
          shape: BoxShape.circle,
          border: Border.all(color: p.border),
        ),
        child: Icon(Icons.calendar_today_rounded,
            size: 19, color: p.textSecondary),
      ),
    );
  }
}

class _MoodFace extends StatelessWidget {
  const _MoodFace({
    required this.index,
    required this.selected,
    required this.onTap,
  });

  final int index;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tints = [
      p.blushSoft,
      p.blushSoft,
      p.skySoft,
      p.sageSoft,
      p.lavenderSoft
    ];

    return SoftTap(
      onTap: onTap,
      scale: 0.9,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
        width: 64,
        height: 84,
        decoration: BoxDecoration(
          color: selected ? tints[index] : Colors.transparent,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: selected ? p.textPrimary.withValues(alpha: 0.22) : p.border,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Center(
          child: AnimatedScale(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutBack,
            scale: selected ? 1.12 : 1,
            child: Opacity(
              opacity: selected ? 1 : 0.82,
              child: Text(
                MoodEntry.emojis[index],
                style: const TextStyle(fontSize: 34),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
