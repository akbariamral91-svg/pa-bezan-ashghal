import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// شعلهٔ زندهٔ استریک؛ کاملاً با Path رسم می‌شود (بدون تصویر/پکیج) و بسیار سبک است.
/// اگر [lit] نباشد، به‌صورت اخگر خاموش و بدون انیمیشن نمایش داده می‌شود.
class FlameView extends StatefulWidget {
  const FlameView({super.key, this.size = 96, this.lit = true, this.tier = 0});
  final double size;
  final bool lit;
  final int tier; // 0..2

  @override
  State<FlameView> createState() => _FlameViewState();
}

class _FlameViewState extends State<FlameView> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void initState() {
    super.initState();
    if (widget.lit) _c.repeat();
  }

  @override
  void didUpdateWidget(FlameView old) {
    super.didUpdateWidget(old);
    if (widget.lit && !_c.isAnimating) {
      _c.repeat();
    } else if (!widget.lit && _c.isAnimating) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _FlamePainter(_c, widget.lit, widget.tier.clamp(0, 2)),
        ),
      ),
    );
  }
}

class _FlamePainter extends CustomPainter {
  _FlamePainter(this.t, this.lit, this.tier) : super(repaint: t);
  final Animation<double> t;
  final bool lit;
  final int tier;

  Path _flame(Rect r, double sway, double flick) {
    final tx = 0.5 + sway * 0.06;
    final ty = 0.03 + flick * 0.03;
    Offset p(double x, double y) => Offset(r.left + x * r.width, r.top + y * r.height);
    final path = Path();
    final s = p(0.5, 1.0);
    path.moveTo(s.dx, s.dy);
    void c(double x1, double y1, double x2, double y2, double x, double y) {
      final a = p(x1, y1), b = p(x2, y2), e = p(x, y);
      path.cubicTo(a.dx, a.dy, b.dx, b.dy, e.dx, e.dy);
    }

    c(0.22, 1.0, 0.06, 0.82, 0.12, 0.62);
    c(0.16, 0.48, 0.30, 0.42, 0.34, 0.30);
    c(0.36, 0.20, tx - 0.06, 0.12, tx, ty);
    c(tx + 0.05, 0.14, 0.64, 0.24, 0.70, 0.36);
    c(0.78, 0.44, 0.90, 0.52, 0.88, 0.64);
    c(0.90, 0.84, 0.78, 1.0, 0.5, 1.0);
    path.close();
    return path;
  }

  Rect _scaled(Rect r, double k) {
    final w = r.width * k, h = r.height * k;
    return Rect.fromLTWH(r.center.dx - w / 2, r.bottom - h - r.height * 0.03 * k, w, h);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final v = t.value;
    final col = FlameColors.tiers[tier];
    final main = Rect.fromLTWH(w * 0.12, h * 0.06, w * 0.76, h * 0.90);

    if (!lit) {
      final p = _flame(main, 0, 0);
      canvas.drawPath(
        p,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3A3F55), Color(0xFF242838)],
          ).createShader(main),
      );
      canvas.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.025
          ..color = Colors.white.withOpacity(0.10),
      );
      return;
    }

    final tau = math.pi * 2;
    final sway = math.sin(v * tau) * 0.8 + math.sin(v * tau * 3) * 0.3;
    final flick = (math.sin(v * tau * 2) + math.sin(v * tau * 5 + 1)) * 0.5;
    final pulse = 0.5 + 0.5 * math.sin(v * tau * 2);

    // درخشش پشت شعله
    final glowC = Offset(w / 2, h * 0.62);
    canvas.drawCircle(
      glowC,
      w * (0.62 + 0.04 * pulse),
      Paint()
        ..shader = RadialGradient(colors: [
          col[4].withOpacity(0.38 + 0.10 * pulse),
          col[4].withOpacity(0),
        ]).createShader(Rect.fromCircle(center: glowC, radius: w * 0.7)),
    );

    // بدنهٔ اصلی
    canvas.drawPath(
      _flame(main, sway, flick),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [col[0], col[1]],
        ).createShader(main),
    );

    // شعلهٔ درونی
    final innerK = 0.60 + 0.035 * math.sin(v * tau * 3);
    final inner = _scaled(main, innerK);
    canvas.drawPath(
      _flame(inner, sway * 0.7, flick * 0.8),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [col[2], col[2].withOpacity(0.92)],
        ).createShader(inner),
    );

    // هسته
    final core = _scaled(main, 0.32 + 0.03 * math.sin(v * tau * 4 + 1));
    canvas.drawPath(
      _flame(core, sway * 0.4, flick * 0.5),
      Paint()..color = col[3].withOpacity(0.95),
    );

    // جرقه‌های بالارونده
    final sp = Paint();
    for (var i = 0; i < 4; i++) {
      final ph = (v * 1.0 + i * 0.25) % 1.0;
      final y = h * (0.70 - ph * 0.62);
      final x = w * (0.5 + math.sin(i * 2.1 + ph * 6) * 0.20);
      final r = (1 - ph) * w * 0.028 + 0.6;
      sp.color = col[2].withOpacity((1 - ph).clamp(0.0, 1.0) * 0.9);
      canvas.drawCircle(Offset(x, y), r, sp);
    }
  }

  @override
  bool shouldRepaint(_FlamePainter old) => old.lit != lit || old.tier != tier;
}
