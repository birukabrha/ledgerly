import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'app/bindings/initial_binding.dart';
import 'app/controllers/category_prompt_controller.dart';
import 'app/data/translations.dart';
import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';
import 'app/services/app_lock_service.dart';
import 'app/services/settings_service.dart';
import 'app/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Edge-to-edge: the glass backdrop runs behind the status and nav bars.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarContrastEnforced: false,
  ));
  await InitialBinding.init();
  runApp(const LedgerlyApp());
}

class LedgerlyApp extends StatelessWidget {
  const LedgerlyApp({super.key});

  static const _textScale = 0.92;

  String _initialRoute() {
    if (Get.find<AppLockService>().locked.value) return Routes.lock;
    if (!Get.find<SettingsService>().onboarded.value) return Routes.onboarding;
    return Routes.shell;
  }

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<SettingsService>();
    return GetMaterialApp(
      title: 'Ledgerly',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: settings.themeMode.value,
      translations: AppTranslations(),
      locale: settings.locale,
      fallbackLocale: const Locale('en', 'US'),
      initialRoute: _initialRoute(),
      // App-wide text size: 92% of the design sizes, on top of the user's
      // system font-size setting.
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final system = mq.textScaler.scale(14) / 14;
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(system * _textScale)),
          child: child!,
        );
      },
      getPages: AppPages.pages,
      defaultTransition: Transition.native,
      // Category prompts wait until the shell is on screen (never over the
      // lock screen, onboarding, or a form).
      routingCallback: (r) {
        if (r?.current == Routes.shell) {
          Future.delayed(const Duration(milliseconds: 350),
              () => Get.find<CategoryPromptController>().maybeShow());
        }
      },
    );
  }
}
