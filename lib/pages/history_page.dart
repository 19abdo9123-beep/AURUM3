import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import '../core.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = AppScope.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
      children: [
        PageHeader(
          title: 'History', subtitle: "Everything you've downloaded with AURUM.",
          trailing: s.history.isEmpty ? null : IconButton(
            icon: Icon(Icons.delete_outline_rounded, color: c.danger),
            onPressed: () async {
              if (await confirmDialog(context, 'Clear history', 'Remove all entries? Files stay on your device.',
                  yes: 'Clear', danger: true)) {
                s.clearHistory();
              }
            },
          ),
        ),
        if (s.history.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 80),
            child: Column(children: [
              Icon(Icons.history_rounded, size: 64, color: c.subtle),
              const SizedBox(height: 12),
              Text('Nothing here yet', style: TextStyle(color: c.muted, fontSize: 16, fontWeight: FontWeight.w600)),
            ]),
          ),
        for (final h in s.history) ...[_Row(item: h, s: s), const SizedBox(height: 10)],
      ],
    );
  }
}

class _Row extends StatelessWidget {
  final HistoryItem item; final AppState s;
  const _Row({required this.item, required this.s});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final exists = File(item.path).existsSync();
    final meta = [item.label, if (item.size != null) fmtBytes(item.size), item.time].where((e) => e.isNotEmpty).join(' • ');
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconBadge(item.kind == 'audio' ? Icons.music_note_rounded : Icons.videocam_rounded),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(truncate(item.title, 70), maxLines: 2, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w700, color: exists ? c.text : c.subtle)),
            const SizedBox(height: 3),
            Text(exists ? meta : '$meta  —  file moved or deleted', style: TextStyle(color: c.muted, fontSize: 12)),
          ])),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          SoftButton(label: 'Play', icon: Icons.play_arrow_rounded,
              onPressed: exists ? () => OpenFilex.open(item.path) : null),
          SoftButton(label: 'Folder', icon: Icons.folder_open_rounded, onPressed: exists ? () async {
            final dir = File(item.path).parent.path;
            await Clipboard.setData(ClipboardData(text: dir));
            final r = await OpenFilex.open(dir, type: 'resource/folder');
            if (r.type != ResultType.done) s.toast('Folder path copied: $dir');
          } : null),
          if (item.kind != 'audio')
            SoftButton(label: 'Fix', icon: Icons.auto_fix_high_rounded,
                onPressed: exists && !s.running ? () => s.fixExisting(item.path) : null),
        ]),
      ]),
    );
  }
}
