import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../data/dashboard_mock_data.dart';
import 'dashboard_panel.dart';

class DashboardLowStockPanel extends StatelessWidget {
  const DashboardLowStockPanel({
    required this.products,
    super.key,
  });

  final List<DashboardLowStockProduct> products;

  @override
  Widget build(BuildContext context) {
    return DashboardPanel(
      title: 'Stok Menipis',
      subtitle: 'Perlu dipantau sebelum stok habis',
      trailing: DashboardStatusBadge(
        label: '${products.length} item',
        color: AppColors.warning,
      ),
      child: products.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'Semua stok produk dalam kondisi aman.',
                  style: TextStyle(color: AppColors.textHint, fontSize: 12),
                ),
              ),
            )
          : Column(
              children: [
                for (var index = 0; index < products.length; index++) ...[
                  _LowStockRow(product: products[index]),
                  if (index != products.length - 1)
                    const Divider(height: 1, color: Color(0xFFEEF1F4)),
                ],
              ],
            ),
    );
  }
}

class _LowStockRow extends StatelessWidget {
  const _LowStockRow({required this.product});

  final DashboardLowStockProduct product;

  @override
  Widget build(BuildContext context) {
    final critical = product.availableStock <= product.minimumStock ~/ 2;
    final statusColor = critical ? AppColors.error : AppColors.warning;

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
                  product.name,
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
                  product.category,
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
                '${product.availableStock} ${product.unit}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Min. ${product.minimumStock}',
                style: const TextStyle(
                  color: AppColors.textHint,
                  fontSize: 9,
                ),
              ),
              const SizedBox(height: 3),
              DashboardStatusBadge(
                label: critical ? 'Kritis' : 'Menipis',
                color: statusColor,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
