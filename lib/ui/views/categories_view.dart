import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/categories_controller.dart';
import '../../app/data/defaults.dart';
import '../../app/models/entities.dart';
import '../../app/services/settings_service.dart';
import '../widgets/ad_banner.dart';
import '../widgets/common.dart';

class CategoriesView extends GetView<CategoriesController> {
  const CategoriesView({super.key});

  void _openEditor([LedgerCategory? c]) {
    controller.startEdit(c);
    Get.bottomSheet(const _CategoryEditorSheet(), isScrollControlled: true);
  }

  @override
  Widget build(BuildContext context) {
    final lang = Get.find<SettingsService>().language.value;
    return Scaffold(
      appBar: AppBar(title: Text('categories'.tr)),
      floatingActionButton: FloatingActionButton(onPressed: () => _openEditor(), child: const Icon(Icons.add)),
      bottomNavigationBar: const AdBanner(),
      body: Obx(() => ReorderableListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
            itemCount: controller.service.categories.length,
            onReorderItem: controller.reorder,
            itemBuilder: (_, i) {
              final c = controller.service.categories[i];
              return ListTile(
                key: ValueKey(c.id),
                leading: CategoryAvatar(c),
                title: Text(c.label(lang)),
                subtitle: Text('cat_kind_${c.kind.name}'.tr),
                onTap: () => _openEditor(c),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (!c.system)
                    IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => controller.delete(c)),
                  ReorderableDragStartListener(index: i, child: const Icon(Icons.drag_handle)),
                ]),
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
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
        child: SingleChildScrollView(
          child: Obx(() => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  CategoryAvatar(
                      LedgerCategory(id: '', name: '', icon: controller.icon.value, color: controller.color.value, order: 0),
                      size: 48),
                  const SizedBox(width: 12),
                  Text(controller.editing == null ? 'new_category'.tr : 'edit_category'.tr,
                      style: Theme.of(context).textTheme.titleLarge),
                ]),
                const SizedBox(height: 16),
                TextField(controller: controller.nameCtrl, decoration: InputDecoration(labelText: 'name_en'.tr)),
                const SizedBox(height: 10),
                TextField(controller: controller.nameAmCtrl, decoration: InputDecoration(labelText: 'name_am'.tr)),
                const SizedBox(height: 12),
                if (controller.editing?.system != true)
                  SegmentedButton<CategoryKind>(
                    segments: [
                      for (final k in CategoryKind.values) ButtonSegment(value: k, label: Text('cat_kind_${k.name}'.tr)),
                    ],
                    selected: {controller.kind.value},
                    onSelectionChanged: (s) => controller.kind.value = s.first,
                  ),
                SectionHeader('icon'.tr),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final e in kCategoryIcons.entries)
                    ChoiceChip(
                      label: Icon(e.value, size: 20),
                      selected: controller.icon.value == e.key,
                      onSelected: (_) => controller.icon.value = e.key,
                    ),
                ]),
                SectionHeader('color'.tr),
                Wrap(spacing: 10, runSpacing: 10, children: [
                  for (final c in kCategoryColors)
                    GestureDetector(
                      onTap: () => controller.color.value = c,
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: Color(c),
                        child: controller.color.value == c ? const Icon(Icons.check, size: 18, color: Colors.white) : null,
                      ),
                    ),
                ]),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () {
                    if (controller.save()) Get.back();
                  },
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                  child: Text('save'.tr),
                ),
              ])),
        ),
      );
}
