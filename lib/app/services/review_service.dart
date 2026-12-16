import 'package:get/get.dart';

import '../models/entities.dart';
import 'storage_service.dart';

/// "Needs Review" queue: whitelisted-sender SMS that no template matched.
class ReviewService extends GetxService {
  final StorageService _storage = Get.find();
  final items = <ReviewItem>[].obs;

  ReviewService init() {
    items.assignAll(_storage.readList(StorageKeys.review).map(ReviewItem.fromJson));
    return this;
  }

  bool hasFingerprint(String fp) => items.any((e) => e.fingerprint == fp);

  void add(ReviewItem item) {
    if (hasFingerprint(item.fingerprint)) return;
    items.insert(0, item);
    _persist();
  }

  void remove(String id) {
    items.removeWhere((e) => e.id == id);
    _persist();
  }

  void replaceAll(List<ReviewItem> list) {
    items.assignAll(list);
    _persist();
  }

  void _persist() =>
      _storage.writeList(StorageKeys.review, items.map((e) => e.toJson()));
}
