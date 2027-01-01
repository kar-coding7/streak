import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'package:streak/features/habits/state/habits_controller.dart';
import 'package:url_launcher/url_launcher.dart';

/// Copies a streak summary, then opens the Claude project.
class ClaudeButton extends StatelessWidget {
  const ClaudeButton({super.key});

  Future<String?> _askLink(BuildContext context, String old) {
    var text = old;
    return showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Link proyek Claude'),
        content: TextFormField(
          initialValue: old,
          onChanged: (v) => text = v,
          decoration:
              const InputDecoration(hintText: 'https://claude.ai/project/...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _send(BuildContext context, {bool edit = false}) async {
    final habits = context.read<HabitsController>().habits;
    final box = await Hive.openBox<String>('claude');
    var link = box.get('link') ?? '';
    if (edit || link.isEmpty) {
      if (!context.mounted) return;
      final typed = await _askLink(context, link);
      if (typed == null) return;
      if (!typed.startsWith('https://claude.ai/')) return;
      await box.put('link', link = typed);
      if (edit) return;
    }
    final now = DateTime.now();
    final text = StringBuffer(
        'Data streak saya (${now.day}/${now.month}/${now.year}):\n');
    for (final h in habits) {
      text.writeln('- ${h.name}: streak ${h.currentStreak}, '
          'terbaik ${h.longestStreak}, '
          'hari ini ${h.isCompletedOn(now) ? "selesai" : "belum"}');
    }
    text.write('Tolong evaluasi progres saya.');
    await Clipboard.setData(ClipboardData(text: text.toString()));
    await launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        onLongPress: () => _send(context, edit: true),
        child: FloatingActionButton.extended(
          heroTag: 'claude',
          onPressed: () => _send(context),
          label: const Text('Ke Claude'),
        ),
      );
}
