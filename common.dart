import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme.dart';
import '../core/utils.dart';

// ───────────────────────── وضعیت‌های async ─────────────────────────

Widget asyncBody<T>(AsyncValue<T> v, Widget Function(T data) builder, {Widget? loading}) =>
    v.when(
      skipLoadingOnReload: true,
      skipLoadingOnRefresh: true,
      data: builder,
      loading: () => loading ?? const Center(child: PulseLoader()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('خطا: $e', style: const TextStyle(color: AppColors.bad)),
        ),
      ),
    );

class PulseLoader extends StatefulWidget {
  const PulseLoader({super.key});
  @override
  State<PulseLoader> createState() => _PulseLoaderState();
}

class _PulseLoaderState extends State<PulseLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
        ..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) => Container(
          width: 46 + 8 * _c.value,
          height: 46 + 8 * _c.value,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppColors.brandGradient,
            boxShadow: [
              BoxShadow(
                  color: AppColors.primary.withOpacity(0.5 * _c.value + 0.2),
                  blurRadius: 30,
                  spreadRadius: 2),
            ],
          ),
        ),
      );
}

// ───────────────────────── پس‌زمینهٔ شفق ─────────────────────────

class AuroraBackground extends StatefulWidget {
  const AuroraBackground({super.key, required this.child});
  final Widget child;
  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

/// پس‌زمینهٔ زنده ولی سبک: حرکت بسیار آرام با نرخ تازه‌سازی کم (حدود ۲۴ فریم)،
/// در لایهٔ جدا؛ بنابراین صفحه‌های بالایی هرگز دوباره‌رسم نمی‌شوند.
class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _t = ValueNotifier<double>(0);
  Duration _last = Duration.zero;
  late final _AuroraPainter _painter = _AuroraPainter(_t);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      if ((elapsed - _last).inMilliseconds < 42) return;
      _last = elapsed;
      _t.value = (elapsed.inMilliseconds % 45000) / 45000.0;
    })
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.bg, AppColors.bgDeep],
          ),
        ),
      ),
      RepaintBoundary(child: CustomPaint(painter: _painter, size: Size.infinite)),
      widget.child,
    ]);
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter(this.t) : super(repaint: t);
  final ValueNotifier<double> t;

  void _blob(Canvas canvas, Offset c, double r, Color color, double opacity) {
    final paint = Paint()
      ..shader = ui.Gradient.radial(c, r, [
        color.withOpacity(opacity),
        color.withOpacity(0),
      ]);
    canvas.drawCircle(c, r, paint);
  }

  @override
  void paint(Canvas canvas, Size s) {
    final a = t.value * 2 * math.pi;
    _blob(canvas, Offset(s.width * (0.15 + 0.08 * math.sin(a)), s.height * (0.08 + 0.03 * math.cos(a))),
        s.width * 0.75, AppColors.primary, 0.20);
    _blob(canvas, Offset(s.width * (0.95 + 0.05 * math.cos(a)), s.height * (0.30 + 0.05 * math.sin(a))),
        s.width * 0.65, AppColors.primary2, 0.12);
    _blob(canvas, Offset(s.width * (0.2 + 0.06 * math.cos(a + 1)), s.height * (0.92 + 0.02 * math.sin(a))),
        s.width * 0.7, AppColors.accent, 0.10);
  }

  @override
  bool shouldRepaint(_AuroraPainter old) => false;
}

// ───────────────────────── کارت شیشه‌ای ─────────────────────────

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.gradient,
    this.radius = AppRadius.lg,
    this.glow,
    this.borderColor,
  });
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Gradient? gradient;
  final double radius;
  final Color? glow;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    final bg = color ?? AppColors.surface.withOpacity(0.72);
    final box = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        color: gradient == null ? bg : null,
        gradient: gradient,
        border: Border.all(color: borderColor ?? AppColors.border),
        boxShadow: glow == null
            ? null
            : [BoxShadow(color: glow!.withOpacity(0.28), blurRadius: 28, offset: const Offset(0, 10))],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: r,
        child: InkWell(
          borderRadius: r,
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
    if (onTap == null) return box;
    return Pressable(onTap: null, child: box);
  }
}

/// انیمیشن فشردن (scale) بدون دخالت در کلیک فرزند
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.scale = 0.98});
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => setState(() => _down = true),
        onPointerUp: (_) => setState(() => _down = false),
        onPointerCancel: (_) => setState(() => _down = false),
        child: AnimatedScale(
          scale: _down ? widget.scale : 1,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: widget.onTap == null
              ? widget.child
              : GestureDetector(onTap: widget.onTap, child: widget.child),
        ),
      );
}

// ───────────────────────── دکمهٔ گرادیانی ─────────────────────────

class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.gradient = AppColors.brandGradient,
    this.height = 58,
    this.compact = false,
  });
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Gradient gradient;
  final double height;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final r = BorderRadius.circular(height / 2.8);
    final first = gradient.colors.first;
    return Pressable(
      scale: 0.97,
      child: AnimatedOpacity(
        opacity: enabled ? 1 : 0.45,
        duration: const Duration(milliseconds: 200),
        child: Container(
          height: height,
          width: compact ? null : double.infinity,
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: r,
            boxShadow: enabled
                ? [BoxShadow(color: first.withOpacity(0.45), blurRadius: 26, offset: const Offset(0, 10))]
                : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: r,
              onTap: onPressed,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: compact ? 22 : 16),
                child: Row(
                  mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, color: Colors.white, size: 22),
                      const SizedBox(width: 10),
                    ],
                    Flexible(
                      child: Text(label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// دکمهٔ آیکونی شیشه‌ای برای اپ‌بار
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({super.key, required this.icon, required this.onTap, this.tooltip, this.color});
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Tooltip(
          message: tooltip ?? '',
          child: Pressable(
            onTap: onTap,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.surface.withOpacity(0.7),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: AppColors.border),
              ),
              child: Icon(icon, size: 22, color: color ?? AppColors.text),
            ),
          ),
        ),
      );
}

// ───────────────────────── عنوان‌ها ─────────────────────────

class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.subtitle, this.trailing});
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: const TextStyle(color: AppColors.muted, fontSize: 14)),
              ],
            ]),
          ),
          if (trailing != null) trailing!,
        ]),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
        child: Row(children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              gradient: AppColors.brandGradient,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
          if (trailing != null) trailing!,
        ]),
      );
}

/// صفحهٔ فرعی با اپ‌بار شیشه‌ای و دکمهٔ بازگشت زیبا
class SubScaffold extends StatelessWidget {
  const SubScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions = const [],
    this.fab,
    this.subtitle,
  });
  final String title;
  final String? subtitle;
  final Widget body;
  final List<Widget> actions;
  final Widget? fab;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: fab,
      appBar: AppBar(
        toolbarHeight: 64,
        leadingWidth: 64,
        leading: Navigator.canPop(context)
            ? GlassIconButton(
                icon: Icons.arrow_forward_ios_rounded,
                tooltip: 'بازگشت',
                onTap: () => Navigator.maybePop(context),
              )
            : null,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
          if (subtitle != null)
            Text(subtitle!, style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w500)),
        ]),
        actions: [...actions, const SizedBox(width: 8)],
      ),
      body: body,
    );
  }
}

// ───────────────────────── حالت خالی ─────────────────────────

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.text, this.action});
  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.6, end: 1),
                duration: const Duration(milliseconds: 700),
                curve: Curves.elasticOut,
                builder: (_, v, child) => Transform.scale(scale: v, child: child),
                child: Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.primary.withOpacity(0.28),
                        AppColors.primary2.withOpacity(0.10),
                      ],
                    ),
                    border: Border.all(color: AppColors.border),
                    boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.25), blurRadius: 40)],
                  ),
                  child: Icon(icon, size: 46, color: Colors.white),
                ),
              ),
              const SizedBox(height: 22),
              Text(text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted, height: 1.8, fontSize: 15)),
              if (action != null) ...[const SizedBox(height: 20), action!],
            ],
          ),
        ),
      );
}

// ───────────────────────── تصویر ─────────────────────────

class AppImage extends StatelessWidget {
  const AppImage(this.path, {super.key, this.fit = BoxFit.cover, this.cacheWidth});
  final String path;
  final BoxFit fit;
  final int? cacheWidth;

  @override
  Widget build(BuildContext context) => Image.file(
        File(path),
        fit: fit,
        cacheWidth: cacheWidth,
        errorBuilder: (_, __, ___) => Container(
          color: AppColors.surface2,
          alignment: Alignment.center,
          child: const Icon(Icons.broken_image_outlined, color: AppColors.muted),
        ),
      );
}

// ───────────────────────── انیمیشن‌ها ─────────────────────────

/// ورود نرم (محو + حرکت از پایین). فقط برای چند آیتم اول انیمیشن دارد تا اسکرول سنگین نشود.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({super.key, required this.child, this.index = 0, this.dy = 18});
  final Widget child;
  final int index;
  final double dy;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _a;

  @override
  void initState() {
    super.initState();
    final animate = widget.index < 8;
    _c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 340 + math.min(widget.index, 6) * 55),
      value: animate ? 0 : 1,
    );
    _a = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    if (animate) _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _a,
      child: RepaintBoundary(child: widget.child),
      builder: (_, c) => Opacity(
        opacity: _a.value.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, (1 - _a.value) * widget.dy), child: c),
      ),
    );
  }
}

/// عدد فارسیِ شمارش‌شونده
class AnimatedCount extends StatelessWidget {
  const AnimatedCount(this.value, {super.key, this.style, this.suffix = ''});
  final int value;
  final TextStyle? style;
  final String suffix;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.toDouble()),
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => Text('${faNum(v.round())}$suffix', style: style),
      );
}

// ───────────────────────── حلقهٔ پیشرفت ─────────────────────────

class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    this.size = 120,
    this.stroke = 12,
    this.gradient = AppColors.brandGradient,
    this.child,
  });
  final double value; // 0..1
  final double size, stroke;
  final Gradient gradient;
  final Widget? child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _RingPainter(v, stroke, gradient),
            child: Center(child: child),
          ),
        ),
      );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v, this.stroke, this.gradient);
  final double v, stroke;
  final Gradient gradient;

  @override
  void paint(Canvas canvas, Size s) {
    final rect = Offset.zero & s;
    final r = Rect.fromCircle(center: rect.center, radius: (s.width - stroke) / 2);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = Colors.white.withOpacity(0.07);
    canvas.drawArc(r, 0, math.pi * 2, false, track);
    if (v <= 0) return;
    final colors = (gradient as LinearGradient).colors;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: -math.pi / 2 + math.pi * 2,
        colors: [colors.first, colors.last, colors.first],
        transform: const GradientRotation(0),
      ).createShader(r);
    // جهت راست‌به‌چپ: از بالا، خلاف عقربه‌های ساعت
    canvas.save();
    canvas.translate(s.width, 0);
    canvas.scale(-1, 1);
    canvas.drawArc(r, -math.pi / 2, math.pi * 2 * v, false, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.v != v;
}

// ───────────────────────── چیپ و نشان ─────────────────────────

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color = AppColors.muted, this.icon});
  final String text;
  final Color color;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withOpacity(0.14),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 13, color: color), const SizedBox(width: 4)],
          Text(text, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w700)),
        ]),
      );
}

/// مربع آیکونی گرادیانی
class GradientIcon extends StatelessWidget {
  const GradientIcon(this.icon, {super.key, this.colors, this.size = 48, this.iconSize = 24});
  final IconData icon;
  final List<Color>? colors;
  final double size, iconSize;
  @override
  Widget build(BuildContext context) {
    final c = colors ?? [AppColors.primary, AppColors.primary2];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.34),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: c),
        boxShadow: [BoxShadow(color: c.first.withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Icon(icon, color: Colors.white, size: iconSize),
    );
  }
}

/// دکمهٔ منوی سه‌نقطه با ظاهر یکدست
class MoreMenu extends StatelessWidget {
  const MoreMenu({super.key, required this.onSelected, required this.items});
  final void Function(String) onSelected;
  final List<(String value, String label, IconData icon, bool danger)> items;

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert_rounded, color: AppColors.muted),
        onSelected: onSelected,
        itemBuilder: (_) => [
          for (final it in items)
            PopupMenuItem(
              value: it.$1,
              child: Row(children: [
                Icon(it.$3, size: 20, color: it.$4 ? AppColors.bad : AppColors.text),
                const SizedBox(width: 12),
                Text(it.$2, style: TextStyle(color: it.$4 ? AppColors.bad : AppColors.text)),
              ]),
            ),
        ],
      );
}

// برای سازگاری با ویجت‌هایی که ref لازم دارند
typedef RefWidget = ConsumerWidget;
