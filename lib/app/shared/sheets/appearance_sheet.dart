import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_sheet_scaffold.dart';
import '../../services/appearance_service.dart';

class AppearanceSheet extends StatelessWidget {
  const AppearanceSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final appearance = Get.find<AppearanceService>();
    return AppSheetScaffold(
      title: 'Appearance',
      onClose: Get.back,
      bodyPadding: const EdgeInsets.fromLTRB(0, 4, 0, 16),
      body: Obx(
        () => Column(
          children: [
            for (final MapEntry(key: mode, value: label)
                in AppearanceService.labels.entries)
              Semantics(
                selected: mode == appearance.mode.value,
                child: InkWell(
                  onTap: () => appearance.setMode(mode),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Expanded(child: Text(label, style: AppText.name)),
                        Icon(
                          mode == appearance.mode.value
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          size: 22,
                          color: mode == appearance.mode.value
                              ? AppColors.primary
                              : AppColors.mutedForeground,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
