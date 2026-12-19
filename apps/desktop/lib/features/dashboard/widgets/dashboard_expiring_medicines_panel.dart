import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../dashboard_formatters.dart';
import '../data/dashboard_mock_data.dart';
import 'dashboard_panel.dart';

class DashboardExpiringMedicinesPanel extends StatelessWidget {
  const DashboardExpiringMedicinesPanel({
    required this.medicines,
    super.key,
  });

  final List<DashboardExpiringMedicine> medicines;

  @override
  Widget build(BuildContext context) {
    return DashboardPanel(
      title: 'Mendekati Kedaluwarsa',
      subtitle: 'Periksa batch dan rencanakan tindak lanjut',
      trailing: DashboardStatusBadge(
        label: '${medicines.length} item',
        color: AppColors.error,
      ),
      child: Column(
        children: [
          for (var index = 0; index < medicines.length; index++) ...[
            _ExpiringMedicineRow(medicine: medicines[index]),
            if (index != medicines.length - 1)
              const Divider(height: 1, color: Color(0xFFEEF1F4)),
          ],
        ],
      ),
    );
  }
}

class _ExpiringMedicineRow extends StatelessWidget {
  const _ExpiringMedicineRow({required this.medicine});

  final DashboardExpiringMedicine medicine;

  @override
  Widget build(BuildContext context) {
    final urgencyColor =
        medicine.daysRemaining <= 14 ? AppColors.error : AppColors.warning;

    return SizedBox(
      height: 70,
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  medicine.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  medicine.batch,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textHint,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatShortDashboardDate(medicine.expirationDate),
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              DashboardStatusBadge(
                label: '${medicine.daysRemaining} hari lagi',
                color: urgencyColor,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
