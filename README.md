# Ledgerly

An offline-first expense and balance tracker for Android and iPhone, built with Flutter and GetX.
Ledgerly turns bank and mobile-money SMS (English and Amharic) into per-account balances, a combined total, spending insights and soft budgets. It has no backend: all personal financial data stays on the device.

```
flutter pub get
flutter test          # 29 tests: parser, validator, OTA merge, ingestion pipeline, i18n
flutter run
```

## Folder structure

```
lib/
  main.dart                          GetMaterialApp, initial route (lock → onboarding → shell)
  app/
    bindings/initial_binding.dart    permanent GetxServices in dependency order
    controllers/                     one GetxController per screen + CategoryPromptController
    models/                          SmsTemplate, LedgerTransaction, Account, LedgerCategory, …
    services/
      core/                          PURE Dart, identical on Android & iOS, unit-tested
        template_engine.dart           parse, amounts, sender normalisation, fingerprints
        template_validator.dart        OTA schema/version/regex safety checks
        template_merger.dart           bundled + remote + user merge, conflict detection
        category_suggester.dart        smart category suggestions
        transfer_detector.dart         internal-transfer pairing
        period.dart                    Today / Week / Month / Year ranges
      storage_service.dart           GetStorage (offline, on-device)
      template_service.dart          Git OTA sync + cache + user templates
      ingestion_service.dart         THE pipeline every message goes through
      android_sms_service.dart       Android: live SMS + inbox sync (iOS: "unsupported")
      share_intake_service.dart      share sheet, ledgerly:// deep link, clipboard (both platforms)
      ledger_service.dart            transactions, accounts, balances, totals
      category/sender/review/budget/settings/backup/app_lock/ad services
    routes/  theme/  data/           routes, theme + formatters, defaults, i18n, config
  ui/
    views/                           GetView<…> screens (no StatefulWidget anywhere)
    widgets/                         StatelessWidget components (AdBanner, prompt sheet, …)
assets/templates/baseline_templates.json   bundled, vetted EN/AM templates
docs/ota/                            JSON Schema, example manifest, CI validator
```

## Ingestion: same pipeline on both platforms

```
Android SMS (live / inbox sync) ─┐
iOS / Android Share Sheet ───────┤
ledgerly://import (iOS Shortcuts)├─► IngestionService.ingest()
Paste / Simulator ───────────────┘     whitelist gate → duplicate guard (fingerprint + provider/reference)
                                       → template parse ─(no match)→ Needs Review queue
                                       → account + balance (never overwritten by older SMS)
                                       → transfer pairing → category suggestion → category prompt
```

* **Android:** the app requests `READ_SMS` and `RECEIVE_SMS` at runtime, after an in-app explanation. It parses live SMS while the app is running. On every launch it runs an incremental inbox sync, which catches SMS that arrived while the app was closed, so no background isolate is needed. The first sync imports the last 90 days in bulk: confident category suggestions are applied automatically, and the rest go to "Categorize N".
* **iOS:** apps can't read SMS on iOS, so there are three ways to bring messages in, all using the same engine:
  1. **Share Sheet.** This needs a Share Extension (see below).
  2. **Shortcuts automation.** Automation → Message → Sender is your bank → Run Immediately → *Open URL* `ledgerly://import?sender=CBE&text=<URL-encoded Message>`. New bank SMS are then imported with almost no manual work.
  3. **Paste.** Use the clipboard button on Home, or the Simulator screen.

### iOS Share Extension (one-time Xcode setup)
`receive_sharing_intent` needs a Share Extension target, and Xcode has to create it:
1. Open `ios/Runner.xcworkspace`, then File → New → Target → **Share Extension**, named `Share Extension`.
2. Add the App Group `group.com.biruk.ledgerly` to both Runner and Share Extension. It must match `AppGroupId` in `Info.plist`.
3. Replace the extension's `ShareViewController.swift` with the `RSIShareViewController` subclass from the [receive_sharing_intent README](https://pub.dev/packages/receive_sharing_intent). Set `NSExtensionActivationSupportsText` to `true` in the extension's Info.plist.
4. In the `Podfile`, add `target 'Share Extension' do inherit! :search_paths end`.

Until you do this, the app still works: `ShareIntakeService` catches `MissingPluginException`, and the Shortcuts and paste paths keep working.

## Git-backed OTA templates

1. Create a public repo (for example `ledgerly-templates`) containing a `manifest.json` that follows `docs/ota/template_schema.json`. Start from `docs/ota/manifest.example.json`.
2. Build with `--dart-define=TEMPLATE_MANIFEST_URL=https://raw.githubusercontent.com/<org>/ledgerly-templates/main/manifest.json`.
3. For every edit, bump `manifestVersion`, plus the `version` of each template you changed. Add CI to that repo:
   `dart run docs/ota/validate_manifest.dart manifest.json` (run from an app checkout). It exits non-zero if the app would reject the manifest or skip any template.

What the app guarantees:
* It fetches over HTTPS only, with a 12 s timeout and a 1 MiB payload cap.
* It rejects the whole manifest on a newer `schemaVersion`, an unmet `minAppVersion`/`maxAppVersion`, a non-JSON body, or zero valid templates. When that happens, the cached or bundled set stays active.
* It drops individual templates with a bad id, an uncompilable regex, inline `(?i)` flags, nested quantifiers (ReDoS shapes), a missing amount, or a `sample` they can't parse. Skipped templates are listed in the Templates screen.
* Merge precedence is **user > remote > bundled**. A remote template replaces a bundled one only when its version is ≥ the bundled version, so a stale cache never beats a newer app.
* Editing a built-in template creates a user copy (`user_<id>`, `overridesId`, `baseVersion`). Remote updates never overwrite it. When upstream moves past `baseVersion`, the Templates screen offers **Keep mine / Use updated**.
* It refreshes in the background on launch at most every 12 h (toggle in Settings). A manual "Check for template updates" is also in Settings. When templates change, the Needs Review queue is re-parsed automatically.

## Play Store: SMS permissions
`READ_SMS`/`RECEIVE_SMS` are restricted permissions. Before release you must:
* Submit the **Permissions Declaration Form**. "SMS-based money management" is one of Google's listed exception use cases, but approval isn't guaranteed, so check the current policy.
* Provide a privacy policy and in-app prominent disclosure. Onboarding and the SMS Access screen explain that only whitelisted senders are read and nothing leaves the device.
* Fallback: if Google refuses, ship a build without these permissions (`tools:node="remove"` in the manifest). The share, deep-link and paste paths give the same functionality, as on iOS.

## Ads (google_mobile_ads)
* `AdService` handles UMP consent, then initialises the SDK. The `canShowAds` gate is shared by all banners. "Ad privacy choices" appears in Settings when the user's region requires it.
* `AdBanner` sits at the bottom of **secondary** screens only: Transactions, Insights, senders, templates, categories, budgets and Needs Review. It collapses until an ad has loaded and is separated from content by a divider.
* There are **no ads** on the Home balance hero, the Category Prompt sheet, the lock screen, onboarding, or the editor and simulator forms.
* Release checklist: replace the test App IDs in `AndroidManifest.xml` and `Info.plist`, and pass `--dart-define=ADMOB_BANNER_ANDROID=… ADMOB_BANNER_IOS=…`. Publish `app-ads.txt` at the root of the developer website listed in your Play and App Store pages (`google.com, pub-XXXXXXXXXXXXXXXX, DIRECT, f08c47fec0942fa0`). Complete the Data safety section (ads SDK: device identifiers) and App Privacy details.

## Privacy
* Data is stored on-device in GetStorage, with no server. Android cloud and device-transfer backup is disabled (`data_extraction_rules.xml`), so backups only happen through the user's explicit JSON export.
* App lock uses a 4-digit PIN, stored as a salted SHA-256 hash, plus optional biometrics. It relocks after 30 s in the background, and repeated wrong PINs trigger an exponential lockout.
* The CSV export guards against formula injection. Restore validates the backup before touching any live data.

## Before release
* **Verify the bundled templates against real SMS.** The formats in `baseline_templates.json` are modelled on common CBE / telebirr / Awash / BoA messages and have not been checked against real ones. Every template has a `sample`, and `flutter test` checks that it parses.
* Totals add balances across accounts with no currency conversion. Accounts in a different currency, such as USD, are shown in their own currency.
* GetStorage keeps whole lists in memory. That suits personal volumes (thousands of transactions). Move `LedgerService` to sqflite if you need far more.
