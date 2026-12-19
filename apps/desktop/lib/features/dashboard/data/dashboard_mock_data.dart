import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

enum DashboardTransactionStatus { completed, processing }

class DashboardSummaryMetric {
  const DashboardSummaryMetric({
    required this.label,
    required this.value,
    required this.detail,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final String detail;
  final IconData icon;
  final Color color;
}

class DashboardSalesPoint {
  const DashboardSalesPoint({
    required this.date,
    required this.amount,
  });

  final DateTime date;
  final int amount;
}

class DashboardTransaction {
  const DashboardTransaction({
    required this.id,
    required this.time,
    required this.productCount,
    required this.total,
    required this.status,
  });

  final String id;
  final String time;
  final int productCount;
  final int total;
  final DashboardTransactionStatus status;
}

class DashboardLowStockProduct {
  const DashboardLowStockProduct({
    required this.name,
    required this.category,
    required this.availableStock,
    required this.minimumStock,
    required this.unit,
  });

  final String name;
  final String category;
  final int availableStock;
  final int minimumStock;
  final String unit;
}

class DashboardExpiringMedicine {
  const DashboardExpiringMedicine({
    required this.name,
    required this.batch,
    required this.expirationDate,
    required this.daysRemaining,
  });

  final String name;
  final String batch;
  final DateTime expirationDate;
  final int daysRemaining;
}

abstract final class DashboardMockData {
  static const summary = <DashboardSummaryMetric>[
    DashboardSummaryMetric(
      label: 'Omzet Hari Ini',
      value: 'Rp 4,82 jt',
      detail: '+8,4% dibanding kemarin',
      icon: Icons.payments_outlined,
      color: AppColors.primary,
    ),
    DashboardSummaryMetric(
      label: 'Transaksi Hari Ini',
      value: '128',
      detail: 'Transaksi selesai hari ini',
      icon: Icons.point_of_sale_rounded,
      color: AppColors.accent,
    ),
    DashboardSummaryMetric(
      label: 'Produk Terjual',
      value: '286',
      detail: 'Produk dari 128 transaksi',
      icon: Icons.shopping_bag_outlined,
      color: Color(0xFF6655B8),
    ),
    DashboardSummaryMetric(
      label: 'Stok Menipis',
      value: '12',
      detail: 'Perlu diperiksa hari ini',
      icon: Icons.inventory_2_outlined,
      color: AppColors.warning,
    ),
  ];

  static const _weeklyAmounts = [
    3150000,
    3890000,
    3420000,
    4210000,
    3760000,
    5140000,
    4820000,
  ];

  static final List<DashboardSalesPoint> sales = List.unmodifiable(
    List.generate(_weeklyAmounts.length, (index) {
      final date = DateTime.now().subtract(
        Duration(days: _weeklyAmounts.length - index - 1),
      );
      return DashboardSalesPoint(
        date: DateTime(date.year, date.month, date.day),
        amount: _weeklyAmounts[index],
      );
    }),
  );

  static const recentTransactions = <DashboardTransaction>[
    DashboardTransaction(
      id: 'TRX-0082',
      time: '14:08',
      productCount: 3,
      total: 248500,
      status: DashboardTransactionStatus.completed,
    ),
    DashboardTransaction(
      id: 'TRX-0081',
      time: '14:02',
      productCount: 2,
      total: 87000,
      status: DashboardTransactionStatus.completed,
    ),
    DashboardTransaction(
      id: 'TRX-0080',
      time: '13:47',
      productCount: 5,
      total: 463500,
      status: DashboardTransactionStatus.completed,
    ),
    DashboardTransaction(
      id: 'TRX-0079',
      time: '13:20',
      productCount: 1,
      total: 21000,
      status: DashboardTransactionStatus.processing,
    ),
  ];

  static const lowStockProducts = <DashboardLowStockProduct>[
    DashboardLowStockProduct(
      name: 'Amoxicillin 500 mg',
      category: 'Antibiotik',
      availableStock: 8,
      minimumStock: 20,
      unit: 'kapsul',
    ),
    DashboardLowStockProduct(
      name: 'Metformin 500 mg',
      category: 'Antidiabetes',
      availableStock: 6,
      minimumStock: 15,
      unit: 'strip',
    ),
    DashboardLowStockProduct(
      name: 'Paracetamol 500 mg',
      category: 'Analgesik',
      availableStock: 12,
      minimumStock: 30,
      unit: 'strip',
    ),
  ];

  static final List<DashboardExpiringMedicine> expiringMedicines =
      List.unmodifiable([
    DashboardExpiringMedicine(
      name: 'Vitamin C 500 mg',
      batch: 'Batch VC-2408',
      expirationDate: DateTime.now().add(const Duration(days: 18)),
      daysRemaining: 18,
    ),
    DashboardExpiringMedicine(
      name: 'Cetirizine 10 mg',
      batch: 'Batch CT-2311',
      expirationDate: DateTime.now().add(const Duration(days: 26)),
      daysRemaining: 26,
    ),
    DashboardExpiringMedicine(
      name: 'Antasida Suspensi',
      batch: 'Batch AS-2403',
      expirationDate: DateTime.now().add(const Duration(days: 9)),
      daysRemaining: 9,
    ),
  ]);
}
