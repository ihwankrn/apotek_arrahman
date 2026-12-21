import 'package:flutter/material.dart';

import '../../auth/presentation/auth_controller.dart';
import '../data/monitoring_repository.dart';
import 'dashboard_screen.dart';
import 'monitoring_widgets.dart';
import 'reports_screen.dart';
import 'sales_history_screen.dart';
import 'stock_screen.dart';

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
    'Apotek Arrahmanfarma',
    'Monitoring Stok',
    'Riwayat Transaksi',
    'Laporan Penjualan',
  ];

  void _navigateTo(int index) {
    if (mounted) {
      setState(() => _selectedIndex = index);
    }
  }

  Widget _selectedScreen() {
    return switch (_selectedIndex) {
      0 => DashboardScreen(
          repository: widget.monitoring,
          ownerName: widget.auth.user?.fullName ?? 'Owner',
          onNavigate: _navigateTo,
        ),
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

    final isDashboard = _selectedIndex == 0;

    return Scaffold(
      backgroundColor: OwnerColors.canvas,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: OwnerColors.headerGradient,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(24),
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0x280E56C6),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  isDashboard ? 14 : 12,
                  8,
                  isDashboard ? 18 : 16,
                ),
                child: Row(
                  children: [
                    if (isDashboard) ...[
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.local_pharmacy_rounded,
                          color: OwnerColors.blue,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                    ] else ...[
                      IconButton(
                        tooltip: 'Kembali ke Dashboard',
                        onPressed: () => _navigateTo(0),
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 2),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _titles[_selectedIndex],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                          ),
                          if (isDashboard)
                            Text(
                              widget.auth.user?.fullName ?? 'Owner Dashboard',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xD9FFFFFF),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('owner-logout'),
                      tooltip: 'Keluar',
                      onPressed: _logout,
                      icon: const Icon(
                        Icons.logout_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(child: _selectedScreen()),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: OwnerColors.border)),
          boxShadow: [
            BoxShadow(
              color: Color(0x100E56C6),
              blurRadius: 12,
              offset: Offset(0, -3),
            ),
          ],
        ),
        child: NavigationBar(
          height: 68,
          backgroundColor: Colors.white,
          indicatorColor: OwnerColors.blueSoft,
          selectedIndex: _selectedIndex,
          onDestinationSelected: _navigateTo,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined, color: OwnerColors.textMuted),
              selectedIcon: Icon(Icons.home_rounded, color: OwnerColors.blue),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(
                Icons.inventory_2_outlined,
                color: OwnerColors.textMuted,
              ),
              selectedIcon:
                  Icon(Icons.inventory_2_rounded, color: OwnerColors.blue),
              label: 'Stok',
            ),
            NavigationDestination(
              icon: Icon(
                Icons.receipt_long_outlined,
                color: OwnerColors.textMuted,
              ),
              selectedIcon:
                  Icon(Icons.receipt_long_rounded, color: OwnerColors.blue),
              label: 'Transaksi',
            ),
            NavigationDestination(
              icon: Icon(
                Icons.bar_chart_outlined,
                color: OwnerColors.textMuted,
              ),
              selectedIcon:
                  Icon(Icons.bar_chart_rounded, color: OwnerColors.blue),
              label: 'Laporan',
            ),
          ],
        ),
      ),
    );
  }
}
