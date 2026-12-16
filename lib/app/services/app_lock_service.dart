import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:local_auth/local_auth.dart';

import '../data/app_config.dart';
import '../routes/app_routes.dart';
import 'storage_service.dart';

/// Optional PIN / biometric app lock. The PIN is stored only as a salted
/// SHA-256 hash. Locks on cold start and after [AppConfig.relockAfter] in
/// background.
class AppLockService extends GetxService with WidgetsBindingObserver {
  final StorageService _storage = Get.find();
  final _auth = LocalAuthentication();

  final enabled = false.obs;
  final biometricEnabled = false.obs;
  final biometricAvailable = false.obs;
  final locked = false.obs;
  final failedAttempts = 0.obs;
  final lockoutUntil = Rxn<DateTime>();

  String? _salt;
  String? _hash;
  DateTime? _pausedAt;

  Future<AppLockService> init() async {
    final m = _storage.readMap(StorageKeys.lock);
    _salt = m['salt'] as String?;
    _hash = m['hash'] as String?;
    enabled.value = (m['enabled'] as bool?) == true && _hash != null;
    biometricEnabled.value = (m['biometric'] as bool?) ?? false;
    try {
      biometricAvailable.value = await _auth.isDeviceSupported() &&
          await _auth.canCheckBiometrics;
    } catch (_) {
      biometricAvailable.value = false;
    }
    locked.value = enabled.value;
    WidgetsBinding.instance.addObserver(this);
    return this;
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!enabled.value) return;
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _pausedAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final p = _pausedAt;
      _pausedAt = null;
      if (p != null &&
          DateTime.now().difference(p) >= AppConfig.relockAfter &&
          !locked.value) {
        locked.value = true;
        Get.toNamed(Routes.lock);
      }
    }
  }

  static String _digest(String salt, String pin) =>
      sha256.convert(utf8.encode('$salt:$pin')).toString();

  Future<void> setPin(String pin) async {
    final rnd = Random.secure();
    _salt = base64Url.encode(List<int>.generate(16, (_) => rnd.nextInt(256)));
    _hash = _digest(_salt!, pin);
    enabled.value = true;
    _persist();
  }

  void disable() {
    enabled.value = false;
    biometricEnabled.value = false;
    _salt = null;
    _hash = null;
    locked.value = false;
    _persist();
  }

  void setBiometric(bool v) {
    biometricEnabled.value = v && biometricAvailable.value;
    _persist();
  }

  bool get isLockedOut =>
      lockoutUntil.value != null && DateTime.now().isBefore(lockoutUntil.value!);

  bool verifyPin(String pin) {
    if (isLockedOut || _salt == null || _hash == null) return false;
    final ok = _digest(_salt!, pin) == _hash;
    if (ok) {
      failedAttempts.value = 0;
      locked.value = false;
    } else {
      failedAttempts.value++;
      if (failedAttempts.value % 5 == 0) {
        // Exponential back-off: 30s, 60s, 120s …
        final secs = 30 * pow(2, failedAttempts.value ~/ 5 - 1).toInt();
        lockoutUntil.value = DateTime.now().add(Duration(seconds: secs));
      }
    }
    return ok;
  }

  Future<bool> authenticateBiometric(String reason) async {
    if (!biometricEnabled.value) return false;
    try {
      final ok = await _auth.authenticate(
          localizedReason: reason, biometricOnly: true);
      if (ok) locked.value = false;
      return ok;
    } catch (_) {
      return false;
    }
  }

  void _persist() => _storage.write(StorageKeys.lock, {
        'enabled': enabled.value,
        'biometric': biometricEnabled.value,
        'salt': _salt,
        'hash': _hash,
      });
}
