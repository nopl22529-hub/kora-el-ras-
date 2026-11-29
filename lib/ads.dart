import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// AdMob integration using Google TEST ad unit IDs.
/// Replace these with your own AdMob IDs to earn revenue (see README).
class AdsService {
  static bool _initialized = false;

  static String get bannerId {
    if (defaultTargetPlatform == TargetPlatform.iOS) return 'ca-app-pub-3940256099942544/2934735716';
    return 'ca-app-pub-3940256099942544/6300978111'; // Android test banner
  }

  static String get interstitialId {
    if (defaultTargetPlatform == TargetPlatform.iOS) return 'ca-app-pub-3940256099942544/4411468910';
    return 'ca-app-pub-3940256099942544/1033173712'; // Android test interstitial
  }

  static String get rewardedId {
    if (defaultTargetPlatform == TargetPlatform.iOS) return 'ca-app-pub-3940256099942544/1712485313';
    return 'ca-app-pub-3940256099942544/5224354917'; // Android test rewarded
  }

  static bool get _supported => !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  static Future<void> init() async {
    if (!_supported || _initialized) return;
    try {
      await MobileAds.instance.initialize();
      _initialized = true;
    } catch (_) {
      // Ads must never crash the game.
    }
  }

  static Future<void> showInterstitial() async {
    if (!_supported) return;
    try {
      await InterstitialAd.load(
        adUnitId: interstitialId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            ad.fullScreenContentCallback = FullScreenContentCallback(
              onAdDismissedFullScreenContent: (ad) => ad.dispose(),
              onAdFailedToShowFullScreenContent: (ad, err) => ad.dispose(),
            );
            ad.show();
          },
          onAdFailedToLoad: (_) {},
        ),
      );
    } catch (_) {}
  }

  static Future<void> showRewarded({required void Function() onReward}) async {
    if (!_supported) {
      onReward(); // Desktop/web fallback so the flow still works in testing.
      return;
    }
    try {
      await RewardedAd.load(
        adUnitId: rewardedId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            ad.fullScreenContentCallback = FullScreenContentCallback(
              onAdDismissedFullScreenContent: (ad) => ad.dispose(),
              onAdFailedToShowFullScreenContent: (ad, err) => ad.dispose(),
            );
            ad.show(onUserEarnedReward: (ad, reward) => onReward());
          },
          onAdFailedToLoad: (_) {},
        ),
      );
    } catch (_) {}
  }
}

class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});
  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    if (AdsService._supported) {
      try {
        _ad = BannerAd(
          adUnitId: AdsService.bannerId,
          size: AdSize.banner,
          request: const AdRequest(),
          listener: BannerAdListener(
            onAdLoaded: (_) { if (mounted) setState(() => _loaded = true); },
            onAdFailedToLoad: (ad, err) => ad.dispose(),
          ),
        )..load();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded || _ad == null) return const SizedBox.shrink();
    return SizedBox(
      width: _ad!.size.width.toDouble(),
      height: _ad!.size.height.toDouble(),
      child: AdWidget(ad: _ad!),
    );
  }
}
