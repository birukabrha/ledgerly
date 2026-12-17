import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ledgerly/app/data/defaults.dart';
import 'package:ledgerly/app/models/entities.dart';
import 'package:ledgerly/app/models/sms_template.dart';
import 'package:ledgerly/app/models/transaction.dart';
import 'package:ledgerly/app/services/core/category_suggester.dart';
import 'package:ledgerly/app/services/core/template_engine.dart';
import 'package:ledgerly/app/services/core/template_merger.dart';
import 'package:ledgerly/app/services/core/template_validator.dart';
import 'package:ledgerly/app/services/core/transfer_detector.dart';

void main() {
  final raw = jsonDecode(
      File('assets/templates/baseline_templates.json').readAsStringSync());
  final validation = TemplateValidator.validateManifest(raw,
      origin: TemplateOrigin.bundled);
  final templates = validation.templates;
  final engine = TemplateEngine();

  group('bundled baseline', () {
    test('every bundled template validates and parses its sample', () {
      expect(validation.ok, isTrue, reason: validation.fatal);
      expect(validation.issues, isEmpty,
          reason: validation.issues.join('\n'));
      expect(templates.length, (raw['templates'] as List).length);
    });

    ParsedSms parse(String sender, String body) {
      final r = engine.parse(sender, body,
          templates.where((t) => t.enabledByDefault).toList());
      expect(r, isNotNull, reason: 'no template matched: $body');
      return r!;
    }

    test('CBE English debit', () {
      final r = parse('CBE', templates.firstWhere((t) => t.id == 'cbe_en_debit').sample!);
      expect(r.type, TxnType.debit);
      expect(r.amount, 1250.0);
      expect(r.balance, 23480.75);
      expect(r.accountMask, '1*****6789');
      expect(r.counterparty, 'Selam Tesfaye');
      expect(r.reference, 'FT26346ABCD');
      expect(r.accountId, 'cbe:6789');
    });

    test('CBE English credit', () {
      final r = parse('CBE', templates.firstWhere((t) => t.id == 'cbe_en_credit').sample!);
      expect(r.type, TxnType.credit);
      expect(r.amount, 15000.0);
      expect(r.balance, 38480.75);
      expect(r.counterparty, 'Ethio Engineering PLC');
    });

    test('CBE Amharic debit / credit share the English account id', () {
      final d = parse('CBE', templates.firstWhere((t) => t.id == 'cbe_am_debit').sample!);
      expect(d.type, TxnType.debit);
      expect(d.amount, 1250.0);
      expect(d.balance, 23480.75);
      expect(d.accountId, 'cbe:6789');
      final c = parse('CBE', templates.firstWhere((t) => t.id == 'cbe_am_credit').sample!);
      expect(c.type, TxnType.credit);
      expect(c.amount, 15000.0);
    });

    test('telebirr English + Amharic', () {
      final s = parse('127', templates.firstWhere((t) => t.id == 'telebirr_en_sent').sample!);
      expect(s.type, TxnType.debit);
      expect(s.template.id, 'telebirr_en_sent');
      expect(s.amount, 150.0);
      expect(s.counterparty, 'Hana Girma');
      expect(s.reference, 'DLG0AAA1AA');
      expect(s.balance, 309.58);

      final r = parse('telebirr', templates.firstWhere((t) => t.id == 'telebirr_en_received').sample!);
      expect(r.template.id, 'telebirr_en_received');
      expect(r.type, TxnType.credit);
      expect(r.amount, 1000.0);
      expect(r.counterparty, 'Selam Tesfaye');
      expect(r.balance, 3592.58);
      expect(r.transferHint, isFalse); // from a person, not a bank

      final am = parse('telebirr', templates.firstWhere((t) => t.id == 'telebirr_am_sent').sample!);
      expect(am.type, TxnType.debit);
      expect(am.amount, 300.0);
      expect(am.counterparty, 'ሀና ግርማ');
      expect(am.balance, 1520.40);

      final amr = parse('telebirr', templates.firstWhere((t) => t.id == 'telebirr_am_received').sample!);
      expect(amr.type, TxnType.credit);
      expect(amr.counterparty, 'አበበ ከበደ');
      expect(amr.amount, 500.0);
    });

    test('telebirr real formats: bank, fuel, merchant, bill', () {
      ParsedSms p(String id) {
        final r = parse('telebirr', templates.firstWhere((t) => t.id == id).sample!);
        expect(r.template.id, id, reason: 'picked by the specific template');
        return r;
      }

      final toBank = p('telebirr_en_to_bank');
      expect(toBank.type, TxnType.debit);
      expect(toBank.amount, 1000.0);
      expect(toBank.balance, 2592.58);
      expect(toBank.counterparty, 'Bank of Abyssinia');
      expect(toBank.reference, 'DLE0AAA4DD'); // not the empty bank reference
      expect(toBank.transferHint, isTrue);

      final fromBank = p('telebirr_en_from_bank');
      expect(fromBank.type, TxnType.credit);
      expect(fromBank.amount, 3800.0);
      expect(fromBank.balance, 5030.58);
      expect(fromBank.counterparty, 'Bank of Abyssinia');
      expect(fromBank.reference, 'DLE0AAA5EE');
      expect(fromBank.transferHint, isTrue);

      final fuel = p('telebirr_en_fuel');
      expect(fuel.type, TxnType.debit);
      expect(fuel.amount, 2500.0);
      expect(fuel.balance, 1092.58);
      expect(fuel.counterparty, 'SAMPLE FUEL STATION');
      expect(fuel.reference, 'DLE0AAA3CC');

      final shop = p('telebirr_en_merchant');
      expect(shop.amount, 253.81);
      expect(shop.balance, 914.58);
      expect(shop.counterparty, 'SAMPLE MOBILITY SHARE COMPANY');
      expect(shop.reference, 'DLD0AAA6FF');

      final bill = p('telebirr_en_bill');
      expect(bill.amount, 3700.01);
      expect(bill.balance, 18684.96);
      expect(bill.counterparty, '800000000');
      expect(bill.reference, 'DJU0AAA7GG');
    });

    test('pasted telebirr texts (unknown sender) pick the specific template', () {
      final enabled = templates.where((t) => t.enabledByDefault).toList();
      for (final id in [
        'telebirr_en_sent', 'telebirr_en_received', 'telebirr_en_to_bank', 'telebirr_en_from_bank',
        'telebirr_en_fuel', 'telebirr_en_merchant', 'telebirr_en_bill',
      ]) {
        final body = templates.firstWhere((t) => t.id == id).sample!;
        expect(engine.parse(null, body, enabled)?.template.id, id);
      }
    });

    test('auto type templates resolve by keyword', () {
      // Birr only: an SMS in another currency is not recorded.
      expect(
          engine.parse('BoA', 'Dear Customer, USD 40.00 has been deposited to your account 12****89 on 11-Dec-2026. Balance USD 140.00. Ref BOA0001112',
              templates),
          isNull);
      final d = parse('BoA', 'Dear Customer, ETB 40.00 has been deposited to your account 12****89 on 11-Dec-2026. Balance ETB 140.00. Ref BOA0001112');
      expect(d.type, TxnType.credit);
      expect(d.currency, 'ETB');
      final a = parse('AwashBank', 'Dear Customer, your account 0132****001 has been credited with ETB 1,000.00 on 2026-12-10. Available balance: ETB 10,550.00. Ref: AWB654321');
      expect(a.type, TxnType.credit);
      expect(a.balance, 10550.0);
    });

    test('Bank of Abyssinia credit / debit (real format)', () {
      final c = parse('BoA', templates.firstWhere((t) => t.id == 'boa_en_credit').sample!);
      expect(c.template.id, 'boa_en_credit');
      expect(c.type, TxnType.credit);
      expect(c.amount, 1500.0);
      expect(c.currency, 'ETB');
      expect(c.balance, 1553.36);
      expect(c.accountMask, '1*****23');
      expect(c.counterparty, 'Hana Girma Tadesse');
      expect(c.reference, 'FT26350ABCDE12345');
      expect(c.accountId, 'boa:23');

      final d = parse('BoA', templates.firstWhere((t) => t.id == 'boa_en_debit').sample!);
      expect(d.template.id, 'boa_en_debit');
      expect(d.type, TxnType.debit);
      expect(d.amount, 1005.41);
      expect(d.balance, 53.36);
      expect(d.reference, 'FT26348FGHIJ67890');
      expect(d.accountId, 'boa:23');
    });

    test('M-PESA received / sent / merchant payment', () {
      final r = parse('M-PESA', templates.firstWhere((t) => t.id == 'mpesa_en_received').sample!);
      expect(r.template.id, 'mpesa_en_received');
      expect(r.type, TxnType.credit);
      expect(r.amount, 1100.0);
      expect(r.balance, 1103.90);
      expect(r.counterparty, 'CBE Birr - AbebeKebede');
      expect(r.reference, 'ULF000AAA1');
      expect(r.transferHint, isTrue);
      expect(r.accountId, 'mpesa:main');

      final s = parse('M-PESA', templates.firstWhere((t) => t.id == 'mpesa_en_sent').sample!);
      expect(s.template.id, 'mpesa_en_sent');
      expect(s.type, TxnType.debit);
      expect(s.amount, 90.63);
      expect(s.balance, 3.90);
      expect(s.counterparty, 'Hana Girma Tadesse');
      expect(s.reference, 'UL900AAA2B');
      expect(s.transferHint, isFalse);

      final p = parse('M-PESA', templates.firstWhere((t) => t.id == 'mpesa_en_paid').sample!);
      expect(p.template.id, 'mpesa_en_paid');
      expect(p.type, TxnType.debit);
      expect(p.amount, 460.0);
      expect(p.balance, 643.90);
      expect(p.counterparty, 'London Cafe');
      expect(p.reference, 'ULF600AAA3');
    });

    test('pasted BoA / M-PESA texts (unknown sender) pick the right template', () {
      final enabled = templates.where((t) => t.enabledByDefault).toList();
      for (final id in ['boa_en_credit', 'boa_en_debit', 'mpesa_en_received', 'mpesa_en_sent', 'mpesa_en_paid']) {
        final body = templates.firstWhere((t) => t.id == id).sample!;
        expect(engine.parse(null, body, enabled)?.template.id, id);
      }
    });

    test('sender scoping: CBE text from unknown sender only parses when sender is unknown (paste)', () {
      final body = templates.firstWhere((t) => t.id == 'cbe_en_debit').sample!;
      final enabled = templates.where((t) => t.enabledByDefault).toList();
      expect(engine.parse('RandomShop', body, enabled), isNull);
      expect(engine.parse(null, body, enabled), isNotNull);
    });

    test('non-financial text from a whitelisted sender is not parsed', () {
      expect(
          engine.parse('CBE', 'Dear customer, our branches will be closed on Friday.',
              templates),
          isNull);
    });
  });

  group('helpers', () {
    test('amount parsing', () {
      expect(TemplateEngine.parseAmount('ETB 1,234,567.89'), 1234567.89);
      expect(TemplateEngine.parseAmount('1.234,50'), 1234.5);
      expect(TemplateEngine.parseAmount('100.00.'), 100.0);
      expect(TemplateEngine.parseAmount('abc'), isNull);
    });

    test('sender normalization', () {
      expect(TemplateEngine.sendersEqual('CBE-Bank', 'cbe bank'), isTrue);
      expect(TemplateEngine.sendersEqual('+251911234567', '0911234567'), isTrue);
      expect(TemplateEngine.sendersEqual('127', '128'), isFalse);
    });

    test('fingerprint ignores whitespace/case differences (duplicate guard)', () {
      expect(TemplateEngine.fingerprint('CBE', 'Hello  World'),
          TemplateEngine.fingerprint('cbe', 'hello world '));
      expect(TemplateEngine.fingerprint('CBE', 'a'),
          isNot(TemplateEngine.fingerprint('CBE', 'b')));
    });
  });

  group('validator', () {
    Map<String, dynamic> manifest(List<Map<String, dynamic>> ts,
            {int schema = 1, String minApp = '1.0.0'}) =>
        {
          'schemaVersion': schema,
          'manifestVersion': 2,
          'minAppVersion': minApp,
          'templates': ts,
        };
    final good = {
      'id': 'x_bank_debit',
      'provider': 'x',
      'match': 'debited',
      'type': 'debit',
      'fields': {'amount': r'ETB\s*([\d,.]+)'},
      'sample': 'debited ETB 10.00',
    };

    test('rejects newer schema and newer minAppVersion', () {
      expect(TemplateValidator.validateManifest(manifest([good], schema: 99)).ok, isFalse);
      expect(TemplateValidator.validateManifest(manifest([good], minApp: '9.0.0')).ok, isFalse);
      expect(TemplateValidator.validateManifest('not json').ok, isFalse);
    });

    test('drops individual bad templates, keeps good ones', () {
      final v = TemplateValidator.validateManifest(manifest([
        good,
        {...good, 'id': 'bad_regex', 'match': '([unclosed'},
        {...good, 'id': 'bad_flags', 'match': '(?i)debited'},
        {...good, 'id': 'redos', 'fields': {'amount': r'(a+)+b'}},
        {...good, 'id': 'no_amount', 'fields': <String, String>{}},
        {...good, 'id': 'bad_sample', 'sample': 'nothing here'},
        {...good, 'id': 'bad_type', 'type': 'refund'},
      ]));
      expect(v.ok, isTrue);
      expect(v.templates.map((t) => t.id), ['x_bank_debit']);
      expect(v.issues.length, 6);
    });

    test('all-invalid manifest is rejected (cached set stays active)', () {
      final v = TemplateValidator.validateManifest(
          manifest([{...good, 'match': '('}]));
      expect(v.ok, isFalse);
    });
  });

  group('merger', () {
    SmsTemplate t(String id, int v, TemplateOrigin o,
            {String? overrides, int? base}) =>
        SmsTemplate(
            id: id,
            version: v,
            provider: 'p',
            providerName: 'P',
            accountKind: 'bank',
            language: 'en',
            senders: const [],
            match: 'x',
            kind: TemplateKind.debit,
            fields: const {'amount': '(1)'},
            origin: o,
            overridesId: overrides,
            baseVersion: base);

    test('remote updates bundled, user override survives and reports conflict', () {
      final r = TemplateMerger.merge(
        bundled: [t('a', 1, TemplateOrigin.bundled), t('b', 1, TemplateOrigin.bundled)],
        remote: [t('a', 2, TemplateOrigin.remote), t('c', 1, TemplateOrigin.remote)],
        user: [t('user_b', 1, TemplateOrigin.user, overrides: 'b', base: 1),
               t('user_a', 1, TemplateOrigin.user, overrides: 'a', base: 1)],
      );
      final ids = r.effective.map((e) => e.id).toSet();
      expect(ids, {'c', 'user_a', 'user_b'});
      expect(r.conflicts.map((c) => c.upstream.id), ['a']);
    });

    test('stale remote cache does not beat newer bundled template', () {
      final r = TemplateMerger.merge(
          bundled: [t('a', 3, TemplateOrigin.bundled)],
          remote: [t('a', 2, TemplateOrigin.remote)],
          user: const []);
      expect(r.effective.single.version, 3);
    });
  });

  group('suggestion & transfers', () {
    LedgerTransaction tx(String id, TxnType type, double amt, String acct,
            {String? cp, String? cat, DateTime? at, String provider = 'cbe', String? raw}) =>
        LedgerTransaction(
            id: id,
            type: type,
            amount: amt,
            currency: 'ETB',
            accountId: acct,
            provider: provider,
            sender: provider,
            counterparty: cp,
            timestamp: at ?? DateTime(2026, 12, 1, 10),
            source: TxnSource.paste,
            rawText: raw,
            categoryId: cat,
            categoryConfirmed: cat != null);
    const cats = [
      LedgerCategory(id: 'food', name: 'Food', icon: 'food', color: 0, order: 0, keywords: ['cafe']),
      LedgerCategory(id: 'rent', name: 'Rent', icon: 'home', color: 0, order: 1),
    ];

    test('same counterparty wins', () {
      final s = CategorySuggester.suggest(
          tx('n', TxnType.debit, 99, 'a', cp: 'Selam Tesfaye'),
          [tx('h1', TxnType.debit, 5000, 'a', cp: 'Selam Tesfaye', cat: 'rent'),
           tx('h2', TxnType.debit, 99, 'a', cp: 'Kaldis', cat: 'food')],
          cats);
      expect(s!.categoryId, 'rent');
      expect(s.reason, 'same_counterparty');
    });

    test('keyword fallback', () {
      final s = CategorySuggester.suggest(
          tx('n', TxnType.debit, 10, 'a', cp: 'Tomoca Cafe'), const [], cats);
      expect(s?.categoryId, 'food');
    });

    test('keyword fallback ignores provider footers, links and promos', () {
      String? cat(String id, TxnType type) {
        final body = templates.firstWhere((t) => t.id == id).sample!;
        final p = engine.parse(null, body, templates)!;
        return CategorySuggester.suggest(
                tx('k', type, p.amount, 'a', cp: p.counterparty, raw: body), const [], kDefaultCategories)
            ?.categoryId;
      }

      // "Ethio telecom" footer / "pay electricity, water…" promo must not win.
      expect(cat('telebirr_en_fuel', TxnType.debit), 'transport');
      expect(cat('telebirr_en_merchant', TxnType.debit), 'transport');
      expect(cat('telebirr_en_bill', TxnType.debit), 'bills');
      expect(cat('telebirr_en_sent', TxnType.debit), isNull);
      // "safaricom.et" receipt link must not make every M-PESA payment a bill.
      expect(cat('mpesa_en_paid', TxnType.debit), 'food'); // "London Cafe"
    });

    test('pairs bank debit with mobile-money credit', () {
      final debit = tx('d', TxnType.debit, 2000, 'cbe:1', at: DateTime(2026, 12, 12, 19));
      final credit = tx('c', TxnType.credit, 2000, 'telebirr:main',
          at: DateTime(2026, 12, 12, 19, 1), provider: 'telebirr');
      final other = tx('o', TxnType.credit, 2000, 'telebirr:main',
          at: DateTime(2026, 12, 12, 23), provider: 'telebirr');
      expect(TransferDetector.findPair(debit, [credit, other])?.id, 'c');
      expect(TransferDetector.findPair(debit, [other]), isNull);
    });
  });
}
