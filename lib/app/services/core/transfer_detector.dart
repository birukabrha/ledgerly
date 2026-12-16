import '../../data/app_config.dart';
import '../../models/transaction.dart';

/// Finds the opposite leg of an internal transfer: same amount, opposite
/// direction, different account, within [AppConfig.transferPairWindow].
class TransferDetector {
  static LedgerTransaction? findPair(
    LedgerTransaction t,
    Iterable<LedgerTransaction> candidates, {
    Duration window = AppConfig.transferPairWindow,
  }) {
    LedgerTransaction? best;
    Duration? bestGap;
    for (final c in candidates) {
      if (c.id == t.id || c.transferPairId != null) continue;
      if (c.type == t.type || c.accountId == t.accountId) continue;
      if ((c.amount - t.amount).abs() > 0.009) continue;
      final gap = c.timestamp.difference(t.timestamp).abs();
      if (gap > window) continue;
      if (bestGap == null || gap < bestGap) {
        best = c;
        bestGap = gap;
      }
    }
    return best;
  }
}
