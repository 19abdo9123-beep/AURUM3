import 'dart:convert';

const videoQualities = {'SD': 480, 'HD': 720, 'FHD': 1080, '4K': 2160};
const audioBitrates = ['128 kbps', '192 kbps', '320 kbps'];

class Cfg {
  String folder, mode, quality, bitrate, container, appearance;
  bool openWhenDone;
  Cfg({
    this.folder = '', this.mode = 'video', this.quality = 'FHD', this.bitrate = '192 kbps',
    this.container = 'mp4', this.appearance = 'dark', this.openWhenDone = false,
  });

  Map<String, dynamic> toJson() => {
        'folder': folder, 'mode': mode, 'quality': quality, 'bitrate': bitrate,
        'container': container, 'appearance': appearance, 'openWhenDone': openWhenDone,
      };

  factory Cfg.fromJson(Map<String, dynamic> j, String defaultFolder) {
    final c = Cfg(folder: defaultFolder);
    c.folder = (j['folder'] as String?)?.isNotEmpty == true ? j['folder'] : defaultFolder;
    final mode = j['mode'];
    c.mode = const ['video', 'audio', 'playlist'].contains(mode) ? mode : 'video';
    c.quality = videoQualities.containsKey(j['quality']) ? j['quality'] : 'FHD';
    c.bitrate = audioBitrates.contains(j['bitrate']) ? j['bitrate'] : '192 kbps';
    c.container = const ['mp4', 'mkv'].contains(j['container']) ? j['container'] : 'mp4';
    c.appearance = const ['dark', 'light', 'system'].contains(j['appearance']) ? j['appearance'] : 'dark';
    c.openWhenDone = j['openWhenDone'] == true;
    return c;
  }
}

class HistoryItem {
  final String title, path, kind, label, time;
  final int? size;
  HistoryItem({required this.title, required this.path, required this.kind,
      required this.label, required this.time, this.size});

  Map<String, dynamic> toJson() =>
      {'title': title, 'path': path, 'kind': kind, 'label': label, 'time': time, 'size': size};
  factory HistoryItem.fromJson(Map<String, dynamic> j) => HistoryItem(
      title: j['title'] ?? 'Untitled', path: j['path'] ?? '', kind: j['kind'] ?? 'video',
      label: j['label'] ?? '', time: j['time'] ?? '', size: j['size'] as int?);
}

class Preview {
  final String url, title, uploader;
  final num? duration;
  final bool isPlaylist;
  final int count;
  final String? thumbnail;
  final List<Map<String, dynamic>> formats;
  Preview({required this.url, required this.title, required this.uploader, this.duration,
      required this.isPlaylist, this.count = 0, this.thumbnail, this.formats = const []});

  factory Preview.fromJson(Map<String, dynamic> j) => Preview(
        url: j['url'], title: j['title'] ?? 'Untitled', uploader: j['uploader'] ?? '',
        duration: j['duration'] as num?, isPlaylist: j['isPlaylist'] == true,
        count: (j['count'] as num?)?.toInt() ?? 0, thumbnail: j['thumbnail'] as String?,
        formats: ((j['formats'] as List?) ?? const [])
            .map((e) => Map<String, dynamic>.from(e as Map)).toList(),
      );
}

// ── helpers (ported from main.py) ───────────────────────────────────────────
final _urlRe = RegExp(r'''https?://[^\s'"<>]+''', caseSensitive: false);
final _plRe = RegExp(r'^(?:PL|UU|FL|OL|LL|RD)[A-Za-z0-9_-]{10,}$');
final _bareRe = RegExp(r'^(?:www\.)?[\w-]+(?:\.[\w-]+)+/\S*$', caseSensitive: false);

String? normalizeUrl(String? text) {
  final t = (text ?? '').trim();
  if (t.isEmpty) return null;
  final m = _urlRe.firstMatch(t);
  if (m != null) return m.group(0)!.replaceAll(RegExp(r'[.,)]+$'), '');
  if (_plRe.hasMatch(t)) return 'https://www.youtube.com/playlist?list=$t';
  if (_bareRe.hasMatch(t)) return 'https://$t';
  return null;
}

String fmtBytes(num? n) {
  if (n == null || n == 0) return 'unknown';
  const u = ['B', 'KB', 'MB', 'GB', 'TB'];
  double v = n.toDouble();
  int i = 0;
  while (v >= 1024 && i < u.length - 1) { v /= 1024; i++; }
  return i == 0 ? '${v.toInt()} B' : '${v.toStringAsFixed(1)} ${u[i]}';
}

String fmtDuration(num? sec) {
  if (sec == null || sec == 0) return '';
  final s = sec.toInt();
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, r = s % 60;
  String two(int x) => x.toString().padLeft(2, '0');
  return h > 0 ? '$h:${two(m)}:${two(r)}' : '$m:${two(r)}';
}

String fmtSpeed(num? bps) => (bps == null || bps == 0) ? '' : '${fmtBytes(bps)}/s';

String truncate(String t, int n) => t.length <= n ? t : '${t.substring(0, n - 1).trimRight()}…';

String jsonPretty(Object o) => jsonEncode(o);

// ── size / resolution estimation ────────────────────────────────────────────
bool _has(dynamic c) => c != null && c != 'none';

num? _fmtSize(Map f, num? duration) {
  final size = (f['filesize'] ?? f['filesize_approx']) as num?;
  if (size != null && size > 0) return size;
  final rate = (f['tbr'] ?? f['abr']) as num?;
  if (duration != null && rate != null) return (duration * rate * 1000 / 8).toInt();
  return null;
}

Map? _maxBy(Iterable<Map> it, num Function(Map) key) {
  Map? best;
  for (final f in it) {
    if (best == null || key(f) >= key(best)) best = f;
  }
  return best;
}

/// → (actualHeight, estimatedBytes)
(int?, num?) estimateVideo(List<Map<String, dynamic>> formats, num? duration, int limit) {
  num key(Map f) =>
      ((f['height'] ?? 0) as num) * 1e9 + ((f['fps'] ?? 0) as num) * 1e6 + ((f['tbr'] ?? 0) as num);
  final cand = formats.where((f) => _has(f['vcodec']) && f['height'] != null && (f['height'] as num) <= limit);
  final videoOnly = cand.where((f) => !_has(f['acodec']));
  final muxed = cand.where((f) => _has(f['acodec']));
  final audio = formats.where((f) => _has(f['acodec']) && !_has(f['vcodec']));
  final bestV = _maxBy(videoOnly, key);
  final bestM = _maxBy(muxed, key);
  final bestA = _maxBy(audio, (f) => ((f['abr'] ?? f['tbr'] ?? 0) as num));
  if (bestV != null && (bestM == null || key(bestV) >= key(bestM))) {
    final vs = _fmtSize(bestV, duration);
    final as_ = bestA != null ? _fmtSize(bestA, duration) : 0;
    final total = (vs != null && as_ != null) ? vs + as_ : null;
    return ((bestV['height'] as num).toInt(), total);
  }
  if (bestM != null) return ((bestM['height'] as num).toInt(), _fmtSize(bestM, duration));
  return (null, null);
}

num? estimateAudio(List<Map<String, dynamic>> formats, num? duration, String? bitrateKbps) {
  if (bitrateKbps != null && duration != null) {
    return (duration * int.parse(bitrateKbps) * 1000 / 8).toInt();
  }
  final audio = formats.where((f) => _has(f['acodec']) && !_has(f['vcodec']));
  final best = _maxBy(audio, (f) => ((f['abr'] ?? f['tbr'] ?? 0) as num));
  return best != null ? _fmtSize(best, duration) : null;
}
