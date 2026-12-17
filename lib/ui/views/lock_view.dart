import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../app/controllers/lock_controller.dart';
import '../../app/theme/app_theme.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';

/// PIN pad (unlock or set-up). Ad-free; back is blocked while unlocking.
class LockView extends GetView<LockController> {
  const LockView({super.key});

  Widget _key(BuildContext context, String label, VoidCallback? onTap, {IconData? icon}) {
    final g = Glass.of(context);
    return Padding(
      padding: const EdgeInsets.all(9),
      child: Pressable(
        scale: 0.9,
        child: Material(
          color: icon != null ? Colors.transparent : g.fill,
          shape: CircleBorder(side: BorderSide(color: icon != null ? Colors.transparent : g.border)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap == null
                ? null
                : () {
                    HapticFeedback.lightImpact();
                    onTap();
                  },
            child: SizedBox(
              width: 74,
              height: 74,
              child: Center(
                child: icon != null
                    ? Icon(icon, size: 28)
                    : Text(label, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 28)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: controller.setupMode,
        child: GlassScaffold(
          appBar: controller.setupMode ? AppBar() : null,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                child: Obx(() => Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          gradient: AppColors.heroGradient,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(color: AppColors.indigo.withValues(alpha: 0.2), blurRadius: 18),
                          ],
                        ),
                        child: const Icon(Icons.lock_rounded, size: 34, color: Colors.white),
                      ),
                      const SizedBox(height: 18),
                      Text(controller.title, style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 22),
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        for (var i = 0; i < LockController.pinLength; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            curve: Curves.easeOutBack,
                            margin: const EdgeInsets.symmetric(horizontal: 9),
                            width: i < controller.pin.value.length ? 18 : 14,
                            height: i < controller.pin.value.length ? 18 : 14,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: i < controller.pin.value.length ? AppColors.heroGradient : null,
                              color: i < controller.pin.value.length ? null : Glass.of(context).fillStrong,
                              border: Border.all(color: Glass.of(context).border),
                              boxShadow: i < controller.pin.value.length
                                  ? [BoxShadow(color: AppColors.indigo.withValues(alpha: 0.23), blurRadius: 6)]
                                  : null,
                            ),
                          ),
                      ]),
                      SizedBox(
                        height: 36,
                        child: Center(
                          child: Text(controller.error.value ?? '',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: AppColors.debit, fontWeight: FontWeight.w700)),
                        ),
                      ),
                      for (final row in const [['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9']])
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          for (final d in row) _key(context, d, () => controller.digit(d)),
                        ]),
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        !controller.setupMode && controller.lock.biometricEnabled.value
                            ? _key(context, '', controller.tryBiometric, icon: Icons.fingerprint_rounded)
                            : const SizedBox(width: 92),
                        _key(context, '0', () => controller.digit('0')),
                        _key(context, '', controller.backspace, icon: Icons.backspace_rounded),
                      ]),
                    ])),
              ),
            ),
          ),
        ),
      );
}
