import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../app/controllers/shell_controller.dart';
import '../../app/theme/app_theme.dart';
import '../widgets/glass.dart';
import 'home_view.dart';
import 'insights_view.dart';
import 'settings_view.dart';
import 'transactions_view.dart';

class ShellView extends GetView<ShellController> {
  const ShellView({super.key});

  static const _tabs = [
    HomeView(),
    TransactionsView(),
    InsightsView(),
    SettingsView(),
  ];

  @override
  Widget build(BuildContext context) => Obx(() {
    final current = controller.tab.value;
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: current,
        children: [
          // Hidden tabs keep their state but must not take part in Hero
          // flights (the same transaction can be on Home and Transactions).
          for (var i = 0; i < _tabs.length; i++)
            HeroMode(enabled: i == current, child: _tabs[i]),
        ],
      ),
      bottomNavigationBar: _GlassNavBar(current: current, onTap: controller.go),
      floatingActionButton: current == 0 ? const HomeAddFab() : null,
    );
  });
}

class _NavItem {
  final IconData icon;
  final IconData selected;
  final String label;
  const _NavItem(this.icon, this.selected, this.label);
}

class _GlassNavBar extends StatelessWidget {
  final int current;
  final ValueChanged<int> onTap;
  const _GlassNavBar({required this.current, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final items = [
      _NavItem(Icons.home_outlined, Icons.home_rounded, 'home'.tr),
      _NavItem(
        Icons.receipt_long_outlined,
        Icons.receipt_long_rounded,
        'transactions'.tr,
      ),
      _NavItem(Icons.insights_outlined, Icons.insights_rounded, 'insights'.tr),
      _NavItem(Icons.settings_outlined, Icons.settings_rounded, 'settings'.tr),
    ];
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
        child: FrostedPanel(
          radius: 25,
          padding: const EdgeInsets.all(4),
          child: SizedBox(
            height: 50,
            child: LayoutBuilder(
              builder: (_, c) {
                final w = c.maxWidth / items.length;
                return Stack(
                  children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 380),
                      curve: Curves.easeOutBack,
                      left: w * current + 2,
                      top: 0,
                      bottom: 0,
                      width: w - 4,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          gradient: AppColors.heroGradient,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.indigo.withValues(alpha: 0.2),
                              blurRadius: 9.6,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < items.length; i++)
                          Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                if (i != current)
                                  HapticFeedback.selectionClick();
                                onTap(i);
                              },
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AnimatedScale(
                                    scale: i == current ? 1.06 : 1,
                                    duration: const Duration(milliseconds: 260),
                                    curve: Curves.easeOutBack,
                                    child: Icon(
                                      i == current
                                          ? items[i].selected
                                          : items[i].icon,
                                      color: i == current
                                          ? Colors.white
                                          : scheme.onSurfaceVariant,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 220),
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall!
                                        .copyWith(
                                          fontSize: 10.5,
                                          color: i == current
                                              ? Colors.white
                                              : scheme.onSurfaceVariant,
                                          fontWeight: i == current
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                        ),
                                    // Shrinks long labels ("Transactions", Amharic) to
                                    // stay inside the highlight instead of spilling out.
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          items[i].label,
                                          maxLines: 1,
                                          softWrap: false,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
