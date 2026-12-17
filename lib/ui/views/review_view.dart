import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/review_controller.dart';
import '../../app/theme/app_theme.dart';
import '../widgets/ad_banner.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';

/// "Needs Review": whitelisted SMS no template could parse.
class ReviewView extends GetView<ReviewController> {
  const ReviewView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return GlassScaffold(
      appBar: AppBar(
        title: Text('needs_review'.tr),
        actions: [
          IconButton(tooltip: 'reparse'.tr, icon: const Icon(Icons.replay_rounded), onPressed: controller.retryAll),
          const SizedBox(width: 4),
        ],
      ),
      bottomNavigationBar: const AdBanner(),
      body: Obx(() {
        final items = controller.service.items;
        if (items.isEmpty) {
          return EmptyState(
              icon: Icons.inbox_rounded, title: 'review_empty'.tr, message: 'review_empty_hint'.tr);
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, i) {
            final it = items[i];
            return FadeSlideIn(
              index: i,
              child: GlassCard(
                padding: const EdgeInsets.fromLTRB(16, 14, 10, 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const IconBubble(Icons.sms_rounded, color: AppColors.warning, size: 34),
                    const SizedBox(width: 10),
                    Expanded(child: Text(it.sender, style: t.titleMedium)),
                    Text(Fmt.dateTime(it.receivedAt), style: t.bodySmall),
                  ]),
                  const SizedBox(height: 10),
                  Text(it.body, maxLines: 6, overflow: TextOverflow.ellipsis, style: t.bodyMedium),
                  const SizedBox(height: 4),
                  Wrap(spacing: 2, children: [
                    TextButton.icon(
                      onPressed: () => controller.test(it),
                      icon: const Icon(Icons.science_rounded, size: 18),
                      label: Text('test'.tr),
                    ),
                    TextButton.icon(
                      onPressed: () => controller.logManually(it),
                      icon: const Icon(Icons.edit_note_rounded, size: 18),
                      label: Text('log_manually'.tr),
                    ),
                    TextButton.icon(
                      onPressed: () => controller.dismiss(it),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: Text('dismiss'.tr),
                      style: TextButton.styleFrom(foregroundColor: t.bodySmall?.color),
                    ),
                  ]),
                ]),
              ),
            );
          },
        );
      }),
    );
  }
}
