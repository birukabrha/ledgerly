import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/services/app_lock_service.dart';

class SecurityView extends GetView<AppLockService> {
  const SecurityView({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('app_lock'.tr)),
        body: Obx(() => ListView(padding: const EdgeInsets.all(16), children: [
              Card(
                child: Column(children: [
                  SwitchListTile(
                    secondary: const Icon(Icons.pin_outlined),
                    title: Text('pin_lock'.tr),
                    subtitle: Text('pin_lock_hint'.tr),
                    value: controller.enabled.value,
                    onChanged: (v) {
                      if (v) {
                        Get.toNamed(Routes.lock, arguments: {'setup': true});
                      } else {
                        controller.disable();
                      }
                    },
                  ),
                  if (controller.enabled.value)
                    ListTile(
                      leading: const Icon(Icons.password),
                      title: Text('change_pin'.tr),
                      onTap: () => Get.toNamed(Routes.lock, arguments: {'setup': true}),
                    ),
                  SwitchListTile(
                    secondary: const Icon(Icons.fingerprint),
                    title: Text('biometrics'.tr),
                    subtitle: Text(controller.biometricAvailable.value
                        ? 'biometrics_hint'.tr
                        : 'biometrics_unavailable'.tr),
                    value: controller.biometricEnabled.value,
                    onChanged: controller.enabled.value && controller.biometricAvailable.value
                        ? controller.setBiometric
                        : null,
                  ),
                ]),
              ),
              const SizedBox(height: 16),
              Text('privacy_note'.tr, style: Theme.of(context).textTheme.bodySmall),
            ])),
      );
}
