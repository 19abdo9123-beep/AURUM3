import 'package:material_ui/material_ui.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

class HomePage extends StatelessWidget {
  final VoidCallback onStart;
  const HomePage({super.key, required this.onStart});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = AppScope.of(context);
    final n = s.history.length;
    const feats = [
      (Icons.bolt_rounded, 'Fast downloads', 'Parallel fragment downloading squeezes the most out of your connection.'),
      (Icons.tune_rounded, 'Real quality', 'Choose SD, HD, FHD or 4K — the best available, never upscaled.'),
      (Icons.public_rounded, 'Works everywhere', 'YouTube, TikTok, Facebook, X and over a thousand other sites.'),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 40, 20, 110),
      children: [
        const Center(child: AppLogo()),
        const SizedBox(height: 22),
        Center(
          child: ShaderMask(
            shaderCallback: (r) => c.gradient.createShader(r),
            child: const Text('A U R U M',
                style: TextStyle(fontSize: 38, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 2)),
          ),
        ),
        const SizedBox(height: 10),
        const Center(child: Text('Paste a link. Pick your quality.', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600))),
        const SizedBox(height: 6),
        Center(
          child: Text('See the resolution and estimated size\nbefore you commit.',
              textAlign: TextAlign.center, style: TextStyle(color: c.muted, height: 1.4)),
        ),
        const SizedBox(height: 28),
        GradientButton(label: 'Start downloading', icon: Icons.arrow_forward_rounded, onPressed: onStart),
        const SizedBox(height: 28),
        for (final f in feats) ...[
          GlassCard(
            child: Row(children: [
              IconBadge(f.$1, size: 52),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(f.$2, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(f.$3, style: TextStyle(color: c.muted, fontSize: 13, height: 1.35)),
              ])),
            ]),
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 8),
        Center(
          child: Text(
            n > 0 ? '$n download${n != 1 ? 's' : ''} completed' : 'Your finished downloads will show up in History.',
            style: TextStyle(color: c.subtle, fontSize: 13),
          ),
        ),
      ],
    );
  }
}
