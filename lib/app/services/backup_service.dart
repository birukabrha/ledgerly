import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/app_config.dart';
import '../models/entities.dart';
import '../models/sms_template.dart';
import '../models/transaction.dart';
import 'budget_service.dart';
import 'category_service.dart';
import 'ledger_service.dart';
import 'review_service.dart';
import 'sender_service.dart';
import 'template_service.dart';

/// CSV export + full local JSON backup/restore. Files are written to the app
/// temp dir and handed to the OS share sheet; nothing is uploaded by the app.
class BackupService extends GetxService {
  final LedgerService _ledger = Get.find();
  final CategoryService _categories = Get.find();
  final SenderService _senders = Get.find();
  final TemplateService _templates = Get.find();
  final BudgetService _budgets = Get.find();
  final ReviewService _review = Get.find();

  static const backupFormat = 'ledgerly-backup';
  static const backupVersion = 1;

  String _stamp() => DateFormat('yyyyMMdd_HHmm').format(DateTime.now());

  static String _csvCell(Object? v) {
    final s = v?.toString() ?? '';
    // Neutralize spreadsheet formula injection from SMS-derived text.
    final safe = RegExp(r'^[=+\-@\t\r]').hasMatch(s) ? "'$s" : s;
    return '"${safe.replaceAll('"', '""')}"';
  }

  String buildCsv() {
    final rows = <List<Object?>>[
      ['date', 'type', 'amount', 'currency', 'account', 'category', 'counterparty',
       'reference', 'balance_after', 'internal_transfer', 'source', 'note'],
      for (final t in _ledger.transactions)
        [
          t.timestamp.toIso8601String(),
          t.type.name,
          t.amount.toStringAsFixed(2),
          t.currency,
          _ledger.accounts[t.accountId]?.name ?? t.accountId,
          _categories.byId(t.categoryId)?.name ?? '',
          t.counterparty,
          t.reference,
          t.balanceAfter?.toStringAsFixed(2),
          t.isTransfer,
          t.source.name,
          t.note,
        ],
    ];
    return rows.map((r) => r.map(_csvCell).join(',')).join('\r\n');
  }

  Map<String, dynamic> buildBackup() => {
        'format': backupFormat,
        'version': backupVersion,
        'appVersion': AppConfig.appVersion,
        'createdAt': DateTime.now().toIso8601String(),
        'categories': _categories.categories.map((e) => e.toJson()).toList(),
        'senders': _senders.senders.map((e) => e.toJson()).toList(),
        'userTemplates': _templates.userTemplates.map((e) => e.toJson()).toList(),
        'templateToggles': Map<String, bool>.of(_templates.toggles),
        'transactions': _ledger.transactions.map((e) => e.toJson()).toList(),
        'accounts': _ledger.accounts.values.map((e) => e.toJson()).toList(),
        'budgets': _budgets.budgets.map((e) => e.toJson()).toList(),
        'review': _review.items.map((e) => e.toJson()).toList(),
      };

  Future<void> _shareFile(String name, String content, String mime) async {
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/$name');
    await f.writeAsString(content, flush: true);
    await SharePlus.instance.share(ShareParams(
      files: [XFile(f.path, mimeType: mime)],
      subject: name,
    ));
  }

  Future<void> exportCsv() => _shareFile(
      'ledgerly_transactions_${_stamp()}.csv', '﻿${buildCsv()}', 'text/csv');

  Future<void> exportJson() => _shareFile('ledgerly_backup_${_stamp()}.json',
      const JsonEncoder.withIndent(' ').convert(buildBackup()), 'application/json');

  /// Returns null on success or an error message key.
  Future<String?> pickAndRestore() async {
    final files = await FilePicker.pickFiles(
        type: FileType.custom, allowedExtensions: ['json']);
    if (files.isEmpty) return 'restore_cancelled';
    try {
      final text = utf8.decode(await files.first.readAsBytes());
      return restore(jsonDecode(text));
    } catch (_) {
      return 'restore_invalid';
    }
  }

  /// Validates fully before touching any live data (all-or-nothing).
  String? restore(Object? json) {
    if (json is! Map || json['format'] != backupFormat) return 'restore_invalid';
    if ((json['version'] as num? ?? 99) > backupVersion) return 'restore_newer';
    List<Map<String, dynamic>> list(String k) => ((json[k] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    try {
      final cats = list('categories').map(LedgerCategory.fromJson).toList();
      final senders = list('senders').map(WhitelistedSender.fromJson).toList();
      final tpls = list('userTemplates')
          .map((j) => SmsTemplate.fromJson(j, origin: TemplateOrigin.user))
          .toList();
      final txns = list('transactions').map(LedgerTransaction.fromJson).toList();
      final accts = list('accounts').map(Account.fromJson).toList();
      final budgets = list('budgets').map(Budget.fromJson).toList();
      final review = list('review').map(ReviewItem.fromJson).toList();
      final toggles = Map<String, dynamic>.from(json['templateToggles'] as Map? ?? {});

      if (cats.isNotEmpty) _categories.replaceAll(cats);
      _senders.replaceAll(senders);
      _templates.replaceUserTemplates(tpls);
      _templates.replaceToggles(toggles.map((k, v) => MapEntry(k, v == true)));
      _ledger.replaceAll(txns, accts);
      _budgets.replaceAll(budgets);
      _review.replaceAll(review);
      return null;
    } catch (_) {
      return 'restore_invalid';
    }
  }
}
