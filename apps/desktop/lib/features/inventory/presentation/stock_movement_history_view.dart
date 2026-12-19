import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../application/stock_movement_controller.dart';
import '../models/stock_movement.dart';
import 'stock_widgets.dart';

class StockMovementHistoryView extends StatefulWidget {
  const StockMovementHistoryView({
    required this.controller,
    required this.compact,
    super.key,
  });

  final StockMovementController controller;
  final bool compact;

  @override
  State<StockMovementHistoryView> createState() =>
      _StockMovementHistoryViewState();
}

class _StockMovementHistoryViewState extends State<StockMovementHistoryView> {
  final _searchController = TextEditingController();
  Timer? _searchTimer;

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _searchTimer?.cancel();
    _searchTimer = Timer(
      const Duration(milliseconds: 350),
      () => unawaited(widget.controller.setSearch(value)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _MovementToolbar(
            controller: widget.controller,
            searchController: _searchController,
            onSearchChanged: _onSearchChanged,
            onRefresh: () => unawaited(
              widget.controller.fetch(page: widget.controller.page),
            ),
          ),
          const SizedBox(height: 12),
          _MovementContent(
            controller: widget.controller,
            compact: widget.compact,
            onRetry: () => unawaited(widget.controller.fetch(page: 1)),
          ),
          const SizedBox(height: 14),
          _MovementPagination(controller: widget.controller),
        ],
      ),
    );
  }
}

class _MovementToolbar extends StatelessWidget {
  const _MovementToolbar({
    required this.controller,
    required this.searchController,
    required this.onSearchChanged,
    required this.onRefresh,
  });

  final StockMovementController controller;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 760;
        final search = SizedBox(
          width: wide ? 320 : double.infinity,
          child: TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            decoration: const InputDecoration(
              hintText: 'Cari produk, kode, alasan, atau referensi',
              prefixIcon: Icon(Icons.search_rounded, size: 20),
              isDense: true,
            ),
          ),
        );
        final typeFilter = SizedBox(
          width: wide ? 200 : double.infinity,
          child: DropdownButtonFormField<StockMovementType?>(
            initialValue: controller.typeFilter,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Jenis mutasi',
              isDense: true,
            ),
            items: [
              const DropdownMenuItem<StockMovementType?>(
                value: null,
                child: Text('Semua jenis'),
              ),
              ...StockMovementType.values.map(
                (type) => DropdownMenuItem<StockMovementType?>(
                  value: type,
                  child: Text(type.label),
                ),
              ),
            ],
            onChanged: (value) => unawaited(controller.setTypeFilter(value)),
          ),
        );
        final refresh = IconButton(
          tooltip: 'Segarkan riwayat',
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
            children: [search, typeFilter, refresh],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            search,
            const SizedBox(height: 8),
            typeFilter,
            const SizedBox(height: 8),
            refresh,
          ],
        );
      },
    );
  }
}

class _MovementContent extends StatelessWidget {
  const _MovementContent({
    required this.controller,
    required this.compact,
    required this.onRetry,
  });

  final StockMovementController controller;
  final bool compact;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (controller.isLoading && controller.items.isEmpty) {
      return const _SurfaceBox(
        height: 280,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (controller.errorMessage != null && controller.items.isEmpty) {
      return _SurfaceBox(
        height: 280,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded,
                  size: 34, color: AppColors.error),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Text(
                  controller.errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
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
      return const _SurfaceBox(
        height: 260,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.history_rounded, size: 40, color: AppColors.textHint),
              SizedBox(height: 10),
              Text(
                'Belum ada riwayat mutasi stok',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'Mutasi stok masuk, keluar, dan opname akan tercatat di sini.',
                style: TextStyle(color: AppColors.textHint, fontSize: 11),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (controller.errorMessage != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              controller.errorMessage!,
              style: const TextStyle(color: AppColors.error, fontSize: 11),
            ),
          ),
        _SurfaceBox(
          child: compact
              ? Column(
                  children: [
                    for (var i = 0; i < controller.items.length; i++) ...[
                      _CompactMovementRow(movement: controller.items[i]),
                      if (i != controller.items.length - 1)
                        const Divider(height: 1, color: Color(0xFFEEF1F4)),
                    ],
                  ],
                )
              : _MovementTable(items: controller.items),
        ),
      ],
    );
  }
}

class _MovementTable extends StatelessWidget {
  const _MovementTable({required this.items});

  final List<StockMovement> items;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowHeight: 48,
        columns: const [
          DataColumn(label: _Heading('WAKTU')),
          DataColumn(label: _Heading('PRODUK / KODE')),
          DataColumn(label: _Heading('JENIS')),
          DataColumn(label: _Heading('JUMLAH')),
          DataColumn(label: _Heading('STOK SEBELUM → SESUDAH')),
          DataColumn(label: _Heading('ALASAN / REFERENSI')),
          DataColumn(label: _Heading('PENGGUNA')),
        ],
        rows: items
            .map(
              (movement) => DataRow(
                cells: [
                  DataCell(
                    Text(
                      formatMovementDateTime(movement.createdAt),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  DataCell(
                    SizedBox(
                      width: 190,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            movement.product.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            movement.product.productCode,
                            style: const TextStyle(
                              color: AppColors.textHint,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  DataCell(MovementTypeBadge(type: movement.type)),
                  DataCell(
                    Text(
                      '${movement.quantity} ${movement.product.baseUnitSymbol}',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  DataCell(
                    Text(
                      '${movement.stockBefore} → ${movement.stockAfter} ${movement.product.baseUnitSymbol}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  DataCell(
                    SizedBox(
                      width: 200,
                      child: Text(
                        _formatReasonAndReference(movement),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                  DataCell(
                    Text(
                      movement.user?.fullName ?? '-',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            )
            .toList(growable: false),
      ),
    );
  }
}

class _CompactMovementRow extends StatelessWidget {
  const _CompactMovementRow({required this.movement});

  final StockMovement movement;

  @override
  Widget build(BuildContext context) {
    final unit = movement.product.baseUnitSymbol;
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  movement.product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              MovementTypeBadge(type: movement.type),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${movement.product.productCode} · ${formatMovementDateTime(movement.createdAt)}',
            style: const TextStyle(color: AppColors.textHint, fontSize: 10),
          ),
          const SizedBox(height: 6),
          Text(
            'Jumlah: ${movement.quantity} $unit · Stok: ${movement.stockBefore} → ${movement.stockAfter} $unit',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (movement.reason != null ||
              movement.reference != null ||
              movement.user != null) ...[
            const SizedBox(height: 4),
            Text(
              [
                if (movement.reason != null) movement.reason!,
                if (movement.reference != null) 'Ref: ${movement.reference!}',
                if (movement.user != null) movement.user!.fullName,
              ].join(' · '),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 10,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _formatReasonAndReference(StockMovement movement) {
  final parts = <String>[
    if (movement.reason != null) movement.reason!,
    if (movement.reference != null) 'Ref: ${movement.reference!}',
  ];
  return parts.isEmpty ? '-' : parts.join(' · ');
}

class _SurfaceBox extends StatelessWidget {
  const _SurfaceBox({this.height, required this.child});

  final double? height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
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
}

class _Heading extends StatelessWidget {
  const _Heading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        color: AppColors.textHint,
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
      ),
    );
  }
}

class _MovementPagination extends StatelessWidget {
  const _MovementPagination({required this.controller});

  final StockMovementController controller;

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
          onPressed: controller.page < controller.totalPages &&
                  !controller.isLoading
              ? () => unawaited(controller.changePage(controller.page + 1))
              : null,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}
