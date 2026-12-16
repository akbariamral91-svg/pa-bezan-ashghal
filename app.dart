import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme.dart';
import 'widgets/common.dart';
import 'features/shell.dart';
import 'providers.dart';

class FlashMindApp extends ConsumerStatefulWidget {
  const FlashMindApp({super.key});

  @override
  ConsumerState<FlashMindApp> createState() => _FlashMindAppState();
}

class _FlashMindAppState extends ConsumerState<FlashMindApp> with WidgetsBindingObserver {
  Timer? _midnight;
  Timer? _bootSync;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleMidnight();
    // کارهای سنگین‌تر (اعلان‌ها و منطقه‌ی زمانی) بعد از نمایش کامل برنامه انجام می‌شوند.
    _bootSync = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) ref.read(reminderServiceProvider).sync();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnight?.cancel();
    _bootSync?.cancel();
    super.dispose();
  }

  /// نیمه‌شب شمارنده‌ها و استریک خودکار تازه می‌شوند، بدون اینکه کاربر برنامه را ببندد.
  void _scheduleMidnight() {
    _midnight?.cancel();
    final now = DateTime.now();
    final next = DateTime(now.year, now.month, now.day + 1, 0, 0, 2);
    _midnight = Timer(next.difference(now), () {
      if (!mounted) return;
      _refreshDaily();
      _scheduleMidnight();
    });
  }

  void _refreshDaily() {
    ref.invalidate(statsProvider);
    ref.invalidate(lessonDueCountsProvider);
    ref.invalidate(streakProvider);
    ref.read(reminderServiceProvider).sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshDaily();
      _scheduleMidnight();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(settingsProvider, (_, __) => ref.read(reminderServiceProvider).sync());
    return MaterialApp(
      title: 'FlashMind',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: const Locale('fa', 'IR'),
      supportedLocales: const [Locale('fa', 'IR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: AuroraBackground(child: child ?? const SizedBox.shrink()),
      ),
      home: const HomeShell(),
    );
  }
}
