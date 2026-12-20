import 'package:material_ui/material_ui.dart';
import 'state.dart';
import 'theme.dart';

/// Soft neon glow behind every page.
class AmbientBackground extends StatelessWidget {
  final Widget child;
  const AmbientBackground({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget glow(Color col, double size) => Container(
          width: size, height: size,
          decoration: BoxDecoration(shape: BoxShape.circle,
              gradient: RadialGradient(colors: [col.withValues(alpha: .22), col.withValues(alpha: 0)])));
    return Stack(children: [
      Positioned.fill(child: ColoredBox(color: c.bg)),
      Positioned(top: -120, left: -100, child: glow(c.accent, 380)),
      Positioned(bottom: -140, right: -120, child: glow(c.accent2, 420)),
      Positioned.fill(child: child),
    ]);
  }
}

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool highlight;
  const GlassCard({super.key, required this.child, this.padding = const EdgeInsets.all(16),
      this.onTap, this.highlight = false});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: c.surface.withValues(alpha: .85),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: highlight ? c.accent.withValues(alpha: .6) : c.border),
        ),
        child: InkWell(
            borderRadius: BorderRadius.circular(22), onTap: onTap,
            child: Padding(padding: padding, child: child)),
      ),
    );
  }
}

class GradientButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool danger;
  const GradientButton({super.key, required this.label, this.icon, this.onPressed, this.danger = false});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final enabled = onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : .45,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          gradient: danger ? LinearGradient(colors: [c.danger, c.danger.withValues(alpha: .75)]) : c.gradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: enabled
              ? [BoxShadow(color: (danger ? c.danger : c.accent).withValues(alpha: .35), blurRadius: 20, offset: const Offset(0, 8))]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onPressed,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (icon != null) ...[Icon(icon, color: Colors.white, size: 22), const SizedBox(width: 10)],
              Text(label, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      ),
    );
  }
}

class SoftButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool danger;
  const SoftButton({super.key, required this.label, required this.icon, this.onPressed, this.danger = false});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final col = danger ? c.danger : c.text;
    return Opacity(
      opacity: onPressed == null ? .4 : 1,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18, color: col),
        label: Text(label, style: TextStyle(color: col, fontWeight: FontWeight.w600)),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: danger ? c.danger.withValues(alpha: .6) : c.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),
    );
  }
}

class SegOption<T> {
  final T value; final String label; final IconData? icon;
  const SegOption(this.value, this.label, [this.icon]);
}

class PillSegmented<T> extends StatelessWidget {
  final List<SegOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;
  const PillSegmented({super.key, required this.options, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        for (final o in options)
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(o.value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  gradient: o.value == value ? c.gradient : null,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (o.icon != null) ...[
                    Icon(o.icon, size: 17, color: o.value == value ? Colors.white : c.muted),
                    const SizedBox(width: 6),
                  ],
                  Text(o.label, style: TextStyle(
                      fontSize: 13.5, fontWeight: FontWeight.w700,
                      color: o.value == value ? Colors.white : c.muted)),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}

class GradientProgress extends StatelessWidget {
  final double value;
  final BarKind kind;
  const GradientProgress({super.key, required this.value, this.kind = BarKind.accent});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final g = switch (kind) {
      BarKind.success => LinearGradient(colors: [c.success, c.success.withValues(alpha: .7)]),
      BarKind.danger => LinearGradient(colors: [c.danger, c.danger.withValues(alpha: .7)]),
      _ => c.gradient,
    };
    return LayoutBuilder(builder: (_, box) => Stack(children: [
          Container(height: 10, decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(8))),
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            height: 10, width: box.maxWidth * value.clamp(0, 1),
            decoration: BoxDecoration(gradient: g, borderRadius: BorderRadius.circular(8),
                boxShadow: [BoxShadow(color: c.accent.withValues(alpha: .4), blurRadius: 10)]),
          ),
        ]));
  }
}

class PageHeader extends StatelessWidget {
  final String title, subtitle;
  final Widget? trailing;
  const PageHeader({super.key, required this.title, required this.subtitle, this.trailing});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 18),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(subtitle, style: TextStyle(color: c.muted, fontSize: 14)),
        ])),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
        child: Text(text, style: TextStyle(
            color: context.c.subtle, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
      );
}

class IconBadge extends StatelessWidget {
  final IconData icon; final double size;
  const IconBadge(this.icon, {super.key, this.size = 46});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
          color: c.accent.withValues(alpha: .14), borderRadius: BorderRadius.circular(size * .32)),
      child: ShaderMask(
        shaderCallback: (r) => c.gradient.createShader(r),
        child: Icon(icon, color: Colors.white, size: size * .5),
      ),
    );
  }
}

class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo({super.key, this.size = 84});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [c.accent, c.accent2], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(size * .3),
        boxShadow: [BoxShadow(color: c.accent.withValues(alpha: .55), blurRadius: 36, spreadRadius: 1)],
      ),
      child: Icon(Icons.download_rounded, color: Colors.white, size: size * .54),
    );
  }
}

Color statusColor(BuildContext c, StatusKind k) {
  final col = c.c;
  return switch (k) {
    StatusKind.ok => col.success, StatusKind.warn => col.warn,
    StatusKind.error => col.danger, StatusKind.busy => col.accent2, _ => col.muted,
  };
}

Future<bool> confirmDialog(BuildContext context, String title, String message,
    {String yes = 'Yes', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title), content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(yes, style: TextStyle(color: danger ? ctx.c.danger : ctx.c.accent)),
        ),
      ],
    ),
  );
  return r ?? false;
}
