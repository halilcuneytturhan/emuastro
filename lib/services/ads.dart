import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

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
    return done.future;
  }
}
