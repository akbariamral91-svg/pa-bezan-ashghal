import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/leitner.dart';
import '../../core/streak.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/database.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../streak/streak_widgets.dart';

class ReviewSessionScreen extends ConsumerStatefulWidget {
  const ReviewSessionScreen({super.key, this.lessonId, this.topicId});
  final int? lessonId;
  final int? topicId;

  @override
  ConsumerState<ReviewSessionScreen> createState() => _ReviewSessionScreenState();
}

class _ReviewSessionScreenState extends ConsumerState<ReviewSessionScreen>
    with TickerProviderStateMixin {
  List<FlashCard> _cards = [];
  bool _loading = true;
  String? _error;
  int _i = 0;
  bool _revealed = false;
  bool _busy = false;
  bool _leaving = false; // کارت در حال پرواز به بیرون است؛ ورودی‌های تازه نادیده گرفته می‌شوند
  int _right = 0;
  int _wrong = 0;
  int _combo = 0;
  int _bestCombo = 0;
  StreakInfo? _before;
  bool _synced = false; // یادآوری پس از آخرین پاسخ تازه شده است
  late final ReminderService _reminders; // در initState مقداردهی می‌شود (استفاده از ref در dispose امن نیست)

  late final AnimationController _flip =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 460));
  late final AnimationController _move =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 240));
  // جابه‌جایی کارت با ValueNotifier: هنگام کشیدن فقط همین بخش دوباره ساخته می‌شود، نه کل صفحه.
  final ValueNotifier<double> _dx = ValueNotifier<double>(0);
  VoidCallback? _moveListener;

  @override
  void initState() {
    super.initState();
    _reminders = ref.read(reminderServiceProvider);
    _before = ref.read(streakProvider).valueOrNull;
    _load();
  }

  @override
  void dispose() {
    // خروج وسط جلسه: متن/تعداد اعلان باید با پاسخ‌های ثبت‌شده هماهنگ شود.
    if (!_synced && (_right + _wrong) > 0) {
      _synced = true;
      unawaited(_reminders.sync());
    }
    _flip.dispose();
    _move.dispose();
    _dx.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final list = await ref
          .read(databaseProvider)
          .dueCards(lessonId: widget.lessonId, topicId: widget.topicId);
      list.shuffle();
      if (!mounted) return;
      setState(() {
        _cards = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  void _reveal() {
    if (_revealed || _busy) return;
    HapticFeedback.lightImpact();
    setState(() => _revealed = true);
    _flip.forward();
  }

  void _animateDx(double to, {VoidCallback? done}) {
    final tween = Tween<double>(begin: _dx.value, end: to)
        .chain(CurveTween(curve: Curves.easeOutCubic));
    if (_moveListener != null) _move.removeListener(_moveListener!);
    void l() => _dx.value = tween.evaluate(_move);
    _moveListener = l;
    _move
      ..stop()
      ..reset()
      ..addListener(l);
    _move.forward().whenComplete(() {
      _move.removeListener(l);
      if (_moveListener == l) _moveListener = null;
      done?.call();
    });
  }

  void _swipeAnswer(bool correct, double width) {
    if (_busy || _leaving || !_revealed) return;
    _leaving = true;
    correct ? HapticFeedback.mediumImpact() : HapticFeedback.heavyImpact();
    _animateDx((correct ? 1 : -1) * width * 1.3, done: () => _answer(correct));
  }

  void _answer(bool correct) {
    // اگر کاربر هنگام پرواز کارت از صفحه خارج شده باشد، ref دیگر قابل استفاده نیست.
    if (!mounted || _busy || _i >= _cards.length) return;
    _busy = true;
    final card = _cards[_i];
    // ثبت در پس‌زمینه؛ کارت بعدی بلافاصله نمایش داده می‌شود (حس سرعت و روانی).
    final write = ref.read(databaseProvider).answerCard(card, correct).catchError((Object e) {
      if (mounted) toast(context, 'ثبت پاسخ ناموفق بود: $e');
    });
    unawaited(write);
    // پس از آخرین کارت، اعلان را بعد از تمام‌شدن نوشتن در دیتابیس تازه می‌کنیم
    // (قبلاً هم‌زمان اجرا می‌شد و ممکن بود تعداد/استریک کهنه را بخواند).
    if (_i + 1 >= _cards.length) {
      _synced = true;
      unawaited(write.whenComplete(_reminders.sync));
    }
    _flip.value = 0;
    _dx.value = 0;
    setState(() {
      if (correct) {
        _right++;
        _combo++;
        if (_combo > _bestCombo) _bestCombo = _combo;
      } else {
        _wrong++;
        _combo = 0;
      }
      _i++;
      _revealed = false;
      _busy = false;
      _leaving = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final done = !_loading && _error == null && _cards.isNotEmpty && _i >= _cards.length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Builder(builder: (_) {
          if (_loading) return const Center(child: PulseLoader());
          if (_error != null) {
            return Center(child: Text('خطا: $_error', style: const TextStyle(color: AppColors.bad)));
          }
          if (_cards.isEmpty) {
            return Column(children: [
              _TopBar(onClose: () => Navigator.pop(context)),
              Expanded(
                child: EmptyState(
                  icon: Icons.check_circle_rounded,
                  text: 'کارت آمادهٔ مرور وجود ندارد.',
                  action: GradientButton(
                      label: 'بازگشت', compact: true, onPressed: () => Navigator.pop(context)),
                ),
              ),
            ]);
          }
          if (done) {
            return _Summary(
              right: _right,
              wrong: _wrong,
              bestCombo: _bestCombo,
              before: _before,
              onClose: () => Navigator.pop(context),
            );
          }
          return _buildSession(_cards[_i]);
        }),
      ),
    );
  }

  Widget _buildSession(FlashCard c) {
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth;
      final nextBox = Leitner.nextBox(c.box, true);
      final okDays = Leitner.intervals[nextBox - 1];
      return Column(children: [
        _TopBar(
          onClose: () => Navigator.pop(context),
          progress: _i / _cards.length,
          label: '${faNum(_i + 1)} از ${faNum(_cards.length)}',
        ),
        _ComboBar(combo: _combo),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 6),
            child: FadeSlideIn(
              key: ValueKey(_i),
              dy: 24,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _revealed ? null : _reveal,
                onHorizontalDragUpdate: (d) {
                  if (!_revealed || _busy || _leaving) return;
                  if (_move.isAnimating) _move.stop();
                  _dx.value += d.delta.dx;
                },
                onHorizontalDragEnd: (d) {
                  if (!_revealed || _busy || _leaving) return;
                  final v = d.primaryVelocity ?? 0;
                  if (_dx.value.abs() > w * 0.28 || v.abs() > 900) {
                    _swipeAnswer(v.abs() > 900 ? v > 0 : _dx.value > 0, w);
                  } else {
                    _animateDx(0);
                  }
                },
                child: ValueListenableBuilder<double>(
                  valueListenable: _dx,
                  child: _FlipCard(controller: _flip, card: c),
                  builder: (_, dx, card) => Transform.translate(
                    offset: Offset(dx, 0),
                    child: Transform.rotate(
                      angle: (dx / w) * 0.35,
                      child: Stack(fit: StackFit.expand, children: [
                        card!,
                        Positioned.fill(
                          child: _SwipeOverlay(swipe: (dx / (w * 0.4)).clamp(-1.0, 1.0)),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            transitionBuilder: (child, a) => FadeTransition(
              opacity: a,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(a),
                child: child,
              ),
            ),
            child: !_revealed
                ? SizedBox(
                    key: const ValueKey('hint'),
                    height: 78,
                    child: Center(
                      child: Row(mainAxisSize: MainAxisSize.min, children: const [
                        Icon(Icons.touch_app_rounded, color: AppColors.muted, size: 20),
                        SizedBox(width: 8),
                        Text('برای دیدن پاسخ، کارت را لمس کنید',
                            style: TextStyle(color: AppColors.muted)),
                      ]),
                    ),
                  )
                : Row(key: const ValueKey('btns'), children: [
                    // RTL: اولین فرزند سمت راست است؛ «درست» راست = هم‌جهت با سوایپ به راست.
                    Expanded(
                      child: _AnswerButton(
                        label: 'درست',
                        sub: 'بعدی: ${faNum(okDays)} روز دیگر',
                        icon: Icons.check_rounded,
                        gradient: AppColors.goodGradient,
                        onTap: () => _swipeAnswer(true, w),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _AnswerButton(
                        label: 'اشتباه',
                        sub: 'فردا دوباره',
                        icon: Icons.close_rounded,
                        gradient: AppColors.badGradient,
                        onTap: () => _swipeAnswer(false, w),
                      ),
                    ),
                  ]),
          ),
        ),
      ]);
    });
  }
}

// ───────────────────────── نوار امتیاز پشت‌سرهم ─────────────────────────

class _ComboBar extends StatelessWidget {
  const _ComboBar({required this.combo});
  final int combo;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 38,
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (child, a) =>
                ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: child)),
            child: combo >= 3
                ? Container(
                    key: ValueKey(combo),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [AppColors.amber, Color(0xFFFF5A2A)]),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(color: const Color(0xFFFF8A3D).withOpacity(0.45), blurRadius: 16),
                      ],
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.local_fire_department_rounded, size: 18, color: Colors.white),
                      const SizedBox(width: 4),
                      Text('${faNum(combo)} درست پشت‌سرهم',
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
                    ]),
                  )
                : const SizedBox.shrink(key: ValueKey(0)),
          ),
        ),
      );
}

// ───────────────────────── لایهٔ بازخورد سوایپ ─────────────────────────

class _SwipeOverlay extends StatelessWidget {
  const _SwipeOverlay({required this.swipe});
  final double swipe; // -1..1 (راست = درست)

  @override
  Widget build(BuildContext context) {
    final a = swipe.abs();
    if (a < 0.02) return const SizedBox.shrink();
    final tint = swipe > 0 ? AppColors.good : AppColors.bad;
    return IgnorePointer(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(34),
          color: tint.withOpacity(0.22 * a),
          border: Border.all(color: tint.withOpacity(0.85 * a), width: 2.5),
        ),
        alignment: swipe > 0 ? Alignment.centerLeft : Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Opacity(
          opacity: a,
          child: Icon(swipe > 0 ? Icons.check_circle_rounded : Icons.cancel_rounded,
              size: 72, color: tint),
        ),
      ),
    );
  }
}

// ───────────────────────── نوار بالا ─────────────────────────

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onClose, this.progress, this.label});
  final VoidCallback onClose;
  final double? progress;
  final String? label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 18, 4),
        child: Row(children: [
          GlassIconButton(icon: Icons.close_rounded, tooltip: 'خروج', onTap: onClose),
          const SizedBox(width: 8),
          if (progress != null) ...[
            Expanded(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: progress),
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutCubic,
                builder: (_, v, __) => ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Stack(children: [
                    Container(height: 10, color: Colors.white.withOpacity(0.08)),
                    FractionallySizedBox(
                      widthFactor: v.clamp(0.0, 1.0),
                      alignment: AlignmentDirectional.centerStart,
                      child: Container(
                        height: 10,
                        decoration: const BoxDecoration(gradient: AppColors.brandGradient),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Text(label ?? '', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.muted)),
          ],
        ]),
      );
}

// ───────────────────────── کارت چرخان ─────────────────────────

class _FlipCard extends StatelessWidget {
  const _FlipCard({required this.controller, required this.card});
  final AnimationController controller;
  final FlashCard card;

  @override
  Widget build(BuildContext context) {
    final boxColor = AppColors.boxColors[card.box.clamp(1, 6) - 1];
    // هر دو روی کارت یک بار ساخته می‌شوند و در لایهٔ جدا کش می‌شوند؛ هنگام چرخش فقط ماتریس عوض می‌شود.
    final front = RepaintBoundary(child: _face(back: false, boxColor: boxColor));
    final back = RepaintBoundary(
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()..rotateY(math.pi),
        child: _face(back: true, boxColor: boxColor),
      ),
    );
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) {
        final t = Curves.easeInOutCubic.transform(controller.value);
        final m = Matrix4.identity()
          ..setEntry(3, 2, 0.0012)
          ..rotateY(t * math.pi);
        return Transform(
          alignment: Alignment.center,
          transform: m,
          child: t > 0.5 ? back : front,
        );
      },
    );
  }

  Widget _face({required bool back, required Color boxColor}) {
    final accent = back ? AppColors.primary2 : AppColors.primary;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: back
              ? [const Color(0xFF1D2744), const Color(0xFF131A2E)]
              : [const Color(0xFF20243D), const Color(0xFF141728)],
        ),
        border: Border.all(color: Colors.white.withOpacity(0.14)),
        boxShadow: [
          BoxShadow(
            color: accent.withOpacity(0.28),
            blurRadius: 36,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: Stack(children: [
          PositionedDirectional(
            top: -70,
            end: -50,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [accent.withOpacity(0.28), accent.withOpacity(0)]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            child: Column(children: [
              Row(children: [
                Pill(back ? 'پاسخ' : 'سؤال',
                    color: accent, icon: back ? Icons.lightbulb_rounded : Icons.help_rounded),
                const Spacer(),
                Pill('جعبه ${faNum(card.box)}', color: boxColor),
              ]),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: _FaceContent(
                      text: back ? card.back : card.front,
                      image: back ? card.backImage : card.frontImage,
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _FaceContent extends StatelessWidget {
  const _FaceContent({required this.text, this.image});
  final String text;
  final String? image;

  @override
  Widget build(BuildContext context) {
    final long = text.length > 90;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (image != null) ...[
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240),
            child: AppImage(image!, fit: BoxFit.contain, cacheWidth: 1000),
          ),
        ),
        const SizedBox(height: 18),
      ],
      if (text.isNotEmpty)
        Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: long ? 19 : 26,
            fontWeight: FontWeight.w800,
            height: 1.7,
          ),
        ),
    ]);
  }
}

class _AnswerButton extends StatelessWidget {
  const _AnswerButton({
    required this.label,
    required this.sub,
    required this.icon,
    required this.gradient,
    required this.onTap,
  });
  final String label, sub;
  final IconData icon;
  final Gradient gradient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = gradient.colors.first;
    return Pressable(
      scale: 0.96,
      child: Container(
        height: 78,
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [BoxShadow(color: c.withOpacity(0.4), blurRadius: 24, offset: const Offset(0, 10))],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(26),
            onTap: onTap,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, color: Colors.white, size: 24),
                const SizedBox(width: 6),
                Text(label,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
              ]),
              const SizedBox(height: 2),
              Text(sub, style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 11.5)),
            ]),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── خلاصهٔ پایان ─────────────────────────

class _Summary extends ConsumerWidget {
  const _Summary({
    required this.right,
    required this.wrong,
    required this.bestCombo,
    required this.before,
    required this.onClose,
  });
  final int right, wrong, bestCombo;
  final StreakInfo? before;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = right + wrong;
    final acc = total == 0 ? 0.0 : right / total;
    final info = ref.watch(streakProvider).valueOrNull;

    final wasDone = before?.doneToday ?? (info != null && info.todayCount > total);
    final extended = info != null && info.doneToday && !wasDone;
    final beforeCount = before?.current ?? (info == null ? 0 : math.max(info.current - 1, 0));

    final title = acc >= 0.9
        ? 'بی‌نقص بود!'
        : acc >= 0.6
            ? 'کار عالی‌ای کردید'
            : 'ادامه بدهید، به‌زودی جا می‌افتد';

    Widget streakBlock = const SizedBox.shrink(key: ValueKey('none'));
    if (info != null && extended) {
      streakBlock = StreakCelebration(key: const ValueKey('ext'), info: info, before: beforeCount);
    } else if (info != null && wasDone && info.current > 0) {
      streakBlock = StreakCompact(key: const ValueKey('cmp'), info: info);
    }

    return Stack(children: [
      if (acc >= 0.6 || extended) const Positioned.fill(child: IgnorePointer(child: _Confetti())),
      Center(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            FadeSlideIn(
              child: ProgressRing(
                value: acc,
                size: 170,
                stroke: 15,
                gradient: acc >= 0.6 ? AppColors.goodGradient : AppColors.warmGradient,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(acc >= 0.6 ? Icons.emoji_events_rounded : Icons.trending_up_rounded,
                      size: 34, color: acc >= 0.6 ? AppColors.amber : AppColors.accent),
                  AnimatedCount((acc * 100).round(),
                      suffix: '٪',
                      style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900, height: 1.1)),
                ]),
              ),
            ),
            const SizedBox(height: 20),
            FadeSlideIn(
              index: 1,
              child: Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
            ),
            const SizedBox(height: 4),
            const FadeSlideIn(
              index: 2,
              child: Text('مرور امروز تمام شد', style: TextStyle(color: AppColors.muted)),
            ),
            const SizedBox(height: 18),
            AnimatedSize(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                child: streakBlock,
              ),
            ),
            const SizedBox(height: 14),
            FadeSlideIn(
              index: 3,
              child: Row(children: [
                Expanded(child: _Num(label: 'درست', value: right, color: AppColors.good, icon: Icons.check_rounded)),
                const SizedBox(width: 12),
                Expanded(child: _Num(label: 'اشتباه', value: wrong, color: AppColors.bad, icon: Icons.close_rounded)),
              ]),
            ),
            if (bestCombo >= 3) ...[
              const SizedBox(height: 12),
              FadeSlideIn(
                index: 4,
                child: Pill('بیشترین پشت‌سرهم: ${faNum(bestCombo)}',
                    color: AppColors.amber, icon: Icons.local_fire_department_rounded),
              ),
            ],
            const SizedBox(height: 22),
            FadeSlideIn(index: 5, child: GradientButton(label: 'بازگشت', onPressed: onClose)),
          ]),
        ),
      ),
    ]);
  }
}

class _Num extends StatelessWidget {
  const _Num({required this.label, required this.value, required this.color, required this.icon});
  final String label;
  final int value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Panel(
        borderColor: color.withOpacity(0.35),
        child: Column(children: [
          Icon(icon, color: color),
          const SizedBox(height: 4),
          AnimatedCount(value, style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: color)),
          Text(label, style: const TextStyle(color: AppColors.muted)),
        ]),
      );
}

// ───────────────────────── کاغذرنگی ─────────────────────────

class _Confetti extends StatefulWidget {
  const _Confetti();
  @override
  State<_Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<_Confetti> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..forward();
  final _rnd = math.Random(7);
  late final List<_Piece> _pieces = List.generate(70, (_) => _Piece(_rnd));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(painter: _ConfettiPainter(_pieces, _c.value)),
      );
}

class _Piece {
  _Piece(math.Random r)
      : x = r.nextDouble(),
        delay = r.nextDouble() * 0.35,
        speed = 0.6 + r.nextDouble() * 0.7,
        sway = r.nextDouble() * 40 - 20,
        size = 6 + r.nextDouble() * 7,
        spin = r.nextDouble() * 8,
        color = [
          AppColors.primary,
          AppColors.primary2,
          AppColors.accent,
          AppColors.amber,
          AppColors.good,
        ][r.nextInt(5)];
  final double x, delay, speed, sway, size, spin;
  final Color color;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.pieces, this.t);
  final List<_Piece> pieces;
  final double t;

  @override
  void paint(Canvas canvas, Size s) {
    for (final p in pieces) {
      final lt = ((t - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
      if (lt <= 0) continue;
      final y = -20 + lt * p.speed * (s.height + 60);
      final x = p.x * s.width + math.sin(lt * 6 + p.spin) * p.sway;
      final paint = Paint()..color = p.color.withOpacity((1 - lt * lt).clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(lt * p.spin * 3);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.55), const Radius.circular(2)),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
