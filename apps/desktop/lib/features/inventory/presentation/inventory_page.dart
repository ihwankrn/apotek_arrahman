import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/networking/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../categories/data/category_repository.dart';
import '../../products/data/product_repository.dart';
import '../../products/models/product.dart';
import '../../products/presentation/product_detail_dialog.dart';
import '../application/inventory_controller.dart';
import '../application/stock_movement_controller.dart';
import '../data/inventory_repository.dart';
import '../data/stock_repository.dart';
import '../models/inventory_item.dart';
import 'product_movement_dialog.dart';
import 'stock_movement_history_view.dart';
import 'stock_operation_dialog.dart';
import 'stock_widgets.dart';

class InventoryPage extends StatefulWidget {
  const InventoryPage({
    required this.apiClient,
    this.canMutateStock = true,
    this.initialTabIndex = 0,
    super.key,
  });

  final ApiClient apiClient;
  final bool canMutateStock;
  final int initialTabIndex;

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  late final StockRepository _stockRepository;
  late final InventoryController _controller;
  late final StockMovementController _movementController;
  final _searchController = TextEditingController();
  Timer? _searchTimer;
  late int _tabIndex;
  bool _hasLoadedMovements = false;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTabIndex.clamp(0, 1);
    _stockRepository = StockRepository(widget.apiClient);
    _controller = InventoryController(
      repository: InventoryRepository(
        productRepository: ProductRepository(widget.apiClient),
        categoryRepository: CategoryRepository(widget.apiClient),
      ),
      stockRepository: _stockRepository,
    );
    _movementController = StockMovementController(
      repository: _stockRepository,
    );
    unawaited(_controller.fetch());
    unawaited(_controller.loadCategories());
    if (_tabIndex == 1) {
      _hasLoadedMovements = true;
      unawaited(_movementController.fetch());
    }
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    _controller.dispose();
    _movementController.dispose();
    super.dispose();
  }

  void _search(String value) {
    _searchTimer?.cancel();
    _searchTimer = Timer(
      const Duration(milliseconds: 350),
      () => unawaited(_controller.setSearch(value)),
    );
  }

  void _selectTab(int index) {
    if (_tabIndex == index) return;
    setState(() => _tabIndex = index);
    if (index == 1 && !_hasLoadedMovements) {
      _hasLoadedMovements = true;
      unawaited(_movementController.fetch());
    }
  }

  Future<void> _openStockOperation(
    StockOperationMode mode, {
    Product? product,
  }) async {
    final message = await showStockOperationDialog(
      context: context,
      controller: _controller,
      mode: mode,
      initialProduct: product,
    );
    if (!mounted || message == null) return;
    if (_hasLoadedMovements) {
      unawaited(_movementController.fetch(page: 1));
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openProductMovements(Product product) {
    return showProductMovementDialog(
      context: context,
      product: product,
      stockRepository: _stockRepository,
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
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  24,
                  horizontalPadding,
                  0,
                ),
                child: _InventoryHeader(
                  compact: compact,
                  canMutateStock: widget.canMutateStock,
                  onStockIn: () =>
                      unawaited(_openStockOperation(StockOperationMode.stockIn)),
                  onStockOut: () =>
                      unawaited(_openStockOperation(StockOperationMode.stockOut)),
                  onAdjustment: () => unawaited(
                    _openStockOperation(StockOperationMode.adjustment),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: _InventoryTabBar(
                  selectedIndex: _tabIndex,
                  onChanged: _selectTab,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    0,
                    horizontalPadding,
                    28,
                  ),
                  child: _tabIndex == 0
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _InventorySummary(
                              totalProducts: _controller.total,
                              lowStock: _controller.lowStockCount,
                              outOfStock: _controller.outOfStockCount,
                            ),
                            const SizedBox(height: 16),
                            _InventoryToolbar(
                              controller: _controller,
                              searchController: _searchController,
                              onSearchChanged: _search,
                              onRefresh: () => unawaited(
                                _controller.fetch(page: _controller.page),
                              ),
                              onRetryCategories: () => unawaited(
                                _controller.loadCategories(retry: true),
                              ),
                            ),
                            const SizedBox(height: 12),
                            _InventoryContent(
                              controller: _controller,
                              compact: compact,
                              canMutateStock: widget.canMutateStock,
                              onRetry: () =>
                                  unawaited(_controller.fetch(page: 1)),
                              onShowMovements: _openProductMovements,
                              onStockAction: (mode, product) => unawaited(
                                _openStockOperation(mode, product: product),
                              ),
                            ),
                            const SizedBox(height: 14),
                            _InventoryPagination(controller: _controller),
                          ],
                        )
                      : StockMovementHistoryView(
                          controller: _movementController,
                          compact: compact,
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

class _InventoryHeader extends StatelessWidget {
  const _InventoryHeader({
    required this.compact,
    required this.canMutateStock,
    required this.onStockIn,
    required this.onStockOut,
    required this.onAdjustment,
  });

  final bool compact;
  final bool canMutateStock;
  final VoidCallback onStockIn;
  final VoidCallback onStockOut;
  final VoidCallback onAdjustment;

  @override
  Widget build(BuildContext context) {
    const title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Inventory & Stok Barang',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 5),
        Text(
          'Kelola stok masuk, stok keluar, opname, dan pantau riwayat mutasi barang.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ],
    );

    final actions = !canMutateStock
        ? const SizedBox.shrink()
        : Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton.icon(
                onPressed: onStockIn,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                ),
                icon: const Icon(Icons.add_box_outlined, size: 17),
                label: const Text('Stok Masuk', style: TextStyle(fontSize: 12)),
              ),
              OutlinedButton.icon(
                onPressed: onStockOut,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.warning,
                  side: const BorderSide(color: AppColors.warning),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                ),
                icon:
                    const Icon(Icons.indeterminate_check_box_outlined, size: 17),
                label:
                    const Text('Stok Keluar', style: TextStyle(fontSize: 12)),
              ),
              OutlinedButton.icon(
                onPressed: onAdjustment,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                ),
                icon: const Icon(Icons.fact_check_outlined, size: 17),
                label:
                    const Text('Stok Opname', style: TextStyle(fontSize: 12)),
              ),
            ],
          );

    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          title,
          if (canMutateStock) ...[
            const SizedBox(height: 12),
            actions,
          ],
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Expanded(child: title),
        if (canMutateStock) ...[
          const SizedBox(width: 16),
          actions,
        ],
      ],
    );
  }
}

class _InventoryTabBar extends StatelessWidget {
  const _InventoryTabBar({
    required this.selectedIndex,
    required this.onChanged,
  });

  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _TabPill(
            label: 'Daftar Stok',
            icon: Icons.warehouse_rounded,
            selected: selectedIndex == 0,
            onTap: () => onChanged(0),
          ),
          const SizedBox(width: 4),
          _TabPill(
            label: 'Riwayat Mutasi',
            icon: Icons.history_rounded,
            selected: selectedIndex == 1,
            onTap: () => onChanged(1),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x141A2B4A),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.primary : AppColors.textSecondary,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InventorySummary extends StatelessWidget {
  const _InventorySummary({
    required this.totalProducts,
    required this.lowStock,
    required this.outOfStock,
  });

  final int totalProducts;
  final int lowStock;
  final int outOfStock;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 660;
        final width = compact
            ? (constraints.maxWidth - 10) / 2
            : (constraints.maxWidth - 20) / 3;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _SummaryCard(
              width: width,
              label: 'Produk pada hasil',
              value: totalProducts,
              icon: Icons.inventory_2_outlined,
              color: AppColors.primary,
            ),
            _SummaryCard(
              width: width,
              label: 'Menipis di halaman',
              value: lowStock,
              icon: Icons.warning_amber_rounded,
              color: AppColors.warning,
            ),
            _SummaryCard(
              width: width,
              label: 'Habis di halaman',
              value: outOfStock,
              icon: Icons.remove_shopping_cart_outlined,
              color: AppColors.error,
            ),
          ],
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final double width;
  final String label;
  final int value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFE4EAF0)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$value',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InventoryToolbar extends StatelessWidget {
  const _InventoryToolbar({
    required this.controller,
    required this.searchController,
    required this.onSearchChanged,
    required this.onRefresh,
    required this.onRetryCategories,
  });

  final InventoryController controller;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onRefresh;
  final VoidCallback onRetryCategories;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 860;
        final search = SizedBox(
          width: wide ? 300 : double.infinity,
          child: TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            decoration: const InputDecoration(
              hintText: 'Cari nama, kode, atau barcode',
              prefixIcon: Icon(Icons.search_rounded, size: 20),
              isDense: true,
            ),
          ),
        );
        final category = SizedBox(
          width: wide ? 190 : double.infinity,
          child: DropdownButtonFormField<int?>(
            initialValue: controller.categoryId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Kategori',
              isDense: true,
            ),
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('Semua kategori'),
              ),
              ...controller.categories.map(
                (item) => DropdownMenuItem<int?>(
                  value: item.id,
                  child: Text(item.name, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
            onChanged: controller.isLoadingCategories ||
                    controller.categoriesError != null
                ? null
                : (value) => unawaited(controller.setCategory(value)),
          ),
        );
        final stock = SizedBox(
          width: wide ? 160 : double.infinity,
          child: DropdownButtonFormField<StockFilter>(
            initialValue: controller.stockFilter,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Status stok',
              isDense: true,
            ),
            items: const [
              DropdownMenuItem(
                value: StockFilter.all,
                child: Text('Semua stok'),
              ),
              DropdownMenuItem(
                value: StockFilter.safe,
                child: Text('Stok aman'),
              ),
              DropdownMenuItem(
                value: StockFilter.low,
                child: Text('Stok menipis'),
              ),
              DropdownMenuItem(
                value: StockFilter.out,
                child: Text('Stok habis'),
              ),
            ],
            onChanged: (value) {
              if (value != null) controller.setStockFilter(value);
            },
          ),
        );
        final refresh = IconButton(
          tooltip: 'Segarkan',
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
        final retry = controller.categoriesError == null
            ? const SizedBox.shrink()
            : IconButton(
                tooltip: 'Muat ulang kategori',
                onPressed:
                    controller.isLoadingCategories ? null : onRetryCategories,
                icon: const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.warning,
                ),
              );
        if (wide) {
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [search, category, stock, refresh, retry],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            search,
            const SizedBox(height: 9),
            category,
            const SizedBox(height: 8),
            stock,
            const SizedBox(height: 8),
            Row(children: [refresh, retry]),
          ],
        );
      },
    );
  }
}

class _InventoryContent extends StatelessWidget {
  const _InventoryContent({
    required this.controller,
    required this.compact,
    required this.canMutateStock,
    required this.onRetry,
    required this.onShowMovements,
    required this.onStockAction,
  });

  final InventoryController controller;
  final bool compact;
  final bool canMutateStock;
  final VoidCallback onRetry;
  final ValueChanged<Product> onShowMovements;
  final void Function(StockOperationMode mode, Product product) onStockAction;

  @override
  Widget build(BuildContext context) {
    if (controller.isLoading && controller.items.isEmpty) {
      return const _InventorySurface(
        height: 280,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (controller.errorMessage != null && controller.items.isEmpty) {
      return _InventorySurface(
        height: 280,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 34,
                color: AppColors.error,
              ),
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

    final items = controller.filteredItems;
    if (items.isEmpty) {
      final stockOnly = controller.items.isNotEmpty;
      final hasSearch = controller.search.trim().isNotEmpty;
      final hasCategory = controller.categoryId != null;
      return _InventorySurface(
        height: 260,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.inventory_2_outlined,
                size: 40,
                color: AppColors.textHint,
              ),
              const SizedBox(height: 10),
              Text(
                stockOnly
                    ? 'Tidak ada produk dengan status stok ini'
                    : (hasSearch || hasCategory
                        ? 'Produk tidak ditemukan'
                        : 'Belum ada data stok'),
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                stockOnly
                    ? 'Pilih filter stok lain untuk melihat data.'
                    : 'Data stok akan muncul dari daftar produk backend.',
                style: const TextStyle(color: AppColors.textHint, fontSize: 11),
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
        _InventorySurface(
          child: compact
              ? Column(
                  children: [
                    for (var index = 0; index < items.length; index++) ...[
                      _CompactInventoryRow(
                        item: items[index],
                        canMutateStock: canMutateStock,
                        onShowMovements: onShowMovements,
                        onStockAction: onStockAction,
                      ),
                      if (index != items.length - 1)
                        const Divider(height: 1, color: Color(0xFFEEF1F4)),
                    ],
                  ],
                )
              : _InventoryTable(
                  items: items,
                  canMutateStock: canMutateStock,
                  onShowMovements: onShowMovements,
                  onStockAction: onStockAction,
                ),
        ),
      ],
    );
  }
}

class _InventorySurface extends StatelessWidget {
  const _InventorySurface({this.height, required this.child});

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

class _InventoryTable extends StatelessWidget {
  const _InventoryTable({
    required this.items,
    required this.canMutateStock,
    required this.onShowMovements,
    required this.onStockAction,
  });

  final List<InventoryItem> items;
  final bool canMutateStock;
  final ValueChanged<Product> onShowMovements;
  final void Function(StockOperationMode mode, Product product) onStockAction;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowHeight: 48,
        columns: const [
          DataColumn(label: _TableHeading('KODE / NAMA PRODUK')),
          DataColumn(label: _TableHeading('KATEGORI')),
          DataColumn(label: _TableHeading('SATUAN')),
          DataColumn(label: _TableHeading('STOK SAAT INI')),
          DataColumn(label: _TableHeading('MINIMUM')),
          DataColumn(label: _TableHeading('STATUS STOK')),
          DataColumn(label: _TableHeading('AKSI')),
        ],
        rows: items
            .map(
              (item) => DataRow(
                cells: [
                  DataCell(
                    SizedBox(
                      width: 210,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.product.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            item.product.productCode,
                            style: const TextStyle(
                              color: AppColors.textHint,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  DataCell(_CellText(item.product.category.name, width: 130)),
                  DataCell(_CellText(
                    '${item.product.baseUnit.name} (${item.product.baseUnit.symbol})',
                    width: 125,
                  )),
                  DataCell(_StockValue(item: item)),
                  DataCell(_CellText(
                    '${item.product.minimumStock} ${item.product.baseUnit.symbol}',
                    width: 100,
                  )),
                  DataCell(StockStatusBadge(status: item.stockStatus)),
                  DataCell(
                    _RowActions(
                      product: item.product,
                      canMutateStock: canMutateStock,
                      onShowMovements: onShowMovements,
                      onStockAction: onStockAction,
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

class _CompactInventoryRow extends StatelessWidget {
  const _CompactInventoryRow({
    required this.item,
    required this.canMutateStock,
    required this.onShowMovements,
    required this.onStockAction,
  });

  final InventoryItem item;
  final bool canMutateStock;
  final ValueChanged<Product> onShowMovements;
  final void Function(StockOperationMode mode, Product product) onStockAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StockStatusBadge(status: item.stockStatus),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${item.product.productCode} · ${item.product.category.name}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(
                child: _StockValue(item: item),
              ),
              Text(
                'Minimum ${item.product.minimumStock} '
                '${item.product.baseUnit.symbol}',
                style: const TextStyle(
                  color: AppColors.textHint,
                  fontSize: 10,
                ),
              ),
              _RowActions(
                product: item.product,
                canMutateStock: canMutateStock,
                onShowMovements: onShowMovements,
                onStockAction: onStockAction,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RowActions extends StatelessWidget {
  const _RowActions({
    required this.product,
    required this.canMutateStock,
    required this.onShowMovements,
    required this.onStockAction,
  });

  final Product product;
  final bool canMutateStock;
  final ValueChanged<Product> onShowMovements;
  final void Function(StockOperationMode mode, Product product) onStockAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Detail ${product.name}',
          visualDensity: VisualDensity.compact,
          icon: const Icon(
            Icons.visibility_outlined,
            size: 18,
            color: AppColors.primary,
          ),
          onPressed: () => showProductDetailDialog(
            context: context,
            product: product,
          ),
        ),
        IconButton(
          tooltip: 'Riwayat mutasi ${product.name}',
          visualDensity: VisualDensity.compact,
          icon: const Icon(
            Icons.history_rounded,
            size: 18,
            color: AppColors.accent,
          ),
          onPressed: () => onShowMovements(product),
        ),
        if (canMutateStock)
          PopupMenuButton<StockOperationMode>(
            tooltip: 'Aksi stok ${product.name}',
            icon: const Icon(
              Icons.more_vert_rounded,
              size: 18,
              color: AppColors.textSecondary,
            ),
            onSelected: (mode) => onStockAction(mode, product),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: StockOperationMode.stockIn,
                child: Text('Stok Masuk'),
              ),
              PopupMenuItem(
                value: StockOperationMode.stockOut,
                child: Text('Stok Keluar'),
              ),
              PopupMenuItem(
                value: StockOperationMode.adjustment,
                child: Text('Stok Opname'),
              ),
            ],
          ),
      ],
    );
  }
}

class _StockValue extends StatelessWidget {
  const _StockValue({required this.item});

  final InventoryItem item;

  @override
  Widget build(BuildContext context) {
    final color = switch (item.stockStatus) {
      StockStatus.safe => AppColors.success,
      StockStatus.low => AppColors.warning,
      StockStatus.out => AppColors.error,
    };
    return Text(
      '${item.product.stock} ${item.product.baseUnit.symbol}',
      style: TextStyle(
        color: color,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _CellText extends StatelessWidget {
  const _CellText(this.value, {required this.width});

  final String value;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Text(
        value,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 10),
      ),
    );
  }
}

class _TableHeading extends StatelessWidget {
  const _TableHeading(this.label);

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

class _InventoryPagination extends StatelessWidget {
  const _InventoryPagination({required this.controller});

  final InventoryController controller;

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
          onPressed:
              controller.page < controller.totalPages && !controller.isLoading
                  ? () => unawaited(controller.changePage(controller.page + 1))
                  : null,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}
