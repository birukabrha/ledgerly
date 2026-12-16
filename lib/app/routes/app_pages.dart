import 'package:get/get.dart';

import '../../ui/views/budgets_view.dart';
import '../../ui/views/categories_view.dart';
import '../../ui/views/lock_view.dart';
import '../../ui/views/onboarding_view.dart';
import '../../ui/views/review_view.dart';
import '../../ui/views/security_view.dart';
import '../../ui/views/senders_view.dart';
import '../../ui/views/shell_view.dart';
import '../../ui/views/simulator_view.dart';
import '../../ui/views/sms_source_view.dart';
import '../../ui/views/template_editor_view.dart';
import '../../ui/views/templates_view.dart';
import '../../ui/views/transaction_detail_view.dart';
import '../controllers/budgets_controller.dart';
import '../controllers/categories_controller.dart';
import '../controllers/home_controller.dart';
import '../controllers/insights_controller.dart';
import '../controllers/lock_controller.dart';
import '../controllers/onboarding_controller.dart';
import '../controllers/review_controller.dart';
import '../controllers/senders_controller.dart';
import '../controllers/settings_controller.dart';
import '../controllers/shell_controller.dart';
import '../controllers/simulator_controller.dart';
import '../controllers/template_editor_controller.dart';
import '../controllers/templates_controller.dart';
import '../controllers/transaction_detail_controller.dart';
import '../controllers/transactions_controller.dart';
import 'app_routes.dart';

class AppPages {
  static final pages = <GetPage>[
    GetPage(
      name: Routes.shell,
      page: () => const ShellView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => ShellController());
        Get.lazyPut(() => HomeController());
        Get.lazyPut(() => TransactionsController());
        Get.lazyPut(() => InsightsController());
        Get.lazyPut(() => SettingsController());
      }),
    ),
    GetPage(
      name: Routes.onboarding,
      page: () => const OnboardingView(),
      binding: BindingsBuilder.put(() => OnboardingController()),
    ),
    GetPage(
      name: Routes.lock,
      page: () => const LockView(),
      binding: BindingsBuilder(() => Get.lazyPut(() => LockController())),
      transition: Transition.fadeIn,
    ),
    GetPage(
      name: Routes.transactionDetail,
      page: () => const TransactionDetailView(),
      binding: BindingsBuilder(() => Get.lazyPut(() => TransactionDetailController())),
    ),
    GetPage(
      name: Routes.senders,
      page: () => const SendersView(),
      binding: BindingsBuilder(() => Get.lazyPut(() => SendersController())),
    ),
    GetPage(
      name: Routes.templates,
      page: () => const TemplatesView(),
      binding: BindingsBuilder(() => Get.lazyPut(() => TemplatesController())),
    ),
    GetPage(
      name: Routes.templateEditor,
      page: () => const TemplateEditorView(),
      binding: BindingsBuilder(() => Get.lazyPut(() => TemplateEditorController())),
    ),
    GetPage(
      name: Routes.categories,
      page: () => const CategoriesView(),
      binding: BindingsBuilder(() => Get.lazyPut(() => CategoriesController())),
    ),
    GetPage(
      name: Routes.budgets,
      page: () => const BudgetsView(),
      binding: BindingsBuilder(() => Get.lazyPut(() => BudgetsController())),
    ),
    GetPage(
      name: Routes.simulator,
      page: () => const SimulatorView(),
      binding: BindingsBuilder(() => Get.lazyPut(() => SimulatorController())),
    ),
    GetPage(
      name: Routes.review,
      page: () => const ReviewView(),
      binding: BindingsBuilder(() => Get.lazyPut(() => ReviewController())),
    ),
    GetPage(name: Routes.security, page: () => const SecurityView()),
    GetPage(name: Routes.smsSource, page: () => const SmsSourceView()),
  ];
}
