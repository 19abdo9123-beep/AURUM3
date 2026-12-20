import 'package:material_ui/material_ui.dart';
import 'package:file_picker/file_picker.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = AppScope.of(context);
    const about = [
      (Icons.tune_rounded, 'Real quality', 'Choose SD, HD, FHD or 4K up to the source resolution.'),
      (Icons.visibility_rounded, 'Size preview', 'See resolution and estimated size before downloading.'),
      (Icons.public_rounded, 'All platforms', 'YouTube, TikTok, Facebook and a thousand more sites.'),
      (Icons.lock_rounded, 'Private by design', 'Everything stays on your phone. No accounts, no tracking.'),
      (Icons.auto_awesome_rounded, 'Smart detection', 'Playlists and formats are recognised the moment you paste.'),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
      children: [
        const PageHeader(title: 'Settings', subtitle: 'Make AURUM look and behave the way you like.'),
        const SectionLabel('APPEARANCE'),
        GlassCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Theme', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Choose light, dark, or follow your system.', style: TextStyle(color: c.muted, fontSize: 12.5)),
            const SizedBox(height: 12),
            PillSegmented<String>(
              value: s.cfg.appearance, onChanged: s.setAppearance,
              options: const [
                SegOption('dark', 'Dark', Icons.dark_mode_rounded),
                SegOption('light', 'Light', Icons.light_mode_rounded),
                SegOption('system', 'System', Icons.smartphone_rounded),
              ],
            ),
          ]),
        ),
        const SectionLabel('DOWNLOADS'),
        GlassCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Download folder', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(s.cfg.folder, style: TextStyle(color: c.muted, fontSize: 12.5)),
            const SizedBox(height: 10),
            SoftButton(label: 'Change', icon: Icons.folder_rounded, onPressed: () async {
              final dir = await FilePicker.platform.getDirectoryPath();
              if (dir != null) s.setFolder(dir);
            }),
            Divider(color: c.border, height: 30),
            const Text('Video container', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('MP4 plays everywhere; MKV handles every codec.', style: TextStyle(color: c.muted, fontSize: 12.5)),
            const SizedBox(height: 12),
            PillSegmented<String>(
              value: s.cfg.container, onChanged: s.setContainer,
              options: const [SegOption('mp4', 'MP4'), SegOption('mkv', 'MKV')],
            ),
            Divider(color: c.border, height: 30),
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Open when finished', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('Play the file right after it downloads.', style: TextStyle(color: c.muted, fontSize: 12.5)),
              ])),
              Switch(value: s.cfg.openWhenDone, onChanged: s.setOpenWhenDone, activeThumbColor: c.accent),
            ]),
          ]),
        ),
        const SectionLabel('ABOUT AURUM'),
        GlassCard(
          child: Column(children: [
            for (final a in about) Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(children: [
                IconBadge(a.$1, size: 42),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(a.$2, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(a.$3, style: TextStyle(color: c.muted, fontSize: 12.5, height: 1.3)),
                ])),
              ]),
            ),
            Divider(color: c.border, height: 26),
            Row(children: [
              Icon(Icons.check_circle_rounded, color: c.success),
              const SizedBox(width: 10),
              const Expanded(child: Text('Free and ad-free — no subscription, no ads.',
                  style: TextStyle(fontWeight: FontWeight.w700))),
            ]),
          ]),
        ),
        const SizedBox(height: 14),
        Center(child: Text(
          'AURUM 3.0.0   •   yt-dlp ${s.ytdlpVersion.isEmpty ? '—' : s.ytdlpVersion}   •   FFmpeg ${s.ffmpegReady ? 'ready' : 'not found'}',
          style: TextStyle(color: c.subtle, fontSize: 12))),
        const SizedBox(height: 18),
        Center(child: SoftButton(label: 'Reset all settings', icon: Icons.restart_alt_rounded, danger: true,
            onPressed: () async {
              if (await confirmDialog(context, 'Reset settings', 'Restore all settings to their defaults?',
                  yes: 'Reset', danger: true)) {
                s.resetSettings();
              }
            })),
      ],
    );
  }
}
