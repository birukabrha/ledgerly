import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/categories_controller.dart';
import '../../app/data/defaults.dart';
import '../../app/models/entities.dart';
import '../../app/theme/app_theme.dart';
import '../../app/services/settings_service.dart';
import '../widgets/ad_banner.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';

class CategoriesView extends GetView<CategoriesController> {
  const CategoriesView({super.key});

  void _openEditor([LedgerCategory? c]) {
    controller.startEdit(c);
    showGlassSheet(const _CategoryEditorSheet());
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

class _CategoryEditorSheet extends GetView<CategoriesController> {
  const _CategoryEditorSheet();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), // the sheet route already lifts it above the keyboard
        child: SingleChildScrollView(
          child: Obx(() => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      CategoryAvatar(
                          LedgerCategory(
                              id: '', name: '', icon: controller.icon.value, color: controller.color.value, order: 0),
                          size: 52),
                      const SizedBox(width: 14),
                      Text(controller.editing == null ? 'new_category'.tr : 'edit_category'.tr,
                          style: Theme.of(context).textTheme.titleLarge),
                    ]),
                    const SizedBox(height: 18),
                    TextField(controller: controller.nameCtrl, decoration: InputDecoration(labelText: 'name_en'.tr)),
                    const SizedBox(height: 10),
                    TextField(
                        controller: controller.nameAmCtrl, decoration: InputDecoration(labelText: 'name_am'.tr)),
                    const SizedBox(height: 14),
                    if (controller.editing?.system != true)
                      GlassSegmented<CategoryKind>(
                        values: CategoryKind.values,
                        value: controller.kind.value,
                        label: (k) => 'cat_kind_${k.name}'.tr,
                        onChanged: (k) => controller.kind.value = k,
                      ),
                    SectionHeader('icon'.tr),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final e in kCategoryIcons.entries)
                        _IconOption(
                          icon: e.value,
                          color: Color(controller.color.value),
                          selected: controller.icon.value == e.key,
                          onTap: () => controller.icon.value = e.key,
                        ),
                    ]),
                    SectionHeader('color'.tr),
                    Wrap(spacing: 12, runSpacing: 12, children: [
                      for (final c in kCategoryColors)
                        Pressable(
                          scale: 0.88,
                          child: GestureDetector(
                            onTap: () => controller.color.value = c,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(c),
                                border: Border.all(
                                    color: Colors.white.withValues(alpha: controller.color.value == c ? 1 : 0),
                                    width: 3),
                                boxShadow: [
                                  BoxShadow(
                                    color: Color(c).withValues(alpha: controller.color.value == c ? 0.3 : 0.1),
                                    blurRadius: controller.color.value == c ? 7 : 3,
                                  ),
                                ],
                              ),
                              child: controller.color.value == c
                                  ? const Icon(Icons.check_rounded, size: 18, color: Colors.white)
                                  : null,
                            ),
                          ),
                        ),
                    ]),
                    const SizedBox(height: 24),
                    GradientButton(
                      label: 'save'.tr,
                      icon: Icons.check_rounded,
                      onPressed: () {
                        if (controller.save()) Get.back();
                      },
                    ),
                  ])),
        ),
      );
}

class _IconOption extends StatelessWidget {
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _IconOption({required this.icon, required this.color, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final g = Glass.of(context);
    return Pressable(
      scale: 0.9,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            color: selected ? color.withValues(alpha: 0.2) : g.fill,
            border: Border.all(color: selected ? color : g.border, width: selected ? 1.6 : 1),
          ),
          child: Icon(icon, size: 22, color: selected ? color : Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ),
    );
  }
}
