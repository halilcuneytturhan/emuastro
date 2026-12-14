import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../data/sample.dart' show app, kPaidFeatures;
import 'backend.dart';

/// Ödüllü reklam: Sor'da hak bitince izlenir, +1 soru verir (günde en fazla kAdQuestionsPerDay).
/// Ödülü sunucu yazar: Google reklam bitince admob-ssv fonksiyonunu imzalı çağırır.
/// Reklamlar kişiselleştirilmez (npa=1); takip izni (ATT) istenmez.
class Ads {
  // Gerçek birim kimlikleri build'de --dart-define ile gelir (Codemagic: ADMOB_REWARDED_IOS).
  // Debug'da Google test kimlikleri; release'te kimlik yoksa reklam tamamen kapalı (düğme görünmez).
  // iOS App ID'yi Codemagic Info.plist'e yazar; Android App ID manifest'te (şimdilik test).
  static const _iosEnv = String.fromEnvironment('ADMOB_REWARDED_IOS');
  static const _androidEnv = String.fromEnvironment('ADMOB_REWARDED_ANDROID');
  static const _iosTest = 'ca-app-pub-3940256099942544/1712485313';
  static const _androidTest = 'ca-app-pub-3940256099942544/5224354917';

  static String get _unit {
    final env = Platform.isIOS ? _iosEnv : _androidEnv;
    if (env.isNotEmpty) return env;
    return kReleaseMode ? '' : (Platform.isIOS ? _iosTest : _androidTest);
  }

  static bool get supported =>
      !kIsWeb && (Platform.isIOS || Platform.isAndroid) && Backend.enabled && _unit.isNotEmpty;

  static bool _ready = false;
  static RewardedAd? _ad;
  static bool _loading = false;

  static const _request = AdRequest(nonPersonalizedAds: true);

  static Future<void> init() async {
    if (!supported || _ready) return;
    try {
      await MobileAds.instance.initialize();
      _ready = true;
      preload();
    } catch (e) {
      debugPrint('Ads.init: $e');
    }
  }

  /// Bir sonraki reklamı önceden yükler; böylece düğmeye basınca beklemeden açılır.
  static void preload() {
    if (!_ready || _ad != null || _loading) return;
    _loading = true;
    RewardedAd.load(
      adUnitId: _unit,
      request: _request,
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _loading = false;
          _ad = ad;
        },
        onAdFailedToLoad: (e) {
          _loading = false;
          debugPrint('Ads.load: $e');
        },
      ),
    );
  }

  /// Reklamı gösterir. Kullanıcı sonuna kadar izlerse true döner.
  /// Ödül sunucuya Google üzerinden ulaşır; çağıran taraf soruyu yeniden gönderirken
  /// sunucu ödülü henüz yazmamışsa kısa aralıklarla tekrar dener.
  static Future<bool> show() async {
    if (!_ready) await init();
    if (_ad == null) {
      preload();
      // Yükleme sürüyorsa en fazla 8 sn bekle.
      for (var i = 0; i < 16 && _ad == null && _loading; i++) {
        await Future.delayed(const Duration(milliseconds: 500));
      }
    }
    final ad = _ad;
    if (ad == null) return false;
    _ad = null;
    final adId = ad.responseInfo?.responseId;
    final uid = Backend.userId;
    if (uid != null) {
      await ad.setServerSideOptions(ServerSideVerificationOptions(userId: uid));
    }
    final done = Completer<bool>();
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        preload();
        if (!done.isCompleted) done.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (a, e) {
        a.dispose();
        preload();
        if (!done.isCompleted) done.complete(false);
      },
    );
    await ad.show(onUserEarnedReward: (_, _) => earned = true);
    final ok = await done.future;
    // Google SSV gecikebilir ya da hiç gelmeyebilir: ödülü uygulama da ister (sunucu tekrarı ve üst sınırı kontrol eder).
    if (ok) {
      try {
        await Backend.claimAd(adId);
      } catch (e) {
        debugPrint('Ads.claim: $e');
      }
    }
    return ok;
  }

  // ---- Geçiş reklamı (paylaşırken). AdMob'da birim "yalnız görüntülü" (videosuz) ayarlı olmalı. ----
  static const _iosInterEnv = String.fromEnvironment('ADMOB_INTERSTITIAL_IOS');
  static const _androidInterEnv = String.fromEnvironment('ADMOB_INTERSTITIAL_ANDROID');
  static const _iosInterTest = 'ca-app-pub-3940256099942544/4411468910';
  static const _androidInterTest = 'ca-app-pub-3940256099942544/1033173712';
  static DateTime? _lastInter;

  static String get _interUnit {
    if (kIsWeb || !(Platform.isIOS || Platform.isAndroid)) return '';
    final env = Platform.isIOS ? _iosInterEnv : _androidInterEnv;
    if (env.isNotEmpty) return env;
    return kReleaseMode ? '' : (Platform.isIOS ? _iosInterTest : _androidInterTest);
  }

  /// Paylaşmadan önce geçiş reklamı. Premium'da, birim yoksa ya da son 3 dakikada gösterildiyse atlanır.
  /// Reklam yüklenemezse paylaşım beklemez (en fazla ~4 sn).
  static Future<void> showInterstitial() async {
    if ((kPaidFeatures && app.premium) || _interUnit.isEmpty) return;
    if (_lastInter != null && DateTime.now().difference(_lastInter!) < const Duration(minutes: 3)) return;
    if (!_ready) await init();
    if (!_ready) return;
    final loaded = Completer<InterstitialAd?>();
    InterstitialAd.load(
      adUnitId: _interUnit,
      request: _request,
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => loaded.isCompleted ? ad.dispose() : loaded.complete(ad),
        onAdFailedToLoad: (e) {
          debugPrint('Ads.inter: $e');
          if (!loaded.isCompleted) loaded.complete(null);
        },
      ),
    );
    final ad = await loaded.future.timeout(const Duration(seconds: 4), onTimeout: () => null);
    if (ad == null) return;
    final done = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        if (!done.isCompleted) done.complete();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        if (!done.isCompleted) done.complete();
      },
    );
    _lastInter = DateTime.now();
    await ad.show();
    await done.future;
  }
}
