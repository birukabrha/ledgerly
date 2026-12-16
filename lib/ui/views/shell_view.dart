import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/shell_controller.dart';
import 'home_view.dart';
import 'insights_view.dart';
import 'settings_view.dart';
import 'transactions_view.dart';

class ShellView extends GetView<ShellController> {
  const ShellView({super.key});

  @override
  Widget build(BuildContext context) => Obx(() => Scaffold(
        body: IndexedStack(
          index: controller.tab.value,
          children: const [HomeView(), TransactionsView(), InsightsView(), SettingsView()],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: controller.tab.value,
          onDestinationSelected: controller.go,
          destinations: [
            NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: 'home'.tr),
            NavigationDestination(icon: const Icon(Icons.receipt_long_outlined), selectedIcon: const Icon(Icons.receipt_long), label: 'transactions'.tr),
            NavigationDestination(icon: const Icon(Icons.insights_outlined), selectedIcon: const Icon(Icons.insights), label: 'insights'.tr),
            NavigationDestination(icon: const Icon(Icons.settings_outlined), selectedIcon: const Icon(Icons.settings), label: 'settings'.tr),
          ],
        ),
      ));
}
