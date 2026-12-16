import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/entities.dart';
import '../services/sender_service.dart';

class SendersController extends GetxController {
  final SenderService service = Get.find();
  final addressCtrl = TextEditingController();
  final labelCtrl = TextEditingController();

  @override
  void onClose() {
    addressCtrl.dispose();
    labelCtrl.dispose();
    super.onClose();
  }

  Future<void> openEditor([WhitelistedSender? existing]) async {
    addressCtrl.text = existing?.address ?? '';
    labelCtrl.text = existing?.label ?? '';
    final ok = await Get.dialog<bool>(AlertDialog(
      title: Text(existing == null ? 'add_sender'.tr : 'edit_sender'.tr),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
          controller: addressCtrl,
          autofocus: true,
          decoration: InputDecoration(
              labelText: 'sender_address'.tr, helperText: 'sender_address_hint'.tr),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: labelCtrl,
          decoration: InputDecoration(labelText: 'sender_label'.tr),
        ),
      ]),
      actions: [
        TextButton(onPressed: () => Get.back(result: false), child: Text('cancel'.tr)),
        FilledButton(onPressed: () => Get.back(result: true), child: Text('save'.tr)),
      ],
    ));
    if (ok != true) return;
    final address = addressCtrl.text.trim();
    if (address.isEmpty) return;
    if (existing == null) {
      if (!service.add(address, labelCtrl.text)) {
        Get.snackbar('sender_exists'.tr, address, snackPosition: SnackPosition.BOTTOM);
      }
    } else {
      service.update(existing.copyWith(
          address: address,
          label: labelCtrl.text.trim().isEmpty ? address : labelCtrl.text.trim()));
    }
  }

  void toggle(WhitelistedSender s) => service.toggle(s);

  void remove(WhitelistedSender s) => service.remove(s.id);
}
