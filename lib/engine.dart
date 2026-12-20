import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';

/// Thin wrapper over the Kotlin/Python bridge (yt-dlp + FFmpeg run in Python).
class Engine {
  static const _m = MethodChannel('aurum/engine');
  static const _e = EventChannel('aurum/events');

  Stream<Map<String, dynamic>> get events => _e
      .receiveBroadcastStream()
      .map((e) => jsonDecode(e as String) as Map<String, dynamic>);

  Future<bool> init() async {
    try { return await _m.invokeMethod<bool>('init') ?? false; } catch (_) { return false; }
  }

  Future<Map<String, dynamic>> versions() async {
    try {
      return jsonDecode(await _m.invokeMethod<String>('versions') ?? '{}') as Map<String, dynamic>;
    } catch (_) { return {}; }
  }

  Future<String?> defaultFolder() async {
    try { return await _m.invokeMethod<String>('defaultFolder'); } catch (_) { return null; }
  }

  Future<void> preview(String url, int token) =>
      _m.invokeMethod('preview', {'url': url, 'token': token});

  Future<bool> start(String url, Map<String, dynamic> params) async =>
      await _m.invokeMethod<bool>('start', {'url': url, 'params': jsonEncode(params)}) ?? false;

  Future<void> cancel() => _m.invokeMethod('cancel');
  Future<void> fix(String path) => _m.invokeMethod('fix', {'path': path});
}
