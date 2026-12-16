import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

/// All personal financial data lives on-device in GetStorage (no backend).
class StorageKeys {
  static const senders = 'senders';
  static const categories = 'categories';
  static const transactions = 'transactions';
  static const accounts = 'accounts';
  static const budgets = 'budgets';
  static const review = 'review_queue';
  static const userTemplates = 'templates_user';
  static const remoteManifest = 'templates_remote_manifest';
  static const templateToggles = 'templates_toggles';
  static const templateLastCheck = 'templates_last_check';
  static const pendingPrompts = 'pending_prompts';
  static const settings = 'settings';
  static const lock = 'app_lock';
}

class StorageService extends GetxService {
  static const boxName = 'ledgerly';
  late final GetStorage _box;

  Future<StorageService> init() async {
    await GetStorage.init(boxName);
    _box = GetStorage(boxName);
    return this;
  }

  T? read<T>(String key) => _box.read<T>(key);

  Future<void> write(String key, Object? value) => _box.write(key, value);

  Future<void> remove(String key) => _box.remove(key);

  List<Map<String, dynamic>> readList(String key) {
    final raw = _box.read<List>(key);
    if (raw == null) return [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<void> writeList(String key, Iterable<Map<String, dynamic>> items) =>
      _box.write(key, items.toList());

  Map<String, dynamic> readMap(String key) =>
      Map<String, dynamic>.from(_box.read<Map>(key) ?? const {});
}
