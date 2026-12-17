import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/services/app_lock_service.dart';
import '../../app/theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';

class SecurityView extends GetView<AppLockService> {
  const SecurityView({super.key});

  void _togglePin(bool v) {
    if (v) {
      Get.toNamed(Routes.lock, arguments: {'setup': true});
    } else {
      controller.disable();
    }
  }

  @override
  Widget build(BuildContext context) => GlassScaffold(
        appBar: AppBar(title: Text('app_lock'.tr)),
        body: Obx(() {
          final bioUsable = controller.enabled.value && controller.biometricAvailable.value;
          return ListView(padding: const EdgeInsets.all(16), children: [
            FadeSlideIn(
              child: Center(
                child: Container(
                  width: 84,
                  height: 84,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    gradient: AppColors.heroGradient,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [BoxShadow(color: AppColors.indigo.withValues(alpha: 0.18), blurRadius: 18)],
                  ),
                  child: Icon(
                    controller.enabled.value ? Icons.lock_rounded : Icons.lock_open_rounded,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              index: 1,
              child: GlassGroup(children: [
                GlassTile(
                  icon: Icons.pin_rounded,
                  color: AppColors.indigo,
                  title: 'pin_lock'.tr,
                  subtitle: 'pin_lock_hint'.tr,
                  trailing: Switch(value: controller.enabled.value, onChanged: _togglePin),
                  onTap: () => _togglePin(!controller.enabled.value),
                ),
                if (controller.enabled.value)
                  GlassTile(
                    icon: Icons.password_rounded,
                    color: AppColors.violet,
                    title: 'change_pin'.tr,
                    chevron: true,
                    onTap: () => Get.toNamed(Routes.lock, arguments: {'setup': true}),
                  ),
                GlassTile(
                  icon: Icons.fingerprint_rounded,
                  color: AppColors.credit,
                  title: 'biometrics'.tr,
                  subtitle: controller.biometricAvailable.value ? 'biometrics_hint'.tr : 'biometrics_unavailable'.tr,
                  trailing: Switch(
                    value: controller.biometricEnabled.value,
                    onChanged: bioUsable ? controller.setBiometric : null,
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            FadeSlideIn(
              index: 2,
              child: GlassCard(
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const IconBubble(Icons.shield_rounded, color: AppColors.credit, size: 34),
                  const SizedBox(width: 12),
                  Expanded(child: Text('privacy_note'.tr, style: Theme.of(context).textTheme.bodySmall)),
                ]),
              ),
            ),
          ]);
        }),
      );
}
