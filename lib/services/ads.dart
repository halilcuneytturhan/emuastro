import 'dart:async';
import 'dart:io' show Platform;

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../data/sample.dart';
import 'backend.dart';

/// AdMob reklamları (1.3): alt banner + ödüllü reklam (+1 soru hakkı).
///
/// Reklam birim kimlikleri derlemede verilir (Codemagic "emuastro_yayin" grubu):
///   --dart-define=ADMOB_BANNER_IOS=ca-app-pub-…/…
///   --dart-define=ADMOB_REWARDED_IOS=ca-app-pub-…/…
///   (Android için ADMOB_BANNER_ANDROID / ADMOB_REWARDED_ANDROID)
/// Hata ayıklama derlemesinde verilmezse Google'ın test kimlikleri kullanılır;
/// yayın derlemesinde verilmezse reklam hiç gösterilmez (yanlışlıkla test reklamı yayına çıkmaz).
///
/// Premium (abonelik ya da davet bonusu) kullanıcılara reklam gösterilmez.
/// Ödül sunucuda doğrulanır: AdMob, ödülü `admob-reward` Edge Function'a imzalı olarak bildirir
/// (Server-Side Verification); uygulama kendi kendine soru hakkı yazamaz.
class Ads {
  static const _bannerIos = String.fromEnvironment('ADMOB_BANNER_IOS');
  static const _rewardedIos = String.fromEnvironment('ADMOB_REWARDED_IOS');
  static const _bannerAndroid = String.fromEnvironment('ADMOB_BANNER_ANDROID');
  static const _rewardedAndroid = String.fromEnvironment('ADMOB_REWARDED_ANDROID');

  // Google'ın herkese açık test birimleri (yalnız hata ayıklama derlemesinde).
  static const _testBannerIos = 'ca-app-pub-3940256099942544/2435281174';
  static const _testRewardedIos = 'ca-app-pub-3940256099942544/1712485313';
  static const _testBannerAndroid = 'ca-app-pub-3940256099942544/9214589741';
  static const _testRewardedAndroid = 'ca-app-pub-3940256099942544/5224354917';

  /// Günde en fazla kaç ödüllü reklamla soru hakkı alınabilir (sunucuyla aynı).
  static const dailyRewardLimit = 3;

  static bool _started = false;
  static final ready = ValueNotifier<bool>(false);
  static RewardedAd? _rewarded;
  static bool _loadingRewarded = false;

  static bool get _platformOk => !kIsWeb && (Platform.isIOS || Platform.isAndroid);

  static String _pick(String ios, String android, String testIos, String testAndroid) {
    final v = Platform.isIOS ? ios : android;
    if (v.isNotEmpty) return v;
    return kDebugMode ? (Platform.isIOS ? testIos : testAndroid) : '';
  }

  static String get _bannerId =>
      _platformOk ? _pick(_bannerIos, _bannerAndroid, _testBannerIos, _testBannerAndroid) : '';
  static String get _rewardedId =>
      _platformOk ? _pick(_rewardedIos, _rewardedAndroid, _testRewardedIos, _testRewardedAndroid) : '';

  /// Reklam gösterilmeli mi? (Premium'da ve desteklenmeyen platformda hayır.)
  static bool get enabled => ready.value && !(kPaidFeatures && app.premium);

  /// Tanıtım bittikten sonra bir kez çağrılır: AB/İngiltere onayı (UMP), iOS izleme izni (ATT),
  /// sonra SDK başlatma. Hata olursa reklamlar sessizce kapalı kalır.
  static Future<void> init() async {
    if (_started || !_platformOk || _bannerId.isEmpty) return;
    _started = true;
    try {
      await _consent();
      if (!await ConsentInformation.instance.canRequestAds()) return;
      if (Platform.isIOS) {
        final st = await AppTrackingTransparency.trackingAuthorizationStatus;
        if (st == TrackingStatus.notDetermined) {
          // İzin penceresi uygulama etkinken gösterilmeli; kısa gecikme ilk karenin oturmasını bekler.
          await Future<void>.delayed(const Duration(milliseconds: 600));
          await AppTrackingTransparency.requestTrackingAuthorization();
        }
      }
      await MobileAds.instance.initialize();
      ready.value = true;
      _loadRewarded();
    } catch (e) {
      debugPrint('ADS INIT ERROR: $e');
    }
  }

  static Future<void> _consent() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => ConsentForm.loadAndShowConsentFormIfRequired((_) {
        if (!done.isCompleted) done.complete();
      }),
      (_) {
        if (!done.isCompleted) done.complete();
      },
    );
    return done.future;
  }

  /// Ayarlar'dan reklam gizlilik seçeneklerini yeniden açmak gerekiyorsa (AB kullanıcıları).
  static Future<bool> privacyOptionsRequired() async {
    if (!_platformOk) return false;
    try {
      return await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      return false;
    }
  }

  static void showPrivacyOptions() =>
      ConsentForm.showPrivacyOptionsForm((_) {});

  // ---------------- Ödüllü ----------------

  static bool get rewardedReady => enabled && _rewarded != null;

  static void _loadRewarded() {
    if (_loadingRewarded || _rewarded != null || _rewardedId.isEmpty) return;
    _loadingRewarded = true;
    RewardedAd.load(
      adUnitId: _rewardedId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingRewarded = false;
          _rewarded = ad;
          rewardedChanged.value++;
        },
        onAdFailedToLoad: (e) {
          _loadingRewarded = false;
          debugPrint('REWARDED LOAD ERROR: $e');
          // Bir dakika sonra yeniden dene.
          Future.delayed(const Duration(minutes: 1), _loadRewarded);
        },
      ),
    );
  }

  /// Ödüllü reklam yüklendiğinde/kullanıldığında artar (düğmeyi yeniden çizmek için).
  static final rewardedChanged = ValueNotifier<int>(0);

  /// Ödüllü reklamı gösterir. Kullanıcı ödülü hak ederse true döner.
  /// Asıl hak sunucuda, AdMob'un imzalı bildirimiyle verilir (userId = Supabase kullanıcı kimliği).
  static Future<bool> showRewarded() async {
    final ad = _rewarded;
    if (ad == null || !enabled) return false;
    _rewarded = null;
    rewardedChanged.value++;
    final uid = Backend.userId;
    if (uid != null) {
      await ad.setServerSideOptions(ServerSideVerificationOptions(userId: uid, customData: 'question'));
    }
    final done = Completer<bool>();
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _loadRewarded();
        if (!done.isCompleted) done.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _loadRewarded();
        if (!done.isCompleted) done.complete(false);
      },
    );
    await ad.show(onUserEarnedReward: (_, __) => earned = true);
    return done.future;
  }
}

/// Ekranın altına yerleşen uyarlanabilir banner. Premium'da, reklam kapalıyken
/// ya da reklam yüklenemezse hiç yer kaplamaz.
class AdBanner extends StatefulWidget {
  const AdBanner({super.key});
  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  BannerAd? _ad;
  bool _loaded = false;
  bool _requested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  Future<void> _load() async {
    if (_requested || !Ads.enabled || Ads._bannerId.isEmpty) return;
    _requested = true;
    final w = MediaQuery.of(context).size.width.truncate();
    final size = await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(w);
    if (!mounted || size == null) return;
    _ad = BannerAd(
      adUnitId: Ads._bannerId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, e) {
          ad.dispose();
          debugPrint('BANNER LOAD ERROR: $e');
          if (mounted) setState(() => _ad = null);
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: Ads.ready,
      builder: (context, ready, _) {
        if (ready && !_requested) WidgetsBinding.instance.addPostFrameCallback((_) => _load());
        return ListenableBuilder(
          listenable: app,
          builder: (context, _) {
            final ad = _ad;
            if (!Ads.enabled || ad == null || !_loaded) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Center(
                child: SizedBox(
                  width: ad.size.width.toDouble(),
                  height: ad.size.height.toDouble(),
                  child: AdWidget(ad: ad),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
