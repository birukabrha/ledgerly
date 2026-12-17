import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/models/entities.dart';
import '../../app/theme/app_theme.dart';
import 'motion.dart';
import 'provider_badge.dart';

/// Primary balance hero. Intentionally ad-free and free of small tap targets.
class BalanceHeroCard extends StatelessWidget {
  final double total;
  final String currency;
  final List<Account> accounts;
  const BalanceHeroCard({
    super.key,
    required this.total,
    required this.currency,
    required this.accounts,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    const white = Colors.white;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: AppColors.heroGradient,
        boxShadow: [
          BoxShadow(
            color: AppColors.indigo.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Stack(
          children: [
            // Decorative light orbs + glossy sheen.
            Positioned(
              right: -60,
              top: -70,
              child: _orb(220, white.withValues(alpha: 0.12)),
            ),
            Positioned(
              left: -40,
              bottom: -90,
              child: _orb(200, AppColors.aqua.withValues(alpha: 0.18)),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.center,
                    colors: [
                      white.withValues(alpha: 0.16),
                      white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: white.withValues(alpha: 0.22)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 22, 0, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 0, 22, 0),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                              color: white.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.account_balance_wallet_rounded,
                                size: 14,
                                color: white,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'total_balance'.tr,
                                style: t.labelMedium?.copyWith(
                                  color: white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'accounts_count'.trParams({
                            'n':
                                '${accounts.where((a) => a.includeInTotal).length}',
                          }),
                          style: t.labelMedium?.copyWith(
                            color: white.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 0, 22, 0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: AnimatedMoney(
                        total,
                        currency: currency,
                        duration: const Duration(milliseconds: 1200),
                        style: t.headlineLarge?.copyWith(
                          color: white,
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.2,
                        ),
                      ),
                    ),
                  ),
                  if (accounts.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 64,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: accounts.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (_, i) {
                          final a = accounts[i];
                          return FadeSlideIn(
                            index: i + 2,
                            // Accounts left out of the total are dimmed.
                            child: Opacity(
                              opacity: a.includeInTotal ? 1 : 0.5,
                              child: Container(
                                margin: i == 0
                                    ? const EdgeInsets.only(left: 10)
                                    : i == accounts.length - 1
                                    ? const EdgeInsets.only(right: 10)
                                    : null,
                                padding: const EdgeInsets.fromLTRB(
                                  10,
                                  8,
                                  14,
                                  8,
                                ),
                                decoration: BoxDecoration(
                                  color: white.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: white.withValues(alpha: 0.22),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    ProviderBadge(a),
                                    const SizedBox(width: 10),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          a.name,
                                          style: t.labelSmall?.copyWith(
                                            color: white.withValues(
                                              alpha: 0.85,
                                            ),
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        AnimatedMoney(
                                          a.balance,
                                          currency: a.currency,
                                          style: t.labelLarge?.copyWith(
                                            color: white,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _orb(double size, Color c) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(colors: [c, c.withValues(alpha: 0)]),
    ),
  );
}
