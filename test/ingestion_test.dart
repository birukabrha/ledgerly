import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ledgerly/app/data/defaults.dart';
import 'package:ledgerly/app/models/entities.dart';
import 'package:ledgerly/app/models/transaction.dart';
import 'package:ledgerly/app/services/budget_service.dart';
import 'package:ledgerly/app/services/category_service.dart';
import 'package:ledgerly/app/services/core/period.dart';
import 'package:ledgerly/app/services/ingestion_service.dart';
import 'package:ledgerly/app/services/ledger_service.dart';
import 'package:ledgerly/app/services/review_service.dart';
import 'package:ledgerly/app/services/sender_service.dart';
import 'package:ledgerly/app/services/settings_service.dart';
import 'package:ledgerly/app/services/storage_service.dart';
import 'package:ledgerly/app/services/template_service.dart';

/// In-memory storage so the whole GetX service graph runs in a unit test.
class MemoryStorage extends StorageService {
  final Map<String, dynamic> data = {};
  @override
  T? read<T>(String key) => data[key] as T?;
  @override
  Future<void> write(String key, Object? value) async =>
      data[key] = jsonDecode(jsonEncode(value));
  @override
  Future<void> remove(String key) async => data.remove(key);
  @override
  List<Map<String, dynamic>> readList(String key) =>
      ((data[key] as List?) ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
  @override
  Future<void> writeList(String key, Iterable<Map<String, dynamic>> items) =>
      write(key, items.toList());
  @override
  Map<String, dynamic> readMap(String key) =>
      Map<String, dynamic>.from((data[key] as Map?) ?? const {});
}

const cbeDebit =
    'Dear Abebe your Account 1*****6789 has been debited with ETB 2,000.00 on 12/12/2026 at 19:00:00 for Transfer to telebirr. Your Current Balance is ETB 21,480.75. Thank you for Banking with CBE! Ref No FT26346QQQQ';
const telebirrCredit =
    'Dear Abebe, You have received ETB 2,000.00 from Commercial Bank of Ethiopia (1000****6789) on 12/12/2026 19:01:44. Your transaction number is DLC9QW7E3R. Your current E-Money Account balance is ETB 3,520.40. Thank you for using telebirr Ethio telecom';
const telebirrPaidCafe =
    'Dear Abebe, You have paid ETB 145.00 to Tomoca Coffee (2519****1111) on 13/12/2026 08:10:00. Your transaction number is DLX1111111. Your current E-Money Account balance is ETB 3,375.40. Thank you for using telebirr Ethio telecom';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MemoryStorage storage;
  late IngestionService ingestion;
  late LedgerService ledger;
  late ReviewService review;
  late List<String> prompts;

  Future<void> boot({http.Client? client}) async {
    Get.reset();
    Get.testMode = true;
    storage = MemoryStorage();
    Get.put<StorageService>(storage);
    Get.put(SettingsService().init());
    await Get.putAsync(() => TemplateService(client: client).init());
    Get.put(SenderService().init());
    Get.put(CategoryService().init());
    ledger = Get.put(LedgerService().init());
    review = Get.put(ReviewService().init());
    Get.put(BudgetService().init());
    ingestion = Get.put(IngestionService());
    prompts = [];
    ingestion.promptRequests.listen(prompts.add);
  }

  IncomingMessage msg(String sender, String body, DateTime at,
          [TxnSource src = TxnSource.androidSms]) =>
      IncomingMessage(sender: sender, body: body, receivedAt: at, source: src);

  setUp(() => boot());

  test('whitelist gate, parse, balance, transfer pairing, prompts', () async {
    final t0 = DateTime(2026, 12, 12, 19);

    // Non-whitelisted sender is ignored outright.
    expect(ingestion.ingest(msg('SPAM', cbeDebit, t0)).status, IngestStatus.ignored);

    final a = ingestion.ingest(msg('CBE', cbeDebit, t0));
    expect(a.status, IngestStatus.added);
    expect(ledger.accounts['cbe:6789']!.balance, 21480.75);

    final b = ingestion.ingest(msg('127', telebirrCredit, t0.add(const Duration(minutes: 1))));
    expect(b.status, IngestStatus.added);
    // Paired as an internal transfer, both legs.
    expect(b.txn!.isTransfer, isTrue);
    expect(ledger.byId(a.txn!.id)!.isTransfer, isTrue);
    expect(ledger.byId(a.txn!.id)!.categoryId, kTransferCategoryId);

    // Total balance aggregates both accounts.
    expect(ledger.totalBalance, closeTo(21480.75 + 3520.40, 0.001));

    // Transfers excluded from spending totals.
    final totals = ledger.totals(Period.year.range(t0));
    expect(totals.debit, 0);
    expect(totals.credit, 0);

    // First (debit) prompted before pairing; credit was paired so not prompted.
    await pumpEventQueue();
    expect(prompts, [a.txn!.id]);
  });

  test('duplicates blocked: same SMS twice, and same reference via another path', () async {
    final t0 = DateTime(2026, 12, 13, 8, 10);
    expect(ingestion.ingest(msg('telebirr', telebirrPaidCafe, t0)).status, IngestStatus.added);
    expect(ingestion.ingest(msg('telebirr', telebirrPaidCafe, t0)).status, IngestStatus.duplicate);
    // Pasted on iOS without sender: different fingerprint, same reference → duplicate.
    expect(
        ingestion
            .ingest(msg('', telebirrPaidCafe, t0, TxnSource.paste), requireWhitelist: false)
            .status,
        IngestStatus.duplicate);
    expect(ledger.transactions.length, 1);
  });

  test('older historical SMS never overwrites a fresher balance', () async {
    ingestion.ingest(msg('telebirr', telebirrPaidCafe, DateTime(2026, 12, 13, 8, 10)));
    ingestion.ingest(msg('telebirr', telebirrCredit, DateTime(2026, 12, 12, 19, 1)), bulk: true);
    expect(ledger.accounts['telebirr:main']!.balance, 3375.40);
  });

  test('one real account per provider + number, and the include-in-total switch', () {
    final t0 = DateTime(2026, 12, 10);
    // A BoA message without an account number creates boa:main…
    final main = ledger.ensureAccount(provider: 'boa', providerName: 'BoA', kind: 'bank');
    expect(main.id, 'boa:main');
    ledger.applyBalance(main.id, 500, t0);
    final txn = ingestion.addManual(type: TxnType.debit, amount: 20, accountId: main.id, at: t0);

    // …which the first numbered BoA account absorbs (transactions and balance).
    final numbered = ledger.ensureAccount(
        provider: 'boa', providerName: 'BoA', kind: 'bank', mask: '1*****23');
    expect(numbered.id, 'boa:23');
    expect(ledger.accounts.keys.where((k) => k.startsWith('boa:')), ['boa:23']);
    expect(ledger.accounts['boa:23']!.balance, 500);
    expect(ledger.byId(txn.id)!.accountId, 'boa:23');

    // Differently masked numbers and later unnumbered SMS land on the same account.
    expect(ledger.resolveAccountId('boa', '1000****23'), 'boa:23');
    expect(ledger.resolveAccountId('boa', null), 'boa:23');

    ledger.ensureAccount(provider: 'cbe', providerName: 'CBE', kind: 'bank', mask: '1*****6789');
    ledger.applyBalance('cbe:6789', 1000, t0);
    expect(ledger.totalBalance, 1500);
    ledger.setIncludeInTotal('cbe:6789', false);
    expect(ledger.totalBalance, 500);
  });

  test('accounts saved before the merge rule are merged on load', () {
    Get.find<StorageService>().writeList(StorageKeys.accounts, [
      Account(id: 'cbe:1*****6789', provider: 'cbe', name: 'CBE ••6789', kind: 'bank',
              mask: '1*****6789', balance: 100, balanceAt: DateTime(2026, 12, 1)).toJson(),
      Account(id: 'cbe:1000****6789', provider: 'cbe', name: 'CBE ••6789', kind: 'bank',
              mask: '1000****6789', balance: 250, balanceAt: DateTime(2026, 12, 5)).toJson(),
      Account(id: 'cbe:main', provider: 'cbe', name: 'CBE', kind: 'bank').toJson(),
    ]);
    final reloaded = LedgerService().init();
    expect(reloaded.accounts.keys, ['cbe:6789']);
    expect(reloaded.accounts['cbe:6789']!.balance, 250); // the newer balance wins
  });

  test('unmatched whitelisted SMS goes to Needs Review and resolves after a template is added', () async {
    const body = 'CBE: ETB 99.00 spent at Shoa Supermarket card ****1234. Bal ETB 1,000.00';
    final out = ingestion.ingest(msg('CBE', body, DateTime(2026, 12, 14)));
    expect(out.status, IngestStatus.needsReview);
    expect(review.items.length, 1);
    // Same SMS again is not queued twice.
    ingestion.ingest(msg('CBE', body, DateTime(2026, 12, 14)));
    expect(review.items.length, 1);

    final tpl = Get.find<TemplateService>();
    tpl.saveUserTemplate(tpl.templates.firstWhere((t) => t.id == 'cbe_en_debit').copyWith(
      id: 'user_cbe_card',
      match: 'spent at',
      fields: {'amount': r'ETB\s*([\d,.]+)\s+spent', 'balance': r'Bal ETB\s*([\d,.]+)', 'counterparty': r'spent at (.+?) card'},
      sample: body,
    ));
    expect(ingestion.reparseReviewQueue(), 1);
    expect(review.items, isEmpty);
    expect(ledger.transactions.single.counterparty, 'Shoa Supermarket');
  });

  test('smart suggestion learns from a confirmed category', () async {
    final first = ingestion.ingest(msg('telebirr', telebirrPaidCafe, DateTime(2026, 12, 13, 8)));
    ledger.setCategory(first.txn!.id, 'food');
    final again = telebirrPaidCafe.replaceAll('DLX1111111', 'DLX2222222').replaceAll('145.00', '160.00');
    final second = ingestion.ingest(msg('telebirr', again, DateTime(2026, 12, 14, 8)));
    expect(ingestion.suggestFor(second.txn!), 'food');
  });

  test('OTA: invalid remote manifest is rejected and bundled set stays active', () async {
    await boot(client: MockClient((_) async => http.Response('{"schemaVersion": 99}', 200)));
    final tpl = Get.find<TemplateService>();
    final before = tpl.templates.length;
    final r = await tpl.checkForUpdates();
    expect(r.status, TemplateUpdateStatus.rejected);
    expect(tpl.templates.length, before);
  });

  test('OTA: valid remote manifest is applied and cached; user override preserved', () async {
    final manifest = {
      'schemaVersion': 1,
      'manifestVersion': 5,
      'minAppVersion': '1.0.0',
      'templates': [
        {
          'id': 'cbe_en_debit',
          'version': 2,
          'provider': 'cbe',
          'providerName': 'CBE',
          'senders': ['CBE'],
          'match': 'has been debited with',
          'type': 'debit',
          'fields': {'amount': r'debited with\s+ETB\s*([\d,]+(?:\.\d+)?)'},
        },
        {
          'id': 'dashen_en_debit',
          'version': 1,
          'provider': 'dashen',
          'senders': ['Dashen'],
          'match': 'debited',
          'type': 'debit',
          'fields': {'amount': r'ETB\s*([\d,.]+)'},
        },
        {'id': 'broken', 'provider': 'x', 'match': '(', 'type': 'debit', 'fields': {'amount': '('}},
      ],
    };
    await boot(client: MockClient((_) async => http.Response(jsonEncode(manifest), 200)));
    final tpl = Get.find<TemplateService>();
    // User customized the CBE credit template before the update.
    final credit = tpl.templates.firstWhere((t) => t.id == 'cbe_en_credit');
    tpl.saveUserTemplate(tpl.forkForEditing(credit));

    final r = await tpl.checkForUpdates();
    expect(r.status, TemplateUpdateStatus.updated);
    expect(r.issues, isNotEmpty);
    expect(r.issues.every((i) => i.templateId == 'broken'), isTrue); // only "broken" skipped
    expect(tpl.templates.firstWhere((t) => t.id == 'cbe_en_debit').version, 2);
    expect(tpl.templates.any((t) => t.id == 'dashen_en_debit'), isTrue);
    expect(tpl.templates.any((t) => t.id == 'user_cbe_en_credit'), isTrue);
    expect(tpl.templates.any((t) => t.id == 'cbe_en_credit'), isFalse);
    expect(storage.read<String>(StorageKeys.remoteManifest), isNotNull);

    // Same manifest version again → up to date.
    expect((await tpl.checkForUpdates()).status, TemplateUpdateStatus.upToDate);
  });

  test('OTA: network failure falls back to cache without throwing', () async {
    await boot(client: MockClient((_) async => throw http.ClientException('no network')));
    final r = await Get.find<TemplateService>().checkForUpdates();
    expect(r.status, TemplateUpdateStatus.offline);
    expect(Get.find<TemplateService>().templates, isNotEmpty);
  });
}
