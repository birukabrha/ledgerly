import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/review_controller.dart';
import '../../app/theme/app_theme.dart';
import '../widgets/ad_banner.dart';
import '../widgets/common.dart';

/// "Needs Review": whitelisted SMS no template could parse.
class ReviewView extends GetView<ReviewController> {
  const ReviewView({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text('needs_review'.tr),
          actions: [IconButton(tooltip: 'reparse'.tr, icon: const Icon(Icons.replay), onPressed: controller.retryAll)],
        ),
        bottomNavigationBar: const AdBanner(),
        body: Obx(() {
          final items = controller.service.items;
          if (items.isEmpty) {
            return EmptyState(icon: Icons.inbox_outlined, title: 'review_empty'.tr, message: 'review_empty_hint'.tr);
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final it = items[i];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 8, 4),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(it.sender, style: const TextStyle(fontWeight: FontWeight.w700))),
                      Text(Fmt.dateTime(it.receivedAt), style: Theme.of(context).textTheme.bodySmall),
                    ]),
                    const SizedBox(height: 6),
                    Text(it.body, maxLines: 6, overflow: TextOverflow.ellipsis),
                    Wrap(spacing: 4, children: [
                      TextButton(onPressed: () => controller.test(it), child: Text('test'.tr)),
                      TextButton(onPressed: () => controller.createTemplate(it), child: Text('map_template'.tr)),
                      TextButton(onPressed: () => controller.logManually(it), child: Text('log_manually'.tr)),
                      TextButton(onPressed: () => controller.dismiss(it), child: Text('dismiss'.tr)),
                    ]),
                  ]),
                ),
              );
            },
          );
        }),
      );
}
