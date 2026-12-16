import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/lock_controller.dart';

/// PIN pad (unlock or set-up). Ad-free; back is blocked while unlocking.
class LockView extends GetView<LockController> {
  const LockView({super.key});

  Widget _key(BuildContext context, String label, VoidCallback? onTap, {IconData? icon}) => SizedBox(
        width: 76,
        height: 76,
        child: TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(shape: const CircleBorder()),
          child: icon != null ? Icon(icon, size: 26) : Text(label, style: Theme.of(context).textTheme.headlineSmall),
        ),
      );

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: controller.setupMode,
        child: Scaffold(
          appBar: controller.setupMode ? AppBar() : null,
          body: SafeArea(
            child: Center(
              child: Obx(() => Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.lock_outline, size: 40, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(height: 12),
                    Text(controller.title, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 20),
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      for (var i = 0; i < LockController.pinLength; i++)
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < controller.pin.value.length
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.outlineVariant,
                          ),
                        ),
                    ]),
                    SizedBox(
                      height: 32,
                      child: Center(
                        child: Text(controller.error.value ?? '',
                            style: TextStyle(color: Theme.of(context).colorScheme.error)),
                      ),
                    ),
                    for (final row in const [['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9']])
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        for (final d in row) _key(context, d, () => controller.digit(d)),
                      ]),
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      !controller.setupMode && controller.lock.biometricEnabled.value
                          ? _key(context, '', controller.tryBiometric, icon: Icons.fingerprint)
                          : const SizedBox(width: 76),
                      _key(context, '0', () => controller.digit('0')),
                      _key(context, '', controller.backspace, icon: Icons.backspace_outlined),
                    ]),
                  ])),
            ),
          ),
        ),
      );
}
