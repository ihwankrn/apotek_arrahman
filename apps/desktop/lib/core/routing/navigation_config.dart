import 'package:flutter/material.dart';

class AppNavigationEntry {
  const AppNavigationEntry({
    required this.label,
    required this.icon,
    this.path,
    this.description,
    this.children = const [],
  });

  final String label;
  final IconData icon;
  final String? path;
  final String? description;
  final List<AppNavigationEntry> children;

  bool get isGroup => children.isNotEmpty;
}

const dashboardNavigation = AppNavigationEntry(
  label: 'Dashboard',
  path: '/dashboard',
  icon: Icons.dashboard_rounded,
  description: 'Ringkasan aktivitas operasional apotek.',
);

const appNavigationTree = <AppNavigationEntry>[
  dashboardNavigation,
  AppNavigationEntry(
    label: 'Master Data',
    icon: Icons.folder_open_rounded,
    children: [
      AppNavigationEntry(
        label: 'Kategori',
        path: '/master-data/categories',
        icon: Icons.category_rounded,
        description: 'Kelola kategori dan klasifikasi produk apotek.',
      ),
      AppNavigationEntry(
        label: 'Satuan',
        path: '/master-data/units',
        icon: Icons.straighten_rounded,
        description: 'Kelola satuan dasar dan satuan penjualan produk.',
      ),
      AppNavigationEntry(
        label: 'Supplier',
        path: '/master-data/suppliers',
        icon: Icons.local_shipping_rounded,
        description: 'Kelola data pemasok dan kontak usaha.',
      ),
      AppNavigationEntry(
        label: 'Produk',
        path: '/master-data/products',
        icon: Icons.medication_rounded,
        description: 'Kelola katalog obat dan produk apotek.',
      ),
    ],
  ),
  AppNavigationEntry(
    label: 'Inventaris',
    icon: Icons.inventory_2_rounded,
    children: [
      AppNavigationEntry(
        label: 'Stok Barang',
        path: '/inventory/stock',
        icon: Icons.warehouse_rounded,
        description: 'Pantau ketersediaan stok barang.',
      ),
      AppNavigationEntry(
        label: 'Stok Opname',
        path: '/inventory/stock-opname',
        icon: Icons.fact_check_rounded,
        description: 'Siapkan pencatatan dan pemeriksaan stok fisik.',
      ),
      AppNavigationEntry(
        label: 'Batch & Kedaluwarsa',
        path: '/inventory/batches',
        icon: Icons.event_note_rounded,
        description: 'Pantau nomor batch dan peringatan tanggal kedaluwarsa.',
      ),
    ],
  ),
  AppNavigationEntry(
    label: 'Penjualan',
    icon: Icons.point_of_sale_rounded,
    children: [
      AppNavigationEntry(
        label: 'Kasir / POS',
        path: '/sales/pos',
        icon: Icons.point_of_sale_rounded,
        description: 'Ruang kerja kasir untuk transaksi penjualan.',
      ),
      AppNavigationEntry(
        label: 'Riwayat Transaksi',
        path: '/sales/transactions',
        icon: Icons.receipt_long_rounded,
        description: 'Tinjau riwayat transaksi penjualan.',
      ),
    ],
  ),
  AppNavigationEntry(
    label: 'Pembelian',
    icon: Icons.shopping_cart_rounded,
    children: [
      AppNavigationEntry(
        label: 'Pembelian Barang',
        path: '/purchases/new',
        icon: Icons.add_shopping_cart_rounded,
        description: 'Siapkan pencatatan pembelian barang dari supplier.',
      ),
      AppNavigationEntry(
        label: 'Riwayat Pembelian',
        path: '/purchases/history',
        icon: Icons.history_rounded,
        description: 'Tinjau riwayat pembelian barang.',
      ),
    ],
  ),
  AppNavigationEntry(
    label: 'Laporan',
    path: '/reports',
    icon: Icons.bar_chart_rounded,
    description: 'Ringkasan laporan operasional apotek.',
  ),
  AppNavigationEntry(
    label: 'Pengguna',
    path: '/users',
    icon: Icons.manage_accounts_rounded,
    description: 'Kelola akun pengguna, role, dan status akses.',
  ),
  AppNavigationEntry(
    label: 'Audit Log',
    path: '/audit-logs',
    icon: Icons.fact_check_outlined,
    description: 'Tinjau riwayat aktivitas penting sistem.',
  ),
  AppNavigationEntry(
    label: 'Pengaturan',
    path: '/settings',
    icon: Icons.settings_rounded,
    description: 'Pengaturan aplikasi dan preferensi pengguna.',
  ),
];

Iterable<AppNavigationEntry> flattenAppNavigation() sync* {
  for (final entry in appNavigationTree) {
    if (entry.isGroup) {
      yield* entry.children;
    } else {
      yield entry;
    }
  }
}
