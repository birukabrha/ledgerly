import 'package:flutter/material.dart';

import '../../app/models/entities.dart';

/// Brand mark for an account's provider: the logo from
/// `assets/providers/<provider>.png` when one is bundled, otherwise a monogram
/// in the provider's brand colour on a white tile.
class ProviderBadge extends StatelessWidget {
  final Account account;
  final double size;
  const ProviderBadge(this.account, {super.key, this.size = 34});

  static const _brands = <String, ({String mark, Color color})>{
    'cbe': (mark: 'CBE', color: Color(0xFF6B2C91)),
    'telebirr': (mark: 'tb', color: Color(0xFF0A7BC2)),
    'boa': (mark: 'BoA', color: Color(0xFFD99A00)),
    'awash': (mark: 'AB', color: Color(0xFF0B3C7D)),
    'mpesa': (mark: 'M', color: Color(0xFF3FA535)),
    'dashen': (mark: 'DB', color: Color(0xFF00467F)),
  };

  /// Providers with a logo file in assets/providers/.
  static const _logos = <String>{};

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.32);
    final brand = _brands[account.provider];
    final Widget inner;
    if (_logos.contains(account.provider)) {
      inner = Padding(
        padding: EdgeInsets.all(size * 0.12),
        child: Image.asset(
          'assets/providers/${account.provider}.png',
          fit: BoxFit.contain,
        ),
      );
    } else if (account.kind == 'cash') {
      inner = Icon(
        Icons.payments_rounded,
        size: size * 0.55,
        color: const Color(0xFF1E9E6A),
      );
    } else if (brand != null) {
      inner = Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: size * 0.12),
            child: Text(
              brand.mark,
              style: TextStyle(
                color: brand.color,
                fontWeight: FontWeight.w800,
                fontSize: size * 0.4,
                letterSpacing: -0.5,
                height: 1,
              ),
            ),
          ),
        ),
      );
    } else {
      inner = Icon(
        account.kind == 'mobile_money'
            ? Icons.phone_iphone_rounded
            : Icons.account_balance_rounded,
        size: size * 0.5,
        color: const Color(0xFF4F46E5),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: inner,
    );
  }
}
