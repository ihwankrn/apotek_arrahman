import 'package:flutter/material.dart';

import '../../auth/presentation/auth_controller.dart';
import 'dashboard_screen.dart';
import 'reports_screen.dart';
import 'sales_history_screen.dart';
import 'stock_screen.dart';
import '../data/monitoring_repository.dart';

class OwnerShell extends StatefulWidget {
  const OwnerShell({
    required this.auth,
    required this.monitoring,
    super.key,
  });

  final OwnerAuthController auth;
  final OwnerMonitoringGateway monitoring;

  @override
  State<OwnerShell> createState() => _OwnerShellState();
}

class _OwnerShellState extends State<OwnerShell> {
  int _selectedIndex = 0;

  static const _titles = [
    'Dashboard',
    'Monitoring Stok',
    'Riwayat Transaksi',
    'Laporan Penjualan',
  ];

  Widget _selectedScreen() {
    return switch (_selectedIndex) {
      0 => DashboardScreen(repository: widget.monitoring),
      1 => StockScreen(repository: widget.monitoring),
      2 => SalesHistoryScreen(repository: widget.monitoring),
      _ => ReportsScreen(repository: widget.monitoring),
    };
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari Owner Mobile?'),
        content: const Text('Sesi pada perangkat ini akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed == true) await widget.auth.logout();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.auth.user?.isOwner != true) {
      return Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: widget.auth.logout,
            child: const Text('Akses tidak diizinkan — kembali ke login'),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Center(
              child: Text(
                widget.auth.user?.fullName ?? 'OWNER',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('owner-logout'),
            tooltip: 'Keluar',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(child: _selectedScreen()),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Ringkasan',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Stok',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Transaksi',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Laporan',
          ),
        ],
      ),
    );
  }
}
