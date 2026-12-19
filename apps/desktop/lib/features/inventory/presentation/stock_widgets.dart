import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../models/inventory_item.dart';
import '../models/stock_movement.dart';

String formatMovementDateTime(DateTime dateTime) {
  return DateFormat('dd/MM/yyyy HH:mm').format(dateTime);
}

class StockStatusBadge extends StatelessWidget {
  const StockStatusBadge({required this.status, super.key});

  final StockStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      StockStatus.safe => ('Stok Aman', AppColors.success),
      StockStatus.low => ('Stok Menipis', AppColors.warning),
      StockStatus.out => ('Stok Habis', AppColors.error),
    };
    return _InventoryPillBadge(label: label, color: color);
  }
}

class MovementTypeBadge extends StatelessWidget {
  const MovementTypeBadge({required this.type, super.key});

  final StockMovementType type;

  @override
  Widget build(BuildContext context) {
    final color = switch (type) {
      StockMovementType.stockIn => AppColors.success,
      StockMovementType.stockOut => AppColors.warning,
      StockMovementType.stockAdjustment => AppColors.primary,
      StockMovementType.openingBalance => AppColors.accent,
    };
    return _InventoryPillBadge(label: type.label, color: color);
  }
}

class _InventoryPillBadge extends StatelessWidget {
  const _InventoryPillBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
