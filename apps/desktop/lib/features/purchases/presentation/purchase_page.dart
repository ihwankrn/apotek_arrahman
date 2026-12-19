import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/networking/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../application/purchase_controller.dart';
import '../data/purchase_repository.dart';
import '../models/purchase.dart';
import 'create_purchase_dialog.dart';
import 'purchase_detail_dialog.dart';
import 'purchase_widgets.dart';

class PurchasePage extends StatefulWidget {
  const PurchasePage({
    required this.apiClient,
    required this.canManage,
    this.initialCreate = false,
    super.key,
  });

  final ApiClient apiClient;
  final bool canManage;
  final bool initialCreate;

  @override
  State<PurchasePage> createState() => _PurchasePageState();
}

class _PurchasePageState extends State<PurchasePage> {
  late final PurchaseController _controller;
  final _searchController = TextEditingController();
  Timer? _searchTimer;

  @override
  void initState() {
    super.initState();
    _controller = PurchaseController(
      repository: PurchaseRepository(widget.apiClient),
    );
    unawaited(_controller.fetch());
    unawaited(_controller.loadSuppliers());

    if (widget.initialCreate && widget.canManage) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_openCreateDialog());
      });
    }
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

  Future<void> _openCreateDialog() async {
    final created = await showCreatePurchaseDialog(
      context: context,
      controller: _controller,
    );
    if (!mounted || created == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Pesanan ${created.purchaseNumber} berhasil dibuat dengan status Draft.',
          ),
        ),
      );
  }

  void _openDetail(Purchase purchase) {
    showPurchaseDetailDialog(
      context: context,
      purchaseId: purchase.id,
      controller: _controller,
      canManage: widget.canManage,
      onActionSuccess: () => unawaited(_controller.fetch(page: _controller.page)),
    );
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
                padding: EdgeInsets.fromLTRB(horizontalPadding, 24, horizontalPadding, 0),
                child: _PurchaseHeader(
                  compact: compact,
                  canManage: widget.canManage,
                  onCreate: _openCreateDialog,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(horizontalPadding, 0, horizontalPadding, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _PurchaseToolbar(
                        controller: _controller,
                        searchController: _searchController,
                        onSearchChanged: _onSearchChanged,
                        onRefresh: () => unawaited(_controller.fetch(page: _controller.page)),
                      ),
                      const SizedBox(height: 14),
                      _PurchaseContent(
                        controller: _controller,
                        compact: compact,
                        onRetry: () => unawaited(_controller.fetch(page: 1)),
                        onSelect: _openDetail,
                      ),
                      const SizedBox(height: 14),
                      _PurchasePagination(controller: _controller),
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
}

class _PurchaseHeader extends StatelessWidget {
  const _PurchaseHeader({
    required this.compact,
    required this.canManage,
    required this.onCreate,
  });

  final bool compact;
  final bool canManage;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    const title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Manajemen Pembelian',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 5),
        Text(
          'Kelola pengadaan barang apotek dari pemasok dan konfirmasi penerimaan stok.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ],
    );

    final action = !canManage
        ? const SizedBox.shrink()
        : ElevatedButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add_shopping_cart_rounded, size: 17),
            label: const Text('Buat Pembelian Baru', style: TextStyle(fontSize: 12)),
          );

    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          title,
          if (canManage) ...[
            const SizedBox(height: 12),
            action,
          ],
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Expanded(child: title),
        if (canManage) action,
      ],
    );
  }
}

class _PurchaseToolbar extends StatelessWidget {
  const _PurchaseToolbar({
    required this.controller,
    required this.searchController,
    required this.onSearchChanged,
    required this.onRefresh,
  });

  final PurchaseController controller;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 820;

        final search = SizedBox(
          width: wide ? 300 : double.infinity,
          child: TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            decoration: const InputDecoration(
              hintText: 'Cari nomor PO atau supplier',
              prefixIcon: Icon(Icons.search_rounded, size: 20),
              isDense: true,
            ),
          ),
        );

        final statusFilter = SizedBox(
          width: wide ? 170 : double.infinity,
          child: DropdownButtonFormField<PurchaseStatus?>(
            initialValue: controller.statusFilter,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Status',
              isDense: true,
            ),
            items: [
              const DropdownMenuItem(
                value: null,
                child: Text('Semua status'),
              ),
              ...PurchaseStatus.values.map(
                (s) => DropdownMenuItem(
                  value: s,
                  child: Text(s.label),
                ),
              ),
            ],
            onChanged: (val) => unawaited(controller.setStatusFilter(val)),
          ),
        );

        final supplierFilter = SizedBox(
          width: wide ? 200 : double.infinity,
          child: DropdownButtonFormField<int?>(
            initialValue: controller.supplierIdFilter,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Supplier',
              isDense: true,
            ),
            items: [
              const DropdownMenuItem(
                value: null,
                child: Text('Semua supplier'),
              ),
              ...controller.suppliers.map(
                (s) => DropdownMenuItem(
                  value: s.id,
                  child: Text(s.name, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
            onChanged: (val) => unawaited(controller.setSupplierIdFilter(val)),
          ),
        );

        final refresh = IconButton(
          tooltip: 'Segarkan data',
          onPressed: controller.isLoading ? null : onRefresh,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.white,
            side: const BorderSide(color: Color(0xFFE1E7ED)),
          ),
          icon: controller.isLoading
              ? const SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded, size: 19),
        );

        if (wide) {
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [search, statusFilter, supplierFilter, refresh],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            search,
            const SizedBox(height: 8),
            statusFilter,
            const SizedBox(height: 8),
            supplierFilter,
            const SizedBox(height: 8),
            refresh,
          ],
        );
      },
    );
  }
}

class _PurchaseContent extends StatelessWidget {
  const _PurchaseContent({
    required this.controller,
    required this.compact,
    required this.onRetry,
    required this.onSelect,
  });

  final PurchaseController controller;
  final bool compact;
  final VoidCallback onRetry;
  final ValueChanged<Purchase> onSelect;

  @override
  Widget build(BuildContext context) {
    if (controller.isLoading && controller.items.isEmpty) {
      return Container(
        height: 280,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE4EAF0)),
        ),
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    if (controller.errorMessage != null && controller.items.isEmpty) {
      return Container(
        height: 280,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE4EAF0)),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 34, color: AppColors.error),
              const SizedBox(height: 10),
              Text(
                controller.errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (controller.items.isEmpty) {
      return Container(
        height: 260,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE4EAF0)),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.shopping_bag_outlined, size: 40, color: AppColors.textHint),
              SizedBox(height: 10),
              Text(
                'Belum ada data pembelian',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Buat pesanan pembelian baru untuk mencatat pengadaan dari supplier.',
                style: TextStyle(color: AppColors.textHint, fontSize: 11),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE4EAF0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: compact
          ? Column(
              children: [
                for (var i = 0; i < controller.items.length; i++) ...[
                  _CompactPurchaseRow(
                    purchase: controller.items[i],
                    onTap: () => onSelect(controller.items[i]),
                  ),
                  if (i != controller.items.length - 1)
                    const Divider(height: 1, color: Color(0xFFEEF1F4)),
                ],
              ],
            )
          : _PurchaseTable(items: controller.items, onSelect: onSelect),
    );
  }
}

class _PurchaseTable extends StatelessWidget {
  const _PurchaseTable({required this.items, required this.onSelect});

  final List<Purchase> items;
  final ValueChanged<Purchase> onSelect;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowHeight: 48,
        columns: const [
          DataColumn(label: Text('NO. PEMBELIAN', style: _headingStyle)),
          DataColumn(label: Text('SUPPLIER', style: _headingStyle)),
          DataColumn(label: Text('TANGGAL', style: _headingStyle)),
          DataColumn(label: Text('TOTAL BIAYA', style: _headingStyle)),
          DataColumn(label: Text('STATUS', style: _headingStyle)),
          DataColumn(label: Text('DIBUAT OLEH', style: _headingStyle)),
          DataColumn(label: Text('DETAIL', style: _headingStyle)),
        ],
        rows: items
            .map(
              (p) => DataRow(
                cells: [
                  DataCell(
                    Text(
                      p.purchaseNumber,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
                    ),
                  ),
                  DataCell(
                    SizedBox(
                      width: 170,
                      child: Text(
                        p.supplier?.name ?? '-',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                  DataCell(
                    Text(
                      formatPurchaseDateTime(p.createdAt),
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                    ),
                  ),
                  DataCell(
                    Text(
                      currencyFormat.format(p.totalAmount),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppColors.primary),
                    ),
                  ),
                  DataCell(PurchaseStatusBadge(status: p.status)),
                  DataCell(
                    Text(
                      p.createdBy?.fullName ?? p.createdById,
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                  ),
                  DataCell(
                    IconButton(
                      tooltip: 'Lihat detail ${p.purchaseNumber}',
                      icon: const Icon(Icons.visibility_outlined, size: 18, color: AppColors.primary),
                      onPressed: () => onSelect(p),
                    ),
                  ),
                ],
              ),
            )
            .toList(),
      ),
    );
  }

  static const _headingStyle = TextStyle(
    color: AppColors.textHint,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.3,
  );
}

class _CompactPurchaseRow extends StatelessWidget {
  const _CompactPurchaseRow({required this.purchase, required this.onTap});

  final Purchase purchase;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    purchase.purchaseNumber,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
                PurchaseStatusBadge(status: purchase.status),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${purchase.supplier?.name ?? '-'} · ${formatPurchaseDateTime(purchase.createdAt)}',
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  currencyFormat.format(purchase.totalAmount),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                    fontSize: 12,
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textHint),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PurchasePagination extends StatelessWidget {
  const _PurchasePagination({required this.controller});

  final PurchaseController controller;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          '${controller.page} / ${controller.totalPages}',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: 'Halaman sebelumnya',
          onPressed: controller.page > 1 && !controller.isLoading
              ? () => unawaited(controller.changePage(controller.page - 1))
              : null,
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        IconButton(
          tooltip: 'Halaman berikutnya',
          onPressed: controller.page < controller.totalPages && !controller.isLoading
              ? () => unawaited(controller.changePage(controller.page + 1))
              : null,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}
