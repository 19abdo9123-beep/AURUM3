import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import '../core.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

class DownloadPage extends StatefulWidget {
  const DownloadPage({super.key});
  @override
  State<DownloadPage> createState() => _DownloadPageState();
}

class _DownloadPageState extends State<DownloadPage> {
  final _url = TextEditingController();
  final _from = TextEditingController(text: '1');
  final _to = TextEditingController(text: '10');

  @override
  void dispose() { _url.dispose(); _from.dispose(); _to.dispose(); super.dispose(); }

  Future<void> _paste(AppState s) async {
    final t = (await Clipboard.getData('text/plain'))?.text?.trim() ?? '';
    if (t.isEmpty) { s.toast('The clipboard is empty.', StatusKind.warn); return; }
    _url.text = t;
    s.onUrlChanged(t);
    setState(() {});
    s.toast('Link pasted.', StatusKind.ok);
  }

  Future<void> _fixFile(AppState s) async {
    final r = await FilePicker.platform.pickFiles(type: FileType.video);
    final p = r?.files.single.path;
    if (p != null) s.fixExisting(p);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = AppScope.of(context);
    final p = s.preview;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
      children: [
        const PageHeader(title: 'Download', subtitle: 'Video, audio or a whole playlist.'),
        if (!s.ffmpegReady)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: GlassCard(
              child: Row(children: [
                Icon(Icons.warning_amber_rounded, color: c.warn),
                const SizedBox(width: 12),
                Expanded(child: Text(
                  'FFmpeg is not bundled in this build — merging video+audio and MP3 conversion are limited.',
                  style: TextStyle(color: c.muted, fontSize: 13, height: 1.35))),
              ]),
            ),
          ),

        // URL field
        Container(
          decoration: BoxDecoration(
            color: c.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: c.border)),
          padding: const EdgeInsets.only(left: 14, right: 4),
          child: Row(children: [
            Icon(Icons.link_rounded, color: c.subtle),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _url,
                onChanged: (t) { s.onUrlChanged(t); setState(() {}); },
                keyboardType: TextInputType.url,
                style: const TextStyle(fontSize: 15),
                decoration: InputDecoration(
                    border: InputBorder.none, hintText: 'Paste a video or playlist link',
                    hintStyle: TextStyle(color: c.subtle)),
              ),
            ),
            if (_url.text.isNotEmpty)
              IconButton(icon: Icon(Icons.close_rounded, color: c.subtle),
                  onPressed: () { _url.clear(); s.clearUrl(); setState(() {}); })
            else
              TextButton.icon(
                onPressed: () => _paste(s),
                icon: Icon(Icons.content_paste_rounded, size: 18, color: c.accent),
                label: Text('Paste', style: TextStyle(color: c.accent, fontWeight: FontWeight.w700)),
              ),
          ]),
        ),
        const SizedBox(height: 14),

        // Preview card
        GlassCard(
          padding: const EdgeInsets.all(12),
          highlight: p != null,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 128, height: 72,
                child: p?.thumbnail != null
                    ? Image.network(p!.thumbnail!, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _thumbPlaceholder(c))
                    : _thumbPlaceholder(c),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  s.analyzing ? 'Analyzing link…'
                      : s.previewError != null ? "Couldn't read this link"
                      : p != null ? truncate(p.title, 80) : 'No link yet',
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                ),
                const SizedBox(height: 4),
                Text(
                  s.analyzing ? 'Reading title, resolutions and size.'
                      : s.previewError ?? (p != null
                          ? [p.uploader, if (p.isPlaylist) '${p.count} videos' else fmtDuration(p.duration)]
                              .where((e) => e.isNotEmpty).join(' • ')
                          : 'Paste a link to see the title, resolution and estimated size.'),
                  style: TextStyle(color: s.previewError != null ? c.danger : c.muted, fontSize: 12.5, height: 1.3),
                ),
                if (s.analyzing) ...[
                  const SizedBox(height: 8),
                  ClipRRect(borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(minHeight: 3, color: c.accent, backgroundColor: c.surfaceAlt)),
                ],
                if (p != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: c.accent.withValues(alpha: .15), borderRadius: BorderRadius.circular(10)),
                    child: Text(s.estimateText,
                        style: TextStyle(color: c.accent, fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ],
              ]),
            ),
          ]),
        ),

        const SectionLabel('MODE'),
        PillSegmented<String>(
          value: s.cfg.mode, onChanged: s.setMode,
          options: const [
            SegOption('video', 'Video', Icons.videocam_rounded),
            SegOption('audio', 'Audio', Icons.music_note_rounded),
            SegOption('playlist', 'Playlist', Icons.queue_music_rounded),
          ],
        ),

        SectionLabel(s.audioOnly ? (s.ffmpegReady ? 'AUDIO QUALITY (MP3)' : 'AUDIO QUALITY') : 'VIDEO QUALITY'),
        if (s.audioOnly)
          PillSegmented<String>(
            value: s.cfg.bitrate, onChanged: s.setBitrate,
            options: [for (final b in audioBitrates) SegOption(b, b)],
          )
        else
          PillSegmented<String>(
            value: s.cfg.quality, onChanged: s.setQuality,
            options: [for (final q in videoQualities.keys) SegOption(q, q)],
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Text(
            s.audioOnly
                ? (s.ffmpegReady ? 'Converted to MP3 with FFmpeg.' : 'FFmpeg not found — original audio format is kept.')
                : 'SD ≤ 480p · HD ≤ 720p · FHD ≤ 1080p · 4K ≤ 2160p\nThe best available resolution is used — never upscaled.',
            style: TextStyle(color: c.subtle, fontSize: 12, height: 1.4),
          ),
        ),

        if (s.cfg.mode == 'playlist') ...[
          const SectionLabel('PLAYLIST'),
          GlassCard(
            child: Column(children: [
              _switchRow(c, 'Audio only (MP3)', s.plAudio, s.setPlAudio),
              Divider(color: c.border, height: 20),
              _switchRow(c, 'Download only a range', s.rangeOn, s.setRangeOn),
              if (s.rangeOn) ...[
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: _num(c, _from, 'From')),
                  const SizedBox(width: 12),
                  Expanded(child: _num(c, _to, 'To')),
                ]),
              ],
            ]),
          ),
        ],

        const SizedBox(height: 22),
        s.running
            ? GradientButton(label: 'Stop', icon: Icons.stop_rounded, danger: true, onPressed: s.stop)
            : GradientButton(label: 'Start download', icon: Icons.download_rounded,
                onPressed: () => s.start(_from.text, _to.text)),

        if (s.running || s.status.isNotEmpty) ...[
          const SizedBox(height: 18),
          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              GradientProgress(value: s.progress, kind: s.barKind),
              const SizedBox(height: 12),
              Row(children: [
                if (s.statusKind == StatusKind.busy)
                  const Padding(
                    padding: EdgeInsets.only(right: 10),
                    child: SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                  ),
                Expanded(child: Text(s.status,
                    style: TextStyle(color: statusColor(context, s.statusKind), fontWeight: FontWeight.w600, fontSize: 13.5))),
              ]),
              if (s.stats.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(s.stats, style: TextStyle(color: c.muted, fontSize: 12.5)),
              ],
            ]),
          ),
        ],

        const SizedBox(height: 16),
        Center(child: SoftButton(label: "Fix a video that won't play", icon: Icons.auto_fix_high_rounded,
            onPressed: s.running ? null : () => _fixFile(s))),
      ],
    );
  }

  Widget _thumbPlaceholder(AurumColors c) => Container(
      color: c.surfaceAlt, child: Icon(Icons.play_circle_outline_rounded, color: c.subtle, size: 34));

  Widget _switchRow(AurumColors c, String label, bool v, ValueChanged<bool> on) => Row(children: [
        Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
        Switch(value: v, onChanged: on, activeThumbColor: c.accent),
      ]);

  Widget _num(AurumColors c, TextEditingController ctl, String label) => TextField(
        controller: ctl, keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          labelText: label, filled: true, fillColor: c.surfaceAlt,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        ),
      );
}
