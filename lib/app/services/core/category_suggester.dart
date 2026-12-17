import '../../models/entities.dart';
import '../../models/transaction.dart';

class CategorySuggestion {
  final String categoryId;
  final double score;
  final String reason;
  const CategorySuggestion(this.categoryId, this.score, this.reason);

  /// Strong enough to auto-apply on bulk (historical) imports.
  bool get confident => score >= 5;
}

/// Learns from confirmed categorizations: same counterparty/merchant,
/// same sender, same reference pattern, recurring amount.
class CategorySuggester {
  static String _norm(String? s) =>
      (s ?? '').toLowerCase().replaceAll(RegExp(r'[^a-z0-9ሀ-፿]'), '');

  /// Leading letters of a reference ("FT26346ABCD" -> "FT"), which banks use
  /// to encode the channel (FT = funds transfer, ATM, POS …).
  static String _refPattern(String? r) =>
      RegExp(r'^[A-Za-z]+').firstMatch(r ?? '')?.group(0)?.toUpperCase() ?? '';

  static CategorySuggestion? suggest(
    LedgerTransaction t,
    Iterable<LedgerTransaction> history,
    List<LedgerCategory> categories,
  ) {
    final valid = {for (final c in categories) c.id: c};
    final scores = <String, double>{};
    final reasons = <String, String>{};
    final cp = _norm(t.counterparty);
    final refP = _refPattern(t.reference);
    final now = t.timestamp;

    for (final h in history) {
      final cat = h.categoryId;
      if (cat == null || !h.categoryConfirmed || h.id == t.id) continue;
      if (h.type != t.type || !valid.containsKey(cat)) continue;
      var s = 0.0;
      String? why;
      if (cp.isNotEmpty && cp == _norm(h.counterparty)) {
        s += 5;
        why = 'same_counterparty';
      }
      final sameSender = h.provider == t.provider;
      if (sameSender) s += 0.5;
      if (refP.length >= 2 && sameSender && refP == _refPattern(h.reference)) {
        s += 1;
        why ??= 'same_reference_pattern';
      }
      if (t.amount > 0 && (h.amount - t.amount).abs() <= t.amount * 0.01) {
        s += sameSender ? 2.5 : 1;
        why ??= 'recurring_amount';
      }
      if (s == 0) continue;
      // Recent behaviour counts more (half-life ~ 90 days).
      final ageDays = now.difference(h.timestamp).inDays.abs();
      s *= 1 / (1 + ageDays / 90);
      scores[cat] = (scores[cat] ?? 0) + s;
      reasons.putIfAbsent(cat, () => why ?? 'same_sender');
    }

    if (scores.isNotEmpty) {
      final best = scores.entries.reduce((a, b) => a.value >= b.value ? a : b);
      if (best.value >= 1) {
        return CategorySuggestion(best.key, best.value, reasons[best.key]!);
      }
    }

    // Fallback: category keywords against the counterparty and the part of
    // the SMS that describes this transaction. Footers, links and promos
    // ("Ethio telecom", "safaricom.et", "pay electricity, water…") would
    // otherwise send every message from a provider to the same category.
    final hay = '${t.counterparty ?? ''} ${describingText(t.rawText)}'.toLowerCase();
    for (final c in categories) {
      if (!c.appliesTo(t.type)) continue;
      for (final k in c.keywords) {
        if (k.isNotEmpty && hay.contains(k.toLowerCase())) {
          return CategorySuggestion(c.id, 1.5, 'keyword');
        }
      }
    }
    return null;
  }

  /// The SMS up to its balance sentence (where every bank / wallet format
  /// ends the transaction description), with links removed.
  static String describingText(String? raw) {
    if (raw == null) return '';
    var s = raw.replaceAll(RegExp(r'https?://\S+'), ' ');
    final cut = RegExp(r'balance|ቀሪ', caseSensitive: false).firstMatch(s);
    if (cut != null) s = s.substring(0, cut.start);
    return s;
  }
}
