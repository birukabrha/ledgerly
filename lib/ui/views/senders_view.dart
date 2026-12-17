import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/senders_controller.dart';
import '../widgets/ad_banner.dart';
import '../widgets/glass.dart';
import '../widgets/common.dart';

class SendersView extends GetView<SendersController> {
  const SendersView({super.key});

  @override
  Widget build(BuildContext context) => GlassScaffold(
        appBar: AppBar(title: Text('senders'.tr)),
        floatingActionButton: FloatingActionButton(
          onPressed: () => controller.openEditor(),
          child: const Icon(Icons.add),
        ),
        bottomNavigationBar: const AdBanner(),
        body: Obx(() {
          final list = controller.service.senders;
          if (list.isEmpty) {
            return EmptyState(icon: Icons.verified_user_outlined, title: 'no_senders'.tr, message: 'senders_hint'.tr);
          }
          return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 96), children: [
            Text('senders_hint'.tr, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            for (final s in list)
              Dismissible(
                key: ValueKey(s.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: const Icon(Icons.delete_outline),
                ),
                onDismissed: (_) => controller.remove(s),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: CircleAvatar(child: Text(s.address.characters.first.toUpperCase())),
                  title: Text(s.label),
                  subtitle: Text(s.address),
                  onTap: () => controller.openEditor(s),
                  trailing: Switch(value: s.active, onChanged: (_) => controller.toggle(s)),
                ),
              ),
          ]);
        }),
      );
}
