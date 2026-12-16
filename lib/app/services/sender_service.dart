import 'package:get/get.dart';
import 'package:uuid/uuid.dart';

import '../data/defaults.dart';
import '../models/entities.dart';
import 'core/template_engine.dart';
import 'storage_service.dart';

class SenderService extends GetxService {
  final StorageService _storage = Get.find();
  final senders = <WhitelistedSender>[].obs;

  SenderService init() {
    final stored = _storage.read<List>(StorageKeys.senders);
    if (stored == null) {
      senders.assignAll(kDefaultSenders);
      _persist();
    } else {
      senders.assignAll(_storage
          .readList(StorageKeys.senders)
          .map(WhitelistedSender.fromJson));
    }
    return this;
  }

  List<WhitelistedSender> get active =>
      senders.where((s) => s.active).toList(growable: false);

  bool isWhitelisted(String address) =>
      active.any((s) => TemplateEngine.sendersEqual(s.address, address));

  /// Returns false when an identical address already exists.
  bool add(String address, String label) {
    final a = address.trim();
    if (a.isEmpty ||
        senders.any((s) => TemplateEngine.sendersEqual(s.address, a))) {
      return false;
    }
    senders.add(WhitelistedSender(
        id: const Uuid().v4(), address: a, label: label.trim().isEmpty ? a : label.trim()));
    _persist();
    return true;
  }

  void update(WhitelistedSender s) {
    final i = senders.indexWhere((e) => e.id == s.id);
    if (i < 0) return;
    senders[i] = s;
    _persist();
  }

  void toggle(WhitelistedSender s) => update(s.copyWith(active: !s.active));

  void remove(String id) {
    senders.removeWhere((e) => e.id == id);
    _persist();
  }

  void replaceAll(List<WhitelistedSender> list) {
    senders.assignAll(list);
    _persist();
  }

  void _persist() =>
      _storage.writeList(StorageKeys.senders, senders.map((e) => e.toJson()));
}
