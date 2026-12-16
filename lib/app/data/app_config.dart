import 'dart:io' show Platform;

/// Build-time configuration. Override with --dart-define for release builds:
///   flutter build appbundle \
///     --dart-define=TEMPLATE_MANIFEST_URL=`https://raw.githubusercontent.com/<org>/ledgerly-templates/main/manifest.json` \
///     --dart-define=ADMOB_BANNER_ANDROID=ca-app-pub-xxx/yyy \
///     --dart-define=ADMOB_BANNER_IOS=ca-app-pub-xxx/zzz
class AppConfig {
  AppConfig._();

  static const String appVersion = '1.0.0';

  /// Highest OTA template schema this build understands.
  static const int supportedTemplateSchema = 1;

  static const String templateManifestUrl = String.fromEnvironment(
    'TEMPLATE_MANIFEST_URL',
    defaultValue:
        'https://raw.githubusercontent.com/ledgerly-app/ledgerly-templates/main/manifest.json',
  );

  /// Background refresh is skipped if the last successful check is newer than this.
  static const Duration templateRefreshInterval = Duration(hours: 12);
  static const Duration networkTimeout = Duration(seconds: 12);

  /// Hard limits protecting the regex engine from hostile/accidental remote edits.
  static const int maxRegexLength = 600;
  static const int maxSmsLength = 2000;
  static const int maxRemoteTemplates = 500;
  static const int maxRemotePayloadBytes = 1024 * 1024;

  /// How far back the first Android inbox sync looks.
  static const Duration initialInboxLookback = Duration(days: 90);

  /// Window for pairing a debit in one account with a credit in another.
  static const Duration transferPairWindow = Duration(hours: 2);

  /// Lock again after the app has been in background this long.
  static const Duration relockAfter = Duration(seconds: 30);

  static const bool adsEnabled =
      bool.fromEnvironment('ADS_ENABLED', defaultValue: true);

  // Google's public TEST ad unit IDs. Real IDs must be injected for release.
  static const String _testBannerAndroid = 'ca-app-pub-3940256099942544/9214589741';
  static const String _testBannerIos = 'ca-app-pub-3940256099942544/2435281174';

  static String get bannerAdUnitId {
    if (Platform.isAndroid) {
      return const String.fromEnvironment('ADMOB_BANNER_ANDROID',
          defaultValue: _testBannerAndroid);
    }
    return const String.fromEnvironment('ADMOB_BANNER_IOS',
        defaultValue: _testBannerIos);
  }
}
