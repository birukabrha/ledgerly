import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/onboarding_controller.dart';
import '../../app/services/android_sms_service.dart';
import '../../app/services/settings_service.dart';
import '../../app/theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';

class OnboardingView extends GetView<OnboardingController> {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return GlassScaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, viewport) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: viewport.maxHeight - 32),
              child: IntrinsicHeight(
                child: Obx(() {
                  final needsSms =
                      controller.isAndroid &&
                      controller.sms.permission.value !=
                          SmsPermissionState.granted;
                  final syncing = controller.sms.syncing.value;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: SizedBox(
                          width: 190,
                          child: GlassSegmented<String>(
                            dense: true,
                            values: const ['en', 'am'],
                            value: controller.settings.language.value,
                            label: (v) => v == 'en' ? 'English' : 'አማርኛ',
                            onChanged: controller.setLanguage,
                          ),
                        ),
                      ),
                      const Spacer(),
                      const FadeSlideIn(child: Center(child: _LogoOrb())),
                      const SizedBox(height: 28),
                      FadeSlideIn(
                        index: 1,
                        child: Text(
                          'welcome_title'.tr,
                          textAlign: TextAlign.center,
                          style: t.headlineMedium?.copyWith(
                            fontSize: 30,
                            height: 1.15,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      FadeSlideIn(
                        index: 2,
                        child: Text(
                          'welcome_body'.tr,
                          textAlign: TextAlign.center,
                          style: t.bodyLarge?.copyWith(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      FadeSlideIn(
                        index: 3,
                        child: GlassCard(
                          strong: true,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              IconBubble(
                                controller.isAndroid
                                    ? Icons.sms_rounded
                                    : Icons.ios_share_rounded,
                                color: AppColors.indigo,
                                size: 42,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      controller.isAndroid
                                          ? 'onb_android_title'.tr
                                          : 'onb_ios_title'.tr,
                                      style: t.titleMedium,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      controller.isAndroid
                                          ? 'onb_android_body'.tr
                                          : 'onb_ios_body'.tr,
                                      style: t.bodyMedium?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (needsSms) ...[
                        const SizedBox(height: 22),
                        FadeSlideIn(
                          index: 4,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('history_title'.tr, style: t.titleSmall),
                              const SizedBox(height: 10),
                              GlassSegmented<HistoryRange>(
                                dense: true,
                                values: HistoryRange.values,
                                value: controller.settings.historyRange.value,
                                label: (r) => r.labelKey.tr,
                                onChanged: controller.setHistoryRange,
                              ),
                              const SizedBox(height: 8),
                              Text('history_hint'.tr, style: t.bodySmall),
                            ],
                          ),
                        ),
                      ],
                      if (syncing) ...[
                        const SizedBox(height: 22),
                        _ImportProgress(sms: controller.sms),
                      ],
                      const Spacer(),
                      const SizedBox(height: 20),
                      FadeSlideIn(
                        index: 5,
                        child: GradientButton(
                          label: needsSms ? 'grant_sms'.tr : 'get_started'.tr,
                          icon: needsSms
                              ? Icons.sms_rounded
                              : Icons.arrow_forward_rounded,
                          onPressed: syncing
                              ? null
                              : (needsSms
                                    ? controller.grantSms
                                    : controller.finish),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 44,
                        child: needsSms
                            ? TextButton(
                                onPressed: controller.finish,
                                child: Text('skip_for_now'.tr),
                              )
                            : null,
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Glowing gradient app mark with a slow breathing pulse.
class _LogoOrb extends StatefulWidget {
  const _LogoOrb();

  @override
  State<_LogoOrb> createState() => _LogoOrbState();
}

class _LogoOrbState extends State<_LogoOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, child) {
      final v = Curves.easeInOut.transform(_c.value);
      return Container(
        width: 120,
        height: 120,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(38),
          gradient: AppColors.heroGradient,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.3),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.indigo.withValues(alpha: 0.16 + 0.09 * v),
              blurRadius: 24 + 12 * v,
              spreadRadius: 0,
            ),
            BoxShadow(
              color: AppColors.aqua.withValues(alpha: 0.11 * v),
              blurRadius: 36,
              offset: const Offset(20, 20),
            ),
          ],
        ),
        child: child,
      );
    },
    child: Stack(
      alignment: Alignment.center,
      children: [
        Positioned(
          top: 10,
          left: 14,
          right: 14,
          child: Container(
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withValues(alpha: 0.35),
                  Colors.white.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
        const Icon(
          Icons.account_balance_wallet_rounded,
          color: Colors.white,
          size: 56,
        ),
      ],
    ),
  );
}

/// "Reading messages… 120 of 480" with a bar, while the first import runs.
class _ImportProgress extends StatelessWidget {
  final AndroidSmsService sms;
  const _ImportProgress({required this.sms});

  @override
  Widget build(BuildContext context) => Obx(() {
    final total = sms.progressTotal.value;
    final done = sms.progressDone.value;
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'importing_progress'.trParams({'done': '$done', 'total': '$total'}),
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          total == 0
              ? const LinearProgressIndicator(
                  minHeight: 8,
                  borderRadius: BorderRadius.all(Radius.circular(8)),
                )
              : GlowBar(
                  value: done / total,
                  color: AppColors.indigo,
                  height: 8,
                ),
        ],
      ),
    );
  });
}
