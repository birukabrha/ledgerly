import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/models/entities.dart';
import '../../app/theme/app_theme.dart';

/// Primary balance hero. Intentionally ad-free and free of small tap targets.
class BalanceHeroCard extends StatelessWidget {
  final double total;
  final String currency;
  final List<Account> accounts;
  const BalanceHeroCard(
      {super.key, required this.total, required this.currency, required this.accounts});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [scheme.primary, Color.lerp(scheme.primary, scheme.tertiary, 0.55)!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('total_balance'.tr,
            style: TextStyle(color: scheme.onPrimary.withValues(alpha: 0.85))),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(Fmt.money(total, currency),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: scheme.onPrimary, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 4),
        Text('accounts_count'.trParams({'n': '${accounts.length}'}),
            style: TextStyle(color: scheme.onPrimary.withValues(alpha: 0.8), fontSize: 12)),
        if (accounts.isNotEmpty) ...[
          const SizedBox(height: 14),
          SizedBox(
            height: 58,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: accounts.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final a = accounts[i];
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: scheme.onPrimary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(a.name,
                            style: TextStyle(
                                color: scheme.onPrimary.withValues(alpha: 0.85), fontSize: 12)),
                        Text(Fmt.money(a.balance, a.currency),
                            style: TextStyle(
                                color: scheme.onPrimary, fontWeight: FontWeight.w700)),
                      ]),
                );
              },
            ),
          ),
        ],
      ]),
    );
  }
}
