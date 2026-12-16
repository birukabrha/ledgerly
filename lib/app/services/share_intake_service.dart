import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

import '../models/entities.dart';
import '../models/transaction.dart';
import '../routes/app_routes.dart';
import 'ingestion_service.dart';

/// Cross-platform text intake — the iOS parity path for SMS ingestion
/// (and an extra convenience on Android):
///
///  * Share Sheet: select an SMS in Messages → Share → Ledgerly.
///  * Deep link / iOS Shortcuts automation:
///      `ledgerly://import?sender=CBE&text=<url-encoded` SMS body>
///    A personal automation "When I get a message from CBE → Open URL" makes
///    iPhone ingestion nearly hands-free.
///  * Clipboard: "Paste SMS" on Home reads copied bank texts.
///
/// Everything funnels into [IngestionService.ingest], so parsing, duplicate
/// guards, balances and category prompts match Android exactly.
class ShareIntakeService extends GetxService {
  final IngestionService _ingestion = Get.find();
  final _pending = <IncomingMessage>[];
  bool _ready = false;
  final _subs = <StreamSubscription>[];

  Future<ShareIntakeService> init() async {
    try {
      final initial = await ReceiveSharingIntent.instance.getInitialMedia();
      _handleShared(initial);
      ReceiveSharingIntent.instance.reset();
      _subs.add(ReceiveSharingIntent.instance
          .getMediaStream()
          .listen(_handleShared, onError: (_) {}));
    } on MissingPluginException {
      // Share extension not configured in this build; other paths still work.
    } catch (_) {}

    try {
      final links = AppLinks();
      final first = await links.getInitialLink();
      if (first != null) _handleUri(first);
      _subs.add(links.uriLinkStream.listen(_handleUri, onError: (_) {}));
    } catch (_) {}
    return this;
  }

  @override
  void onClose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.onClose();
  }

  /// Called by the shell once the main UI is visible.
  void markReady() {
    _ready = true;
    final items = List.of(_pending);
    _pending.clear();
    for (final m in items) {
      _process(m);
    }
  }

  void _handleShared(List<SharedMediaFile> files) {
    for (final f in files) {
      if (f.type == SharedMediaType.text || f.type == SharedMediaType.url) {
        _enqueue(IncomingMessage(
            sender: '',
            body: f.path,
            receivedAt: DateTime.now(),
            source: TxnSource.share));
      }
    }
  }

  void _handleUri(Uri uri) {
    if (uri.scheme != 'ledgerly' || uri.host != 'import') return;
    final text = uri.queryParameters['text'];
    if (text == null || text.trim().isEmpty) return;
    _enqueue(IncomingMessage(
      sender: uri.queryParameters['sender'] ?? '',
      body: text,
      receivedAt: DateTime.now(),
      source: TxnSource.shortcut,
    ));
  }

  void _enqueue(IncomingMessage m) => _ready ? _process(m) : _pending.add(m);

  /// Clipboard import (works identically on both platforms).
  Future<IngestOutcome?> importFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text == null || text.isEmpty) {
      Get.snackbar('clipboard_empty'.tr, 'clipboard_empty_hint'.tr);
      return null;
    }
    return _process(IncomingMessage(
        sender: '', body: text, receivedAt: DateTime.now(), source: TxnSource.paste));
  }

  IngestOutcome _process(IncomingMessage m) {
    // A Shortcuts link that names a sender must still pass the whitelist;
    // text the user shared/pasted by hand is trusted explicitly.
    final out = _ingestion.ingest(m,
        requireWhitelist: m.sender.isNotEmpty, queueUnmatched: m.sender.isNotEmpty);
    switch (out.status) {
      case IngestStatus.added:
        Get.snackbar('imported'.tr, 'imported_hint'.tr,
            snackPosition: SnackPosition.BOTTOM);
      case IngestStatus.duplicate:
        Get.snackbar('duplicate'.tr, 'duplicate_hint'.tr,
            snackPosition: SnackPosition.BOTTOM);
      case IngestStatus.needsReview:
        Get.snackbar('needs_review'.tr, 'needs_review_hint'.tr,
            snackPosition: SnackPosition.BOTTOM);
      case IngestStatus.unmatched:
        // Let the user inspect it in the simulator and map / log it.
        Get.toNamed(Routes.simulator, arguments: {'text': m.body});
      case IngestStatus.ignored:
        Get.snackbar('ignored'.tr, 'ignored_hint'.tr,
            snackPosition: SnackPosition.BOTTOM);
    }
    return out;
  }
}
