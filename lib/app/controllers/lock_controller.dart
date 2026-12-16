import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../services/app_lock_service.dart';

/// PIN pad for both unlocking and setting a new PIN (with confirmation).
class LockController extends GetxController {
  final AppLockService lock = Get.find();

  /// true when opened from Settings to set/change the PIN.
  late final bool setupMode;
  final pin = ''.obs;
  final firstEntry = RxnString();
  final error = RxnString();
  static const pinLength = 4;

  @override
  void onInit() {
    super.onInit();
    setupMode = (Get.arguments as Map?)?['setup'] == true;
  }

  @override
  void onReady() {
    super.onReady();
    if (!setupMode) tryBiometric();
  }

  String get title => setupMode
      ? (firstEntry.value == null ? 'pin_create'.tr : 'pin_confirm'.tr)
      : 'pin_enter'.tr;

  Future<void> tryBiometric() async {
    if (await lock.authenticateBiometric('unlock_reason'.tr)) _unlocked();
  }

  void digit(String d) {
    if (pin.value.length >= pinLength || lock.isLockedOut) return;
    error.value = null;
    pin.value += d;
    if (pin.value.length == pinLength) _submit();
  }

  void backspace() {
    if (pin.value.isNotEmpty) {
      pin.value = pin.value.substring(0, pin.value.length - 1);
    }
  }

  Future<void> _submit() async {
    final entered = pin.value;
    if (setupMode) {
      if (firstEntry.value == null) {
        firstEntry.value = entered;
        pin.value = '';
      } else if (firstEntry.value == entered) {
        await lock.setPin(entered);
        Get.back(result: true);
      } else {
        firstEntry.value = null;
        pin.value = '';
        error.value = 'pin_mismatch'.tr;
      }
      return;
    }
    if (lock.verifyPin(entered)) {
      _unlocked();
    } else {
      pin.value = '';
      error.value = lock.isLockedOut ? 'pin_locked_out'.tr : 'pin_wrong'.tr;
    }
  }

  void _unlocked() {
    // Cold start: lock is the initial route -> replace with the shell.
    // Resume: lock was pushed over existing screens -> pop it.
    if (Get.previousRoute.isEmpty || Get.previousRoute == Routes.lock) {
      Get.offAllNamed(Routes.shell);
    } else {
      Get.back();
    }
  }
}
