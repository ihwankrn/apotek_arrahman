import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../dashboard_formatters.dart';
import '../data/dashboard_mock_data.dart';
import 'dashboard_panel.dart';

class DashboardRecentTransactionsPanel extends StatelessWidget {
  const DashboardRecentTransactionsPanel({
    required this.transactions,
    super.key,
  });

  final List<DashboardTransaction> transactions;

  @override
  Widget build(BuildContext context) {
    return DashboardPanel(
      title: 'Transaksi Terbaru',
      subtitle: 'Aktivitas penjualan hari ini',
      trailing: const DashboardStatusBadge(
        label: 'HARI INI',
        color: AppColors.accent,
      ),
      child: transactions.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'Belum ada transaksi hari ini.',
                  style: TextStyle(color: AppColors.textHint, fontSize: 12),
                ),
              ),
            )
          : Column(
              children: [
                const _TransactionTableHeader(),
                const SizedBox(height: 5),
                for (var index = 0; index < transactions.length; index++) ...[
                  _TransactionRow(transaction: transactions[index]),
                  if (index != transactions.length - 1)
                    const Divider(height: 1, color: Color(0xFFEEF1F4)),
                ],
              ],
            ),
    );
  }
}

class _TransactionTableHeader extends StatelessWidget {
  const _TransactionTableHeader();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      color: AppColors.textHint,
      fontSize: 9,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.4,
    );

    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(flex: 4, child: Text('TRANSAKSI', style: style)),
          Expanded(flex: 2, child: Text('ITEM', style: style)),
          Expanded(flex: 3, child: Text('TOTAL', style: style)),
          Expanded(flex: 2, child: Text('STATUS', style: style)),
        ],
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.transaction});

  final DashboardTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final isCompleted =
        transaction.status == DashboardTransactionStatus.completed;
    final statusColor = isCompleted ? AppColors.success : AppColors.warning;

    return SizedBox(
      height: 62,
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.id,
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
                  transaction.time,
                  style: const TextStyle(
                    color: AppColors.textHint,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              '${transaction.productCount} produk',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 10,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              formatDashboardCurrency(transaction.total),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: DashboardStatusBadge(
                label: isCompleted ? 'Selesai' : 'Diproses',
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
