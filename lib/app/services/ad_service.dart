import 'dart:async';

import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../data/app_config.dart';

/// Central AdMob lifecycle: UMP consent, SDK init, and a single gate
/// ([canShowAds]) every banner checks before loading.
///
/// Placement policy (enforced by where `AdBanner` is used):
///  * Banners sit at the bottom of SECONDARY screens only (transactions list,
///    insights, settings sub-screens).
///  * Never on the Home balance hero, the Category Prompt sheet, the lock
///    screen, onboarding or any form with primary actions near the ad.
class AdService extends GetxService {
  final sdkReady = false.obs;
  final canShowAds = false.obs;
  final privacyOptionsRequired = false.obs;

  Future<AdService> init() async {
    if (!AppConfig.adsEnabled) return this;
    // Consent first (GDPR/UK/etc.). Non-blocking for app startup.
    unawaited(_gatherConsentAndInit());
    return this;
  }

  Future<void> _gatherConsentAndInit() async {
    final completer = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
        completer.complete();
      },
      (_) => completer.complete(),
    );
    await completer.future.timeout(const Duration(seconds: 15), onTimeout: () {});
    try {
      privacyOptionsRequired.value =
          await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() ==
              PrivacyOptionsRequirementStatus.required;
      if (!await ConsentInformation.instance.canRequestAds()) return;
      await MobileAds.instance.initialize();
      sdkReady.value = true;
      canShowAds.value = true;
    } catch (_) {
      canShowAds.value = false;
    }
  }

  /// Lets users revisit their ad privacy choices (Settings → Ad privacy).
  Future<void> showPrivacyOptions() async {
    await ConsentForm.showPrivacyOptionsForm((_) {});
  }

  BannerAd createBanner({
    required AdSize size,
    required void Function(Ad) onLoaded,
    required void Function(Ad, LoadAdError) onFailed,
  }) =>
      BannerAd(
        adUnitId: AppConfig.bannerAdUnitId,
        size: size,
        request: const AdRequest(),
        listener: BannerAdListener(onAdLoaded: onLoaded, onAdFailedToLoad: onFailed),
      );
}
