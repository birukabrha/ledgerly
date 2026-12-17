import 'package:get/get.dart';
import 'package:uuid/uuid.dart';

import '../data/defaults.dart';
import '../models/entities.dart';
import '../models/transaction.dart';
import 'core/category_suggester.dart';
import 'settings_service.dart';
import 'storage_service.dart';

class CategoryService extends GetxService {
  final StorageService _storage = Get.find();
  final categories = <LedgerCategory>[].obs;

  CategoryService init() {
    final stored = _storage.read<List>(StorageKeys.categories);
    if (stored == null) {
      categories.assignAll(kDefaultCategories);
      _persist();
    } else {
      categories.assignAll(
          _storage.readList(StorageKeys.categories).map(LedgerCategory.fromJson));
      _sort();
    }
    return this;
  }

  LedgerCategory? byId(String? id) =>
      id == null ? null : categories.firstWhereOrNull((c) => c.id == id);

  String labelOf(String? id) {
    final c = byId(id);
    if (c == null) return 'uncategorized'.tr;
    return c.label(Get.find<SettingsService>().language.value);
  }

  List<LedgerCategory> forType(TxnType t) =>
      categories.where((c) => c.appliesTo(t)).toList(growable: false);

  CategorySuggestion? suggest(
          LedgerTransaction t, Iterable<LedgerTransaction> history) =>
      CategorySuggester.suggest(t, history, categories);

  LedgerCategory add({
    required String name,
    String? nameAm,
    required String icon,
    required int color,
    CategoryKind kind = CategoryKind.both,
  }) {
    final c = LedgerCategory(
      id: const Uuid().v4(),
      name: name,
      nameAm: nameAm,
      icon: icon,
      color: color,
      order: categories.length,
      kind: kind,
    );
    categories.add(c);
    _persist();
    return c;
  }

  void update(LedgerCategory c) {
    final i = categories.indexWhere((e) => e.id == c.id);
    if (i < 0) return;
    categories[i] = c;
    _persist();
  }

  /// Returns false for protected system categories.
  bool delete(String id) {
    final c = byId(id);
    if (c == null || c.system) return false;
    categories.removeWhere((e) => e.id == id);
    _persist();
    return true;
  }

  /// [newIndex] is already adjusted for the removed item (onReorderItem).
  void reorder(int oldIndex, int newIndex) {
    final list = categories.toList();
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);
    categories.assignAll(
        [for (var i = 0; i < list.length; i++) list[i].copyWith(order: i)]);
    _persist();
  }

  void replaceAll(List<LedgerCategory> list) {
    categories.assignAll(list);
    if (byId(kTransferCategoryId) == null) {
      categories.add(kDefaultCategories.firstWhere((c) => c.id == kTransferCategoryId));
    }
    _sort();
    _persist();
  }

  void _sort() => categories.sort((a, b) => a.order.compareTo(b.order));

  void _persist() => _storage.writeList(
      StorageKeys.categories, categories.map((e) => e.toJson()));
}
