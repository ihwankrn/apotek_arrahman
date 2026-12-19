import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/networking/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../application/sales_history_controller.dart';
import '../data/receipt_pdf_service.dart';
import '../data/sale_repository.dart';
import '../models/sale.dart';
import 'sale_detail_dialog.dart';

class SalesHistoryPage extends StatefulWidget {
  const SalesHistoryPage({
    required this.apiClient,
    this.canVoid = false,
    super.key,
  });

  final ApiClient apiClient;
  final bool canVoid;

  @override
  State<SalesHistoryPage> createState() => _SalesHistoryPageState();
}

class _SalesHistoryPageState extends State<SalesHistoryPage> {
  late final SalesHistoryController _controller;
  final _searchController = TextEditingController();
  Timer? _searchTimer;

  @override
  void initState() {
    super.initState();
    _controller = SalesHistoryController(
      repository: SaleRepository(widget.apiClient),
    );
    unawaited(_controller.fetch());
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _searchTimer?.cancel();
    _searchTimer = Timer(
      const Duration(milliseconds: 350),
      () => unawaited(_controller.setSearch(value)),
    );
  }

  Future<void> _pickDateRange() async {
    final initialRange = (_controller.startDate != null &&
            _controller.endDate != null)
        ? DateTimeRange(start: _controller.startDate!, end: _controller.endDate!)
        : null;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDateRange: initialRange,
    );
    if (picked == null) return;
    final start = DateTime(
      picked.start.year,
      picked.start.month,
      picked.start.day,
      0,
      0,
      0,
    );
    final end = DateTime(
      picked.end.year,
      picked.end.month,
      picked.end.day,
      23,
      59,
      59,
    );
    await _controller.setDateRange(start, end);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 760;
          final horizontalPadding = compact ? 18.0 : 28.0;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  24,
                  horizontalPadding,
                  16,
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Riwayat Transaksi Penjualan',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Tinjau riwayat transaksi kasir, detail item, dan cetak ulang struk.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    0,
                    horizontalPadding,
                    28,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildToolbar(),
                      const SizedBox(height: 14),
                      _buildContent(compact),
                      const SizedBox(height: 14),
                      _buildPagination(),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildToolbar() {
    final hasDateFilter =
        _controller.startDate != null && _controller.endDate != null;
    final dateLabel = hasDateFilter
        ? '${DateFormat('dd/MM/yy').format(_controller.startDate!)} - ${DateFormat('dd/MM/yy').format(_controller.endDate!)}'
        : 'Filter Tanggal';

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 280,
          child: TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            decoration: const InputDecoration(
              hintText: 'Cari nomor invoice atau pelanggan',
              prefixIcon: Icon(Icons.search_rounded, size: 20),
              isDense: true,
            ),
          ),
        ),
        SizedBox(
          width: 180,
          child: DropdownButtonFormField<PaymentMethod?>(
            initialValue: _controller.paymentMethod,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Metode Bayar',
              isDense: true,
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('Semua metode')),
              ...PaymentMethod.values.map(
                (m) => DropdownMenuItem(value: m, child: Text(m.label)),
              ),
            ],
            onChanged: (val) => unawaited(_controller.setPaymentMethod(val)),
          ),
        ),
        OutlinedButton.icon(
          onPressed: _pickDateRange,
          icon: const Icon(Icons.date_range_rounded, size: 17),
          label: Text(dateLabel, style: const TextStyle(fontSize: 12)),
        ),
        if (hasDateFilter)
          TextButton(
            onPressed: () => unawaited(_controller.setDateRange(null, null)),
            child: const Text('Reset Tanggal', style: TextStyle(fontSize: 11)),
          ),
        IconButton(
          tooltip: 'Segarkan',
          onPressed: _controller.isLoading
              ? null
              : () => unawaited(_controller.fetch(page: _controller.page)),
          icon: _controller.isLoading
              ? const SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded),
        ),
      ],
    );
  }

  Widget _buildContent(bool compact) {
    if (_controller.isLoading && _controller.items.isEmpty) {
      return _surface(
        height: 280,
        child: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_controller.errorMessage != null && _controller.items.isEmpty) {
      return _surface(
        height: 280,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded,
                  size: 34, color: AppColors.error),
              const SizedBox(height: 10),
              Text(
                _controller.errorMessage!,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => unawaited(_controller.fetch(page: 1)),
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }
    if (_controller.items.isEmpty) {
      return _surface(
        height: 240,
        child: const Center(
          child: Text(
            'Belum ada transaksi penjualan.',
            style: TextStyle(color: AppColors.textHint, fontSize: 13),
          ),
        ),
      );
    }

    return _surface(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowHeight: 48,
          columns: const [
            DataColumn(label: Text('NO. INVOICE', style: _headingStyle)),
            DataColumn(label: Text('WAKTU', style: _headingStyle)),
            DataColumn(label: Text('KASIR', style: _headingStyle)),
            DataColumn(label: Text('ITEM', style: _headingStyle)),
            DataColumn(label: Text('TOTAL', style: _headingStyle)),
            DataColumn(label: Text('METODE', style: _headingStyle)),
            DataColumn(label: Text('STATUS', style: _headingStyle)),
            DataColumn(label: Text('DETAIL', style: _headingStyle)),
          ],
          rows: _controller.items
              .map(
                (sale) => DataRow(
                  cells: [
                    DataCell(
                      Text(
                        sale.invoiceNumber,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    DataCell(
                      Text(
                        formatReceiptDateTime(sale.createdAt),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    DataCell(
                      Text(
                        sale.user?.fullName ?? '-',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                    DataCell(
                      Text(
                        '${sale.items.length} item',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                    DataCell(
                      Text(
                        formatReceiptCurrency(sale.totalAmount),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    DataCell(
                      Text(
                        sale.paymentMethod.label,
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                    DataCell(
                      Text(
                        sale.status == SaleStatus.completed
                            ? 'Selesai'
                            : 'Dibatalkan',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: sale.status == SaleStatus.completed
                              ? AppColors.success
                              : AppColors.error,
                        ),
                      ),
                    ),
                    DataCell(
                      IconButton(
                        tooltip: 'Detail ${sale.invoiceNumber}',
                        icon: const Icon(
                          Icons.visibility_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        onPressed: () => showSaleDetailDialog(
                          context: context,
                          saleId: sale.id,
                          controller: _controller,
                          apiClient: widget.apiClient,
                          canVoid: widget.canVoid,
                        ),
                      ),
                    ),
                  ],
                ),
              )
              .toList(growable: false),
        ),
      ),
    );
  }

  Widget _surface({double? height, required Widget child}) {
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE4EAF0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }

  Widget _buildPagination() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          '${_controller.page} / ${_controller.totalPages}',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: 'Halaman sebelumnya',
          onPressed: _controller.page > 1 && !_controller.isLoading
              ? () => unawaited(_controller.changePage(_controller.page - 1))
              : null,
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        IconButton(
          tooltip: 'Halaman berikutnya',
          onPressed: _controller.page < _controller.totalPages &&
                  !_controller.isLoading
              ? () => unawaited(_controller.changePage(_controller.page + 1))
              : null,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }

  static const _headingStyle = TextStyle(
    color: AppColors.textHint,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.3,
  );
}
