import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/onboarding_controller.dart';
import '../../app/services/android_sms_service.dart';

class OnboardingView extends GetView<OnboardingController> {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Obx(() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: SegmentedButton<String>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: 'en', label: Text('English')),
                        ButtonSegment(value: 'am', label: Text('አማርኛ')),
                      ],
                      selected: {controller.settings.language.value},
                      onSelectionChanged: (s) => controller.setLanguage(s.first),
                    ),
                  ),
                  const Spacer(),
                  Icon(Icons.account_balance_wallet_rounded, size: 72, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(height: 16),
                  Text('welcome_title'.tr,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text('welcome_body'.tr, textAlign: TextAlign.center),
                  const SizedBox(height: 28),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Icon(controller.isAndroid ? Icons.sms : Icons.ios_share),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(controller.isAndroid ? 'onb_android_title'.tr : 'onb_ios_title'.tr,
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ]),
                        const SizedBox(height: 8),
                        Text(controller.isAndroid ? 'onb_android_body'.tr : 'onb_ios_body'.tr),
                      ]),
                    ),
                  ),
                  const Spacer(),
                  if (controller.isAndroid &&
                      controller.sms.permission.value != SmsPermissionState.granted)
                    FilledButton(
                      onPressed: controller.grantSms,
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                      child: Text('grant_sms'.tr),
                    ),
                  const SizedBox(height: 8),
                  (controller.isAndroid && controller.sms.permission.value != SmsPermissionState.granted)
                      ? TextButton(onPressed: controller.finish, child: Text('skip_for_now'.tr))
                      : FilledButton(
                          onPressed: controller.finish,
                          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                          child: Text('get_started'.tr),
                        ),
                ])),
          ),
        ),
      );
}
