import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:open_filex/open_filex.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core.dart';
import 'engine.dart';

enum StatusKind { info, busy, ok, warn, error }
enum BarKind { accent, success, danger }

class ToastMsg {
  final String text;
  final StatusKind kind;
  ToastMsg(this.text, this.kind);
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);
  static AppState of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

class AppState extends ChangeNotifier {
  final Engine engine = Engine();
  late SharedPreferences _prefs;
  final _toasts = StreamController<ToastMsg>.broadcast();
  Stream<ToastMsg> get toasts => _toasts.stream;

  bool ready = false;
  bool ffmpegReady = false;
  String ytdlpVersion = '';
  Cfg cfg = Cfg();
  List<HistoryItem> history = [];

  // preview
  String urlText = '';
  Preview? preview;
  bool analyzing = false;
  String? previewError;
  int _token = 0;
  Timer? _debounce;

  // options
  bool plAudio = false;
  bool rangeOn = false;

  // download
  bool running = false;
  double progress = 0;
  BarKind barKind = BarKind.accent;
  String status = '';
  StatusKind statusKind = StatusKind.info;
  String stats = '';
  String lastError = '';
  String _jobKind = 'video', _jobLabel = '';
  String? _lastFile;

  // ── startup ───────────────────────────────────────────────────────────
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final def = await engine.defaultFolder() ?? '/storage/emulated/0/Download/AURUM';
    try {
      cfg = Cfg.fromJson(jsonDecode(_prefs.getString('cfg') ?? '{}') as Map<String, dynamic>, def);
    } catch (_) { cfg = Cfg(folder: def); }
    try {
      history = (jsonDecode(_prefs.getString('history') ?? '[]') as List)
          .map((e) => HistoryItem.fromJson(Map<String, dynamic>.from(e))).toList();
    } catch (_) { history = []; }

    engine.events.listen(_onEvent, onError: (_) {});
    ffmpegReady = await engine.init();
    ytdlpVersion = (await engine.versions())['ytdlp']?.toString() ?? '';
    await Future.delayed(const Duration(milliseconds: 900)); // let the splash breathe
    ready = true;
    notifyListeners();
  }

  void toast(String text, [StatusKind kind = StatusKind.info]) => _toasts.add(ToastMsg(text, kind));

  void saveCfg() {
    _prefs.setString('cfg', jsonEncode(cfg.toJson()));
    notifyListeners();
  }

  void _saveHistory() => _prefs.setString('history', jsonEncode(history.map((e) => e.toJson()).toList()));

  // ── settings ──────────────────────────────────────────────────────────
  void setMode(String m) { cfg.mode = m; saveCfg(); _refreshEstimate(); }
  void setQuality(String q) { cfg.quality = q; saveCfg(); }
  void setBitrate(String b) { cfg.bitrate = b; saveCfg(); }
  void setContainer(String c) { cfg.container = c; saveCfg(); }
  void setAppearance(String a) { cfg.appearance = a; saveCfg(); }
  void setOpenWhenDone(bool v) { cfg.openWhenDone = v; saveCfg(); }
  void setFolder(String f) { cfg.folder = f; saveCfg(); }
  void setPlAudio(bool v) { plAudio = v; notifyListeners(); }
  void setRangeOn(bool v) { rangeOn = v; notifyListeners(); }

  Future<void> resetSettings() async {
    cfg = Cfg(folder: await engine.defaultFolder() ?? cfg.folder);
    saveCfg();
    toast('Settings restored.', StatusKind.ok);
  }

  bool get audioOnly => cfg.mode == 'audio' || (cfg.mode == 'playlist' && plAudio);

  // ── preview ───────────────────────────────────────────────────────────
  void onUrlChanged(String text) {
    urlText = text;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 700), _fetchPreview);
    if (text.trim().isEmpty) _resetPreview();
  }

  void clearUrl() {
    _debounce?.cancel();
    urlText = '';
    _token++;
    _resetPreview();
  }

  void _resetPreview() {
    preview = null; analyzing = false; previewError = null;
    notifyListeners();
  }

  void _fetchPreview() {
    final url = normalizeUrl(urlText);
    if (url == null) { _token++; _resetPreview(); return; }
    if (preview?.url == url) return;
    _token++;
    previewError = null;
    analyzing = true;
    notifyListeners();
    engine.preview(url, _token).catchError((_) {
      analyzing = false; previewError = 'Engine not available.'; notifyListeners();
    });
  }

  void _onPreview(Map<String, dynamic> d) {
    if (d['token'] != _token) return;
    analyzing = false;
    if (d['error'] != null) {
      preview = null; previewError = d['error'].toString();
      notifyListeners();
      return;
    }
    preview = Preview.fromJson(d);
    if (preview!.isPlaylist && cfg.mode != 'playlist') {
      plAudio = cfg.mode == 'audio';
      setMode('playlist');
      toast('Playlist detected — ${preview!.count} videos.');
    }
    notifyListeners();
  }

  void _refreshEstimate() => notifyListeners();

  /// "FHD • 1080p • ≈ 84.2 MB" etc.
  String get estimateText {
    final p = preview;
    if (p == null) return '';
    final audio = audioOnly;
    if (p.isPlaylist) {
      final parts = ['${p.count} videos'];
      if (p.duration != null && p.duration! > 0) parts.add('${fmtDuration(p.duration)} total');
      parts.add(audio ? 'MP3 ${cfg.bitrate}' : '${cfg.quality} · ≤${videoQualities[cfg.quality]}p');
      return parts.join(' • ');
    }
    if (audio) {
      final kbps = ffmpegReady ? cfg.bitrate.split(' ').first : null;
      final size = estimateAudio(p.formats, p.duration, kbps);
      return '${ffmpegReady ? 'MP3 ${cfg.bitrate}' : 'Audio'} • ≈ ${fmtBytes(size)}';
    }
    final (h, size) = estimateVideo(p.formats, p.duration, videoQualities[cfg.quality]!);
    return '${cfg.quality} • ${h != null ? '${h}p' : 'resolution unknown'} • ≈ ${fmtBytes(size)}';
  }

  // ── download ──────────────────────────────────────────────────────────
  Future<bool> _ensureStorage() async {
    if (!Platform.isAndroid) return true;
    var s = await Permission.manageExternalStorage.status;
    if (!s.isGranted) s = await Permission.manageExternalStorage.request();
    if (s.isGranted) return true;
    return (await Permission.storage.request()).isGranted;
  }

  void _setStatus(String t, StatusKind k) { status = t; statusKind = k; notifyListeners(); }

  Future<void> start(String from, String to) async {
    if (running) { toast('A download is already in progress.', StatusKind.warn); return; }
    final url = normalizeUrl(urlText);
    if (url == null) { toast('Paste a valid video or playlist link first.', StatusKind.error); return; }
    if (!await _ensureStorage()) {
      toast('Storage permission is needed to save files.', StatusKind.error);
      return;
    }
    final single = preview != null && preview!.url == url && !preview!.isPlaylist;
    final isPl = cfg.mode == 'playlist' && !single;
    List<int>? rng;
    if (isPl && rangeOn) {
      final a = int.tryParse(from.trim()), b = int.tryParse(to.trim());
      if (a == null || b == null || a < 1 || a > b) {
        toast('Enter a valid range, e.g. 1 to 10.', StatusKind.error);
        return;
      }
      rng = [a, b];
    }
    final audio = audioOnly;
    _jobKind = audio ? 'audio' : 'video';
    _jobLabel = audio ? (ffmpegReady ? 'MP3 ${cfg.bitrate}' : 'Audio') : '${cfg.quality} · ${cfg.container.toUpperCase()}';
    lastError = ''; progress = 0; stats = ''; barKind = BarKind.accent; _lastFile = null;
    running = true;
    _setStatus('Starting…', StatusKind.busy);
    final ok = await engine.start(url, {
      'folder': cfg.folder, 'audio': audio, 'playlist': isPl, 'quality': cfg.quality,
      'bitrate': cfg.bitrate, 'container': cfg.container, 'range': rng,
    });
    if (!ok) {
      running = false;
      _setStatus('Could not start the download engine.', StatusKind.error);
    }
  }

  Future<void> stop() async {
    if (!running) return;
    await engine.cancel();
    _setStatus('Stopping…', StatusKind.warn);
  }

  Future<void> fixExisting(String path) async {
    if (!ffmpegReady) { toast('FFmpeg is not available in this build.', StatusKind.error); return; }
    _setStatus('Fixing · ${truncate(path.split('/').last, 40)} — this can take a minute…', StatusKind.busy);
    await engine.fix(path);
  }

  // ── events from Python ────────────────────────────────────────────────
  void _onEvent(Map<String, dynamic> e) {
    final data = e['data'];
    switch (e['kind']) {
      case 'preview': _onPreview(Map<String, dynamic>.from(data));
      case 'progress': _onProgress(Map<String, dynamic>.from(data));
      case 'processing': _setStatus('Processing file…', StatusKind.busy);
      case 'status': _setStatus(data.toString(), StatusKind.busy);
      case 'log_error': lastError = data.toString();
      case 'item_done': _addHistory(data.toString());
      case 'fixed':
        final d = Map<String, dynamic>.from(data);
        if (d['error'] != null) {
          _setStatus('Fix failed: ${d['error']}', StatusKind.error);
          toast('Could not fix the video.', StatusKind.error);
        } else {
          _setStatus('Fixed — saved as ${d['path'].toString().split('/').last}', StatusKind.ok);
          toast('Video fixed. Open the new _fixed file.', StatusKind.ok);
          _jobKind = 'video'; _jobLabel = 'Fixed · H.264';
          _addHistory(d['path'].toString());
        }
      case 'done': _onDone(Map<String, dynamic>.from(data));
    }
  }

  void _onProgress(Map<String, dynamic> d) {
    progress = (d['overall'] as num).toDouble();
    final idx = d['idx'], n = d['n'];
    final item = (idx != null && n != null) ? ' ($idx/$n)' : '';
    status = 'Downloading$item · ${truncate((d['name'] ?? '').toString(), 40)}';
    statusKind = StatusKind.busy;
    final parts = [
      fmtSpeed(d['speed'] as num?),
      if (d['eta'] != null) 'ETA ${fmtDuration(d['eta'] as num)}',
      '${(progress * 100).round()}%',
    ];
    stats = parts.where((p) => p.isNotEmpty).join('  •  ');
    notifyListeners();
  }

  void _onDone(Map<String, dynamic> r) {
    running = false;
    stats = '';
    final done = (r['completed'] as num?)?.toInt() ?? 0, failed = (r['failed'] as num?)?.toInt() ?? 0;
    if (r['cancelled'] == true) {
      _setStatus('Download cancelled. Partial files can be resumed later.', StatusKind.warn);
    } else if (r['error'] != null && done == 0) {
      barKind = BarKind.danger;
      _setStatus(r['error'].toString(), StatusKind.error);
      toast('Download failed.', StatusKind.error);
    } else if (done == 0 && failed > 0) {
      barKind = BarKind.danger;
      _setStatus(lastError.isEmpty ? 'Nothing could be downloaded.' : lastError, StatusKind.error);
      toast('Download failed.', StatusKind.error);
    } else if (done == 0) {
      progress = 1;
      _setStatus('Already in your folder — nothing new to download.', StatusKind.info);
    } else {
      barKind = BarKind.success; progress = 1;
      final extra = failed > 0 ? ' ($failed skipped)' : '';
      _setStatus('Done — $done file${done != 1 ? 's' : ''} saved$extra.', StatusKind.ok);
      toast('Download complete.', StatusKind.ok);
      if (cfg.openWhenDone && _lastFile != null) OpenFilex.open(_lastFile!);
    }
    notifyListeners();
  }

  // ── history ───────────────────────────────────────────────────────────
  void _addHistory(String path) {
    int? size;
    try { size = File(path).lengthSync(); } catch (_) {}
    _lastFile = path;
    final name = path.split('/').last;
    final dot = name.lastIndexOf('.');
    final now = DateTime.now();
    String two(int x) => x.toString().padLeft(2, '0');
    history.removeWhere((h) => h.path == path);
    history.insert(0, HistoryItem(
      title: dot > 0 ? name.substring(0, dot) : name, path: path, kind: _jobKind, label: _jobLabel,
      size: size, time: '${now.year}-${two(now.month)}-${two(now.day)} ${two(now.hour)}:${two(now.minute)}'));
    if (history.length > 200) history.removeRange(200, history.length);
    _saveHistory();
    notifyListeners();
  }

  void clearHistory() { history = []; _saveHistory(); notifyListeners(); }
}
