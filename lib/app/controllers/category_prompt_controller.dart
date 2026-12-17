import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../ui/widgets/category_prompt_sheet.dart';
import '../models/entities.dart';
import '../models/transaction.dart';
import '../routes/app_routes.dart';
import '../services/app_lock_service.dart';
import '../services/category_service.dart';
import '../services/ingestion_service.dart';
import '../services/ledger_service.dart';
import '../services/storage_service.dart';
import '../../ui/widgets/glass.dart';

/// Queue of transactions awaiting a category. Shows one bottom sheet at a
/// time, only when the main shell is visible and the app is unlocked, so a
/// prompt never covers the lock screen or onboarding. The queue is persisted
/// so prompts survive the app being killed.
class CategoryPromptController extends GetxController with WidgetsBindingObserver {
  final LedgerService _ledger = Get.find();
  final CategoryService _categories = Get.find();
  final IngestionService _ingestion = Get.find();
  final AppLockService _lock = Get.find();
  final StorageService _storage = Get.find();

  final queue = <String>[].obs;
  final selected = RxnString();
  final current = Rxn<LedgerTransaction>();
  final suggestedId = RxnString();
  bool _showing = false;
  // Set when the sheet closes via Save / Transfer / Skip (go to the next
  // one). Any other close (✕, swipe down, back, tap outside) ends the run.
  bool _advance = false;
  bool _resumed = true;
  StreamSubscription<String>? _sub;

  @override
  void onInit() {
    super.onInit();
    queue.assignAll(_storage.read<List>(StorageKeys.pendingPrompts)?.cast<String>() ?? const []);
    _sub = _ingestion.promptRequests.listen(enqueue);
    ever(queue, (List<String> q) {
      _storage.write(StorageKeys.pendingPrompts, q.toList());
      maybeShow();
    });
    ever(_lock.locked, (bool l) {
      if (!l) maybeShow();
    });
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void onClose() {
    _sub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    if (_resumed) maybeShow();
  }

  void enqueue(String id) {
    if (!queue.contains(id)) queue.add(id);
  }

  /// "Categorize now" for everything still uncategorized (e.g. after an
  /// initial inbox import).
  void enqueueUncategorized() {
    for (final t in _ledger.uncategorized.reversed) {
      enqueue(t.id);
    }
  }

  /// Safe to call often (route changes, resume, unlock, queue changes).
  void maybeShow() {
    if (_showing || queue.isEmpty || !_resumed || _lock.locked.value) return;
    if (Get.currentRoute != Routes.shell || Get.isBottomSheetOpen == true || Get.isDialogOpen == true) {
      return;
    }
    final id = queue.first;
    final t = _ledger.byId(id);
    if (t == null || t.categoryConfirmed || t.isTransfer) {
      queue.removeAt(0);
      return;
    }
    _showing = true;
    _advance = false;
    current.value = t;
    final s = _ingestion.suggestFor(t);
    suggestedId.value = s;
    selected.value = t.categoryId ?? s;
    showGlassSheet(const CategoryPromptSheet()).whenComplete(() {
      _showing = false;
      current.value = null;
      if (_advance) {
        queue.remove(id);
      } else {
        // Closed without an answer: stop prompting. Everything left stays
        // uncategorized and can be resumed from the Home nudge.
        queue.clear();
      }
    });
  }

  void select(String categoryId) => selected.value = categoryId;

  void confirm() {
    final t = current.value;
    final c = selected.value;
    if (t == null || c == null) return;
    _ledger.setCategory(t.id, c);
    _close(advance: true);
  }

  void markTransfer() {
    final t = current.value;
    if (t == null) return;
    _ledger.setTransfer(t.id, true);
    _close(advance: true);
  }

  /// Leave this one uncategorized and show the next.
  void skip() => _close(advance: true);

  /// End the run: close the sheet without showing the rest.
  void close() => _close(advance: false);

  void _close({required bool advance}) {
    _advance = advance;
    Get.back();
  }

  List<LedgerCategory> get choices =>
      current.value == null ? const <LedgerCategory>[] : _categories.forType(current.value!.type);

  int get remaining => queue.length;
}
