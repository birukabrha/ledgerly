import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../app/data/app_config.dart';
import '../../app/services/ad_service.dart';

/// Owns one BannerAd for the lifetime of the widget that created it.
class BannerAdController extends GetxController {
  final AdService _ads = Get.find();
  BannerAd? ad;
  final loaded = false.obs;
  bool _requested = false;

  Future<void> load(int width) async {
    if (_requested || !_ads.canShowAds.value) return;
    _requested = true;
    final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width) ??
        AdSize.banner;
    ad = _ads.createBanner(
      size: size,
      onLoaded: (_) => loaded.value = true,
      onFailed: (a, _) {
        a.dispose();
        ad = null;
        loaded.value = false;
      },
    )..load();
  }

  @override
  void onClose() {
    ad?.dispose();
    super.onClose();
  }
}

/// Bottom-of-screen banner for SECONDARY screens only. Collapses to nothing
/// until an ad is actually loaded (no layout jump into tappable content), and
/// is separated from content by a divider + padding to avoid accidental taps.
class AdBanner extends StatelessWidget {
  const AdBanner({super.key});

  @override
  Widget build(BuildContext context) {
    if (!AppConfig.adsEnabled) return const SizedBox.shrink();
    final ads = Get.find<AdService>();
    return GetBuilder<BannerAdController>(
      init: BannerAdController(),
      global: false,
      builder: (c) => Obx(() {
        if (!ads.canShowAds.value) return const SizedBox.shrink();
        final width = MediaQuery.sizeOf(context).width.truncate();
        WidgetsBinding.instance.addPostFrameCallback((_) => c.load(width));
        final ad = c.ad;
        if (!c.loaded.value || ad == null) return const SizedBox.shrink();
        return SafeArea(
          top: false,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: SizedBox(
                width: ad.size.width.toDouble(),
                height: ad.size.height.toDouble(),
                child: AdWidget(ad: ad),
              ),
            ),
          ]),
        );
      }),
    );
  }
}
