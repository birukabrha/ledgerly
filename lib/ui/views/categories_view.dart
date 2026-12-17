import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/categories_controller.dart';
import '../../app/models/entities.dart';
import '../../app/services/settings_service.dart';
import '../widgets/ad_banner.dart';
import '../widgets/category_editor_sheet.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';

class CategoriesView extends GetView<CategoriesController> {
  const CategoriesView({super.key});

  void _openEditor([LedgerCategory? c]) {
    controller.startEdit(c);
    showGlassSheet(CategoryEditorSheet(controller: controller));
  }

  @override
  Widget build(BuildContext context) {
    final lang = Get.find<SettingsService>().language.value;
    return GlassScaffold(
      appBar: AppBar(title: Text('categories'.tr)),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEditor(),
        child: const Icon(Icons.add_rounded),
      ),
      bottomNavigationBar: const AdBanner(),
      body: Obx(() => ReorderableListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            itemCount: controller.service.categories.length,
            onReorderItem: controller.reorder,
            proxyDecorator: (child, _, _) => Material(
              color: Colors.transparent,
              child: Transform.scale(scale: 1.03, child: child),
            ),
            itemBuilder: (_, i) {
              final c = controller.service.categories[i];
              return Padding(
                key: ValueKey(c.id),
                padding: const EdgeInsets.only(bottom: 10),
                child: FadeSlideIn(
                  index: i,
                  child: GlassCard(
                    padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
                    onTap: () => _openEditor(c),
                    child: Row(children: [
                      CategoryAvatar(c),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(c.label(lang),
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700)),
                          Text('cat_kind_${c.kind.name}'.tr, style: Theme.of(context).textTheme.bodySmall),
                        ]),
                      ),
                      if (!c.system)
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded),
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          onPressed: () => controller.delete(c),
                        ),
                      ReorderableDragStartListener(
                        index: i,
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Icon(Icons.drag_indicator_rounded,
                              color: Theme.of(context).colorScheme.onSurfaceVariant),
                        ),
                      ),
                    ]),
                  ),
                ),
              );
            },
          )),
    );
  }
}
