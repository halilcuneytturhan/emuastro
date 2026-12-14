import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'l10n.dart';
import 'package:flutter/services.dart';

import 'data/sample.dart';
import 'screens/chat.dart';
import 'screens/home.dart';
import 'screens/onboarding.dart';
import 'screens/intro.dart';
import 'screens/daily_cards.dart';
import 'services/notifications.dart';
import 'screens/premium.dart';
import 'services/backend.dart';
import 'screens/profile.dart';
import 'screens/relations.dart';
import 'theme.dart';
import 'widgets/common.dart' show showInfo;
import 'widgets/nav.dart';
import 'widgets/surface.dart';
import 'services/ads.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (d) {
    // ignore: avoid_print
    print('FLUTTERERR ${d.exceptionAsString()}\n${d.stack.toString().split('\n').take(25).join('\n')}');
  };
  await Grain.init();
  DateTime? fixedDay;
  if (kIsWeb) {
    // Karşılaştırma görüntüleri için: ?date=2026-11-25
    fixedDay = DateTime.tryParse(Uri.base.queryParameters['date'] ?? '');
  }
  await app.load(overrideToday: fixedDay);
  // Ağ ve bildirim kurulumu ilk kareyi bekletmesin: arka planda sürer.
  unawaited(Backend.init().then((_) {
    if (kPaidFeatures) Store.init();
    Ads.init();
  }));
  unawaited(Notifications.init().then((_) {
    if (app.onboarded) Notifications.reschedule();
  }));
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const EmuAstroApp());
}

/// Web önizlemede (karşılaştırma ekran görüntüleri için) iPhone güvenli alanını taklit et.
const _simulateInsets = kIsWeb;

class EmuAstroApp extends StatefulWidget {
  const EmuAstroApp({super.key});
  @override
  State<EmuAstroApp> createState() => _EmuAstroAppState();
}

class _EmuAstroAppState extends State<EmuAstroApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    app.addListener(_onApp);
  }

  String _lastMode = app.themeMode;
  String _lastLang = app.lang;
  void _onApp() {
    if (app.themeMode != _lastMode || app.lang != _lastLang) {
      final langChanged = app.lang != _lastLang;
      _lastMode = app.themeMode;
      _lastLang = app.lang;
      setState(() {});
      // Uygulamayı baştan kurmadan tüm ekranları (açık sayfalar dahil) yeni
      // renk/dil ile yeniden çiz; gezinme yığını ve sekme yerinde kalır.
      void mark(Element e) {
        e.markNeedsBuild();
        // shouldRepaint=false olan ressamlar da yeni renkle çizilsin
        if (e is RenderObjectElement) e.renderObject.markNeedsPaint();
        e.visitChildren(mark);
      }
      (context as Element).visitChildren(mark);
      if (langChanged) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          app.relocalize();
          Notifications.reschedule();
        });
      }
    }
  }

  @override
  void didChangePlatformBrightness() {
    if (app.themeMode == 'system') {
      _lastMode = '';
      _onApp();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    app.removeListener(_onApp);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sys = WidgetsBinding.instance.platformDispatcher.platformBrightness;
    final dark = app.themeMode == 'dark' ||
        (app.themeMode == 'system' && sys == Brightness.dark);
    C.dark = dark;
    final sysLang = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    L.en = app.lang == 'en' || (app.lang == 'system' && sysLang != 'tr');
    SystemChrome.setSystemUIOverlayStyle(
        dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark);
    return MaterialApp(
      title: 'EmuAstro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Figtree',
        brightness: dark ? Brightness.dark : Brightness.light,
        scaffoldBackgroundColor: C.page,
        colorScheme: ColorScheme.fromSeed(
            seedColor: C.accent,
            brightness: dark ? Brightness.dark : Brightness.light),
        textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
                foregroundColor: C.accent,
                textStyle: const TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w800, fontSize: 15),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10))),
        textSelectionTheme: TextSelectionThemeData(cursorColor: C.accent),
      ),
      builder: (context, child) {
        if (!_simulateInsets) return child!;
        final mq = MediaQuery.of(context);
        return MediaQuery(
            data: mq.copyWith(
                padding: const EdgeInsets.only(top: 54, bottom: 34),
                viewPadding: const EdgeInsets.only(top: 54, bottom: 34)),
            child: child!);
      },
      home: const _Root(),
    );
  }
}

class _Root extends StatefulWidget {
  const _Root();
  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  // Web karşılaştırma görüntülerinde (?date=) açılış ve tanıtım atlanır.
  final bool _skip = kIsWeb && Uri.base.queryParameters.containsKey('date');
  late bool _introDone = _skip;

  @override
  Widget build(BuildContext context) {
    final Widget child;
    if (!_introDone) {
      child = IntroScreen(
          key: const ValueKey('intro'),
          onFinished: () => setState(() => _introDone = true));
    } else {
      child = KeyedSubtree(key: const ValueKey('app'), child: _main());
    }
    return AnimatedSwitcher(duration: const Duration(milliseconds: 450), child: child);
  }

  Widget _main() {
    final skip = _skip;
    // Veriler silinince (onboarded=false) tanıtım ekranına dönmek için app dinlenir.
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final Widget page = !app.onboarded && !skip
            ? OnboardingScreen(
                key: const ValueKey('onboarding'),
                onDone: () {
                  Notifications.reschedule();
                  setState(() {});
                })
            : const Shell(key: ValueKey('shell'));
        // Hazırlanıyor ekranından ana sayfaya yumuşak geçiş: eski ekran
        // solarken yenisi hafif büyüyerek belirir.
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 900),
          reverseDuration: const Duration(milliseconds: 500),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: ScaleTransition(scale: Tween(begin: .96, end: 1.0).animate(a), child: child),
          ),
          child: page,
        );
      },
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int tab = 0;
  final ctl = List.generate(4, (_) => ScrollController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Günün kartları desteye eklenince Ana Sayfa'ya geç.
    deckArrival.addListener(() {
      if (mounted) setState(() => tab = 0);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final m = app.rewardMessage;
      if (m != null && mounted) {
        app.rewardMessage = null;
        showInfo(context, tr('Seri ödülü'), m);
      }
    });
    // Karşılaştırma için: ?tab=0..3&scroll=300
    if (kIsWeb) {
      final q = Uri.base.queryParameters;
      tab = (int.tryParse(q['tab'] ?? '') ?? 0).clamp(0, 3);
      final sc = double.tryParse(q['scroll'] ?? '');
      if (sc != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          Future.delayed(const Duration(milliseconds: 300), () {
            if (ctl[tab].hasClients) ctl[tab].jumpTo(sc);
          });
        });
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      app.refreshDay();
      // davet ödülü / abonelik süresi değişmiş olabilir
      unawaited(Backend.syncProfile().catchError((_) {}));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _select(int i) {
    if (i == tab && ctl[i].hasClients) {
      ctl[i].animateTo(0,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic);
    }
    setState(() => tab = i);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: tab == 2,
      body: PaperBackground(
        child: Stack(children: [
          ListenableBuilder(
            listenable: app,
            builder: (context, _) => IndexedStack(index: tab, children: [
              HomeScreen(controller: ctl[0]),
              RelationsScreen(controller: ctl[1]),
              ChatScreen(controller: ctl[2]),
              ProfileScreen(controller: ctl[3], openRelations: () => _select(1)),
            ]),
          ),
          // Klavye açıkken alt bar gizlenir; yoksa Sor'da klavyenin üstüne biner.
          if (MediaQuery.viewInsetsOf(context).bottom == 0)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: EmuNavBar(selectedIndex: tab, onSelected: _select),
            ),
          // Günün kartları: kabuğun en üst katmanı
          Positioned.fill(
            child: ValueListenableBuilder<bool>(
              valueListenable: dailyCardsOpen,
              builder: (_, open, __) => IgnorePointer(
                ignoring: !open,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  child: open
                      ? const DailyCardsScreen(key: ValueKey('dc'))
                      : const SizedBox.expand(key: ValueKey('none')),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
