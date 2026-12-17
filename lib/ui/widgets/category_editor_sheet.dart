import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/categories_controller.dart';
import '../../app/data/defaults.dart';
import '../../app/models/entities.dart';
import '../../app/theme/app_theme.dart';
import 'common.dart';
import 'glass.dart';
import 'motion.dart';

/// Opens the category form for a brand-new category from anywhere (e.g. the
/// transaction detail page), without visiting the Categories screen.
/// Returns the new category's id, or null if the sheet was dismissed.
Future<String?> showNewCategorySheet({CategoryKind? kind}) =>
    showGlassSheet<String>(_NewCategorySheet(kind: kind));

/// Owns a throwaway [CategoriesController] for the sheet's lifetime. It is
/// disposed only when the sheet leaves the tree, i.e. after the closing
/// animation, so the text fields never outlive their controllers.
class _NewCategorySheet extends StatefulWidget {
  final CategoryKind? kind;
  const _NewCategorySheet({this.kind});

  @override
  State<_NewCategorySheet> createState() => _NewCategorySheetState();
}

class _NewCategorySheetState extends State<_NewCategorySheet> {
  late final CategoriesController _c = CategoriesController()..startEdit(null, widget.kind);

  @override
  void dispose() {
    _c.onClose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CategoryEditorSheet(controller: _c);
}

/// The category form (name, Amharic name, kind, icon, colour). Pops with the
/// saved category's id.
class CategoryEditorSheet extends StatelessWidget {
  final CategoriesController controller;
  const CategoryEditorSheet({super.key, required this.controller});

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
                        final id = controller.save();
                        if (id != null) Get.back(result: id);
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
