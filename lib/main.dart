import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'pages/download_page.dart';
import 'pages/history_page.dart';
import 'pages/home_page.dart';
import 'pages/settings_page.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  state.init();
  runApp(AurumApp(state: state));
}

class AurumApp extends StatelessWidget {
  final AppState state;
  const AurumApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: state,
        builder: (_, __) {
          final mode = switch (state.cfg.appearance) {
            'light' => ThemeMode.light, 'system' => ThemeMode.system, _ => ThemeMode.dark };
          return AppScope(
            state: state,
            child: MaterialApp(
              title: 'AURUM',
              debugShowCheckedModeBanner: false,
              themeMode: mode,
              theme: buildTheme(AurumColors.light, Brightness.light),
              darkTheme: buildTheme(AurumColors.dark, Brightness.dark),
              home: state.ready ? const Shell() : const _Splash(),
            ),
          );
        },
      );
}

class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) => Scaffold(
        body: AmbientBackground(
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const AppLogo(size: 96),
              const SizedBox(height: 24),
              ShaderMask(
                shaderCallback: (r) => context.c.gradient.createShader(r),
                child: const Text('A U R U M', style: TextStyle(
                    fontSize: 30, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 2)),
              ),
              const SizedBox(height: 28),
              SizedBox(width: 120, child: LinearProgressIndicator(
                  minHeight: 3, color: context.c.accent, backgroundColor: context.c.surfaceAlt)),
              const SizedBox(height: 12),
              Text('Setting things up…', style: TextStyle(color: context.c.subtle, fontSize: 12)),
            ]),
          ),
        ),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _i = 0;
  StreamSubscription<ToastMsg>? _sub;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sub ??= AppScope.of(context).toasts.listen((t) {
      if (!mounted) return;
      final c = context.c;
      final col = switch (t.kind) {
        StatusKind.ok => c.success, StatusKind.error => c.danger,
        StatusKind.warn => c.warn, _ => c.accent2 };
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          backgroundColor: c.surfaceAlt,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 100),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: col.withValues(alpha: .6))),
          content: Text(t.text, style: TextStyle(color: c.text)),
          duration: const Duration(milliseconds: 2800),
        ));
    });
  }

  @override
  void dispose() { _sub?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark));
    final pages = [
      HomePage(onStart: () => setState(() => _i = 1)),
      const DownloadPage(),
      const HistoryPage(),
      const SettingsPage(),
    ];
    return Scaffold(
      extendBody: true,
      body: AmbientBackground(child: SafeArea(bottom: false, child: IndexedStack(index: _i, children: pages))),
      bottomNavigationBar: _NavBar(index: _i, onTap: (i) => setState(() => _i = i)),
    );
  }
}

class _NavBar extends StatelessWidget {
  final int index; final ValueChanged<int> onTap;
  const _NavBar({required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    const items = [
      (Icons.home_rounded, 'Home'), (Icons.download_rounded, 'Download'),
      (Icons.history_rounded, 'History'), (Icons.settings_rounded, 'Settings'),
    ];
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: c.surface.withValues(alpha: .95), borderRadius: BorderRadius.circular(26),
          border: Border.all(color: c.border),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .25), blurRadius: 24, offset: const Offset(0, 8))]),
        child: Row(children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                      gradient: i == index ? c.gradient : null, borderRadius: BorderRadius.circular(20)),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(items[i].$1, size: 22, color: i == index ? Colors.white : c.subtle),
                    const SizedBox(height: 2),
                    Text(items[i].$2, style: TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w700,
                        color: i == index ? Colors.white : c.subtle)),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
