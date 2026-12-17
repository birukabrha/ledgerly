import 'dart:io' show Platform;

import 'package:another_telephony/telephony.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/entities.dart';
import '../models/transaction.dart';
import 'ingestion_service.dart';
import 'sender_service.dart';
import 'settings_service.dart';

enum SmsPermissionState { unknown, granted, denied, permanentlyDenied, unsupported }

class InboxSyncResult {
  final int scanned, added, review, duplicates;
  const InboxSyncResult(this.scanned, this.added, this.review, this.duplicates);
}

/// Android-only SMS ingestion: live incoming SMS (while the app process is
/// alive) plus historical inbox sync for whitelisted senders. Messages that
/// arrive while the app is closed are picked up by the inbox sync on next
/// launch/resume, so no background isolate is required.
///
/// On iOS this service reports [SmsPermissionState.unsupported] and the app
/// uses the paste / share-sheet / Shortcuts path instead (ShareIntakeService).
class AndroidSmsService extends GetxService with WidgetsBindingObserver {
  final IngestionService _ingestion = Get.find();
  final SenderService _senders = Get.find();
  final SettingsService _settings = Get.find();

  final permission = SmsPermissionState.unknown.obs;
  final syncing = false.obs;
  /// Inbox import progress (messages processed / to process).
  final progressDone = 0.obs;
  final progressTotal = 0.obs;
  final lastSync = Rxn<InboxSyncResult>();
  bool _listening = false;

  bool get supported => Platform.isAndroid;

  Future<AndroidSmsService> init() async {
    if (!supported) {
      permission.value = SmsPermissionState.unsupported;
      return this;
    }
    await refreshPermission();
    if (permission.value == SmsPermissionState.granted) {
      _startListening();
    }
    WidgetsBinding.instance.addObserver(this);
    return this;
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  /// Returning from system settings or from the background: re-check the
  /// permission and pick up any SMS that arrived meanwhile.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !supported) return;
    refreshPermission().then((_) {
      if (permission.value == SmsPermissionState.granted) {
        _startListening();
        if (_settings.lastInboxSync.value != null) syncInbox();
      }
    });
  }

  Future<void> refreshPermission() async {
    if (!supported) return;
    final s = await Permission.sms.status;
    permission.value = s.isGranted
        ? SmsPermissionState.granted
        : s.isPermanentlyDenied
            ? SmsPermissionState.permanentlyDenied
            : SmsPermissionState.denied;
  }

  /// Call only after showing the in-app explanation (onboarding / settings).
  Future<bool> requestPermission() async {
    if (!supported) return false;
    final s = await Permission.sms.request();
    await refreshPermission();
    if (s.isGranted) {
      _startListening();
      await syncInbox();
    }
    return s.isGranted;
  }

  Future<void> openSystemSettings() => openAppSettings();

  void _startListening() {
    if (_listening) return;
    _listening = true;
    Telephony.instance.listenIncomingSms(
      onNewMessage: _onSms,
      listenInBackground: false,
    );
  }

  void _onSms(SmsMessage m) {
    final sender = m.address ?? '';
    final body = m.body ?? '';
    if (!_senders.isWhitelisted(sender)) return;
    _ingestion.ingest(IncomingMessage(
      sender: sender,
      body: body,
      receivedAt: m.date != null
          ? DateTime.fromMillisecondsSinceEpoch(m.date!)
          : DateTime.now(),
      source: TxnSource.androidSms,
    ));
  }

  /// Reads inbox SMS for active whitelisted senders, oldest first so
  /// balances end up correct.
  ///
  /// First run (or [full]): a bulk historical import of the user's chosen
  /// [HistoryRange], then balance-only seeding from older SMS for banks with
  /// no message inside that window. Later runs: only SMS received since the
  /// last sync.
  Future<InboxSyncResult?> syncInbox({bool full = false}) async {
    if (!supported || syncing.value) return null;
    if (permission.value != SmsPermissionState.granted) return null;
    syncing.value = true;
    progressDone.value = 0;
    progressTotal.value = 0;
    try {
      // First/full sync is a bulk historical import (no per-item prompts);
      // incremental syncs catch SMS received while the app was closed and DO
      // queue category prompts, shown as soon as the app is open.
      final bulk = full || _settings.lastInboxSync.value == null;
      final startedAt = DateTime.now();
      final since = bulk
          ? _settings.historyRange.value.since(startedAt)
          : _settings.lastInboxSync.value!.subtract(const Duration(minutes: 5));
      final messages = (await Telephony.instance.getInboxSms(
        columns: const [SmsColumn.ADDRESS, SmsColumn.BODY, SmsColumn.DATE],
        filter: SmsFilter.where(SmsColumn.DATE)
            .greaterThan('${since.millisecondsSinceEpoch}'),
        sortOrder: [OrderBy(SmsColumn.DATE, sort: Sort.ASC)],
      ))
          .where((m) => _senders.isWhitelisted(m.address ?? ''))
          .toList();
      progressTotal.value = messages.length;
      var added = 0, review = 0, dup = 0;
      for (var i = 0; i < messages.length; i++) {
        final m = messages[i];
        final out = _ingestion.ingest(
          IncomingMessage(
            sender: m.address ?? '',
            body: m.body ?? '',
            receivedAt: DateTime.fromMillisecondsSinceEpoch(m.date ?? 0),
            source: TxnSource.androidInbox,
          ),
          bulk: bulk,
        );
        switch (out.status) {
          case IngestStatus.added:
            added++;
          case IngestStatus.needsReview:
            review++;
          case IngestStatus.duplicate:
            dup++;
          default:
            break;
        }
        if (i % 25 == 24) {
          progressDone.value = i + 1;
          await Future<void>.delayed(Duration.zero); // let the UI repaint
        }
      }
      progressDone.value = messages.length;
      if (bulk) await _seedBalancesBefore(since);
      _settings.lastInboxSync.value = startedAt;
      final r = InboxSyncResult(messages.length, added, review, dup);
      lastSync.value = r;
      return r;
    } catch (_) {
      return null;
    } finally {
      syncing.value = false;
    }
  }

  /// For banks with no SMS inside the import window, take the balance from
  /// their latest older SMS (newest first, up to a year back) without
  /// recording old transactions, so "From today" still shows real balances.
  Future<void> _seedBalancesBefore(DateTime before) async {
    final older = await Telephony.instance.getInboxSms(
      columns: const [SmsColumn.ADDRESS, SmsColumn.BODY, SmsColumn.DATE],
      filter: SmsFilter.where(SmsColumn.DATE)
          .lessThan('${before.millisecondsSinceEpoch}')
          .and(SmsColumn.DATE)
          .greaterThan('${before.subtract(const Duration(days: 365)).millisecondsSinceEpoch}'),
      sortOrder: [OrderBy(SmsColumn.DATE, sort: Sort.DESC)],
    );
    var n = 0;
    for (final m in older) {
      final sender = m.address ?? '';
      if (!_senders.isWhitelisted(sender)) continue;
      _ingestion.seedBalance(IncomingMessage(
        sender: sender,
        body: m.body ?? '',
        receivedAt: DateTime.fromMillisecondsSinceEpoch(m.date ?? 0),
        source: TxnSource.androidInbox,
      ));
      if (++n % 50 == 0) await Future<void>.delayed(Duration.zero);
    }
  }
}
