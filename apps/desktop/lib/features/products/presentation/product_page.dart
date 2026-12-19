import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/networking/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../categories/models/category.dart';
import '../application/product_controller.dart';
import '../data/product_repository.dart';
import '../models/product.dart';
import 'product_detail_dialog.dart';
import 'product_form_dialog.dart';

class ProductPage extends StatefulWidget {
  const ProductPage({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  late final ProductController _controller;
  final _searchController = TextEditingController();
  Timer? _searchTimer;

  @override
  void initState() {
    super.initState();
    _controller =
        ProductController(repository: ProductRepository(widget.apiClient));
    unawaited(_controller.fetch());
    unawaited(_controller.loadOptions());
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _search(String value) {
    _searchTimer?.cancel();
    _searchTimer = Timer(
      const Duration(milliseconds: 350),
      () => unawaited(_controller.setSearch(value)),
    );
  }

  Future<void> _addProduct() async {
    final result = await showProductFormDialog(
      context: context,
      controller: _controller,
    );
    if (!mounted || result == null) return;
    final saved = await _controller.create(
      categoryId: result.categoryId,
      baseUnitId: result.baseUnitId,
      supplierId: result.supplierId,
      name: result.name,
      productCode: result.productCode,
      brand: result.brand,
      description: result.description,
      purchasePrice: result.purchasePrice,
      sellingPrice: result.sellingPrice,
      minimumStock: result.minimumStock,
      stock: result.stock,
      medicineType: result.medicineType,
      requiresPrescription: result.requiresPrescription,
      barcodes: result.barcodes,
    );
    if (!mounted) return;
    _feedback(
      saved ? 'Produk berhasil ditambahkan.' : _failureMessage('menambahkan'),
    );
  }

  Future<void> _editProduct(Product product) async {
    final result = await showProductFormDialog(
      context: context,
      controller: _controller,
      product: product,
    );
    if (!mounted || result == null) return;
    final saved = await _controller.updateProduct(
      product: product,
      categoryId: result.categoryId,
      baseUnitId: result.baseUnitId,
      supplierId: result.supplierId,
      name: result.name,
      productCode: result.productCode,
      brand: result.brand,
      description: result.description,
      purchasePrice: result.purchasePrice,
      sellingPrice: result.sellingPrice,
      minimumStock: result.minimumStock,
      medicineType: result.medicineType,
      requiresPrescription: result.requiresPrescription,
      barcodes: result.barcodes,
    );
    if (!mounted) return;
    _feedback(
      saved ? 'Produk berhasil diperbarui.' : _failureMessage('memperbarui'),
    );
  }

  Future<void> _showDetails(Product product) {
    return showProductDetailDialog(context: context, product: product);
  }

  Future<void> _changeStatus(Product product) async {
    final activating = !product.isActive;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(activating ? 'Aktifkan produk?' : 'Nonaktifkan produk?'),
        content: Text(
          'Produk "${product.name}" akan ${activating ? 'diaktifkan kembali' : 'dinonaktifkan'}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: activating
                ? null
                : ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(activating ? 'Aktifkan' : 'Nonaktifkan'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    final changed = activating
        ? await _controller.setActive(product, isActive: true)
        : await _controller.deactivate(product);
    if (!mounted) return;
    _feedback(
      changed
          ? (activating
              ? 'Produk berhasil diaktifkan.'
              : 'Produk berhasil dinonaktifkan.')
          : _failureMessage(activating ? 'mengaktifkan' : 'menonaktifkan'),
    );
  }

  String _failureMessage(String action) =>
      _controller.errorMessage ?? 'Gagal $action produk.';

  void _feedback(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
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
                child: _ProductHeader(
                  compact: compact,
                  isMutating: _controller.isMutating,
                  onAdd: _addProduct,
                ),
              ),
              const SizedBox(height: 20),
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
                      _ProductSummary(total: _controller.total),
                      const SizedBox(height: 16),
                      _ProductToolbar(
                        searchController: _searchController,
                        controller: _controller,
                        onSearchChanged: _search,
                        onRefresh: () => unawaited(
                          _controller.fetch(page: _controller.page),
                        ),
                        onRetryOptions: () =>
                            unawaited(_controller.loadOptions(retry: true)),
                      ),
                      const SizedBox(height: 12),
                      _ProductContent(
                        controller: _controller,
                        compact: compact,
                        onRetry: () => unawaited(_controller.fetch(page: 1)),
                        onDetails: _showDetails,
                        onEdit: _editProduct,
                        onStatusChange: _changeStatus,
                      ),
                      const SizedBox(height: 14),
                      _ProductPagination(controller: _controller),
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

class _ProductHeader extends StatelessWidget {
  const _ProductHeader({
    required this.compact,
    required this.isMutating,
    required this.onAdd,
  });

  final bool compact;
  final bool isMutating;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    const title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Produk',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 5),
        Text(
          'Kelola katalog, harga, satuan dasar, dan informasi stok produk.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ],
    );
    final button = ElevatedButton.icon(
      onPressed: isMutating ? null : onAdd,
      icon: const Icon(Icons.add_rounded, size: 18),
      label: const Text('Tambah Produk'),
    );
    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [title, const SizedBox(height: 14), button],
      );
    }
    return Row(children: [const Expanded(child: title), button]);
  }
}

class _ProductSummary extends StatelessWidget {
  const _ProductSummary({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 260),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE4EAF0)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.medication_outlined,
              color: AppColors.accent,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$total',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Text(
                'Total produk',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProductToolbar extends StatelessWidget {
  const _ProductToolbar({
    required this.searchController,
    required this.controller,
    required this.onSearchChanged,
    required this.onRefresh,
    required this.onRetryOptions,
  });

  final TextEditingController searchController;
  final ProductController controller;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onRefresh;
  final VoidCallback onRetryOptions;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final search = SizedBox(
          width: constraints.maxWidth >= 900 ? 300 : double.infinity,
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
        final categories = controller.options?.categories ?? const <Category>[];
        final categoryFilter = SizedBox(
          width: constraints.maxWidth >= 900 ? 190 : double.infinity,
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
              ...categories.map(
                (category) => DropdownMenuItem<int?>(
                  value: category.id,
                  child: Text(category.name, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
            onChanged:
                controller.isLoadingOptions || controller.optionsError != null
                    ? null
                    : (value) => unawaited(controller.setCategory(value)),
          ),
        );
        final statusFilter = SizedBox(
          width: constraints.maxWidth >= 900 ? 150 : double.infinity,
          child: DropdownButtonFormField<ProductStatusFilter>(
            initialValue: controller.statusFilter,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Status',
              isDense: true,
            ),
            items: const [
              DropdownMenuItem(
                value: ProductStatusFilter.all,
                child: Text('Semua'),
              ),
              DropdownMenuItem(
                value: ProductStatusFilter.active,
                child: Text('Aktif'),
              ),
              DropdownMenuItem(
                value: ProductStatusFilter.inactive,
                child: Text('Nonaktif'),
              ),
            ],
            onChanged: controller.isLoading
                ? null
                : (value) {
                    if (value != null) {
                      unawaited(controller.setStatusFilter(value));
                    }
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
        final retryOptions = controller.optionsError == null
            ? const SizedBox.shrink()
            : IconButton(
                tooltip: 'Muat ulang pilihan form',
                onPressed: controller.isLoadingOptions ? null : onRetryOptions,
                icon: const Icon(Icons.warning_amber_rounded,
                    color: AppColors.warning),
              );
        if (constraints.maxWidth >= 900) {
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              search,
              categoryFilter,
              statusFilter,
              refresh,
              retryOptions,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            search,
            const SizedBox(height: 10),
            categoryFilter,
            const SizedBox(height: 8),
            statusFilter,
            const SizedBox(height: 8),
            Row(children: [refresh, retryOptions]),
          ],
        );
      },
    );
  }
}

class _ProductContent extends StatelessWidget {
  const _ProductContent({
    required this.controller,
    required this.compact,
    required this.onRetry,
    required this.onDetails,
    required this.onEdit,
    required this.onStatusChange,
  });

  final ProductController controller;
  final bool compact;
  final VoidCallback onRetry;
  final ValueChanged<Product> onDetails;
  final ValueChanged<Product> onEdit;
  final ValueChanged<Product> onStatusChange;

  @override
  Widget build(BuildContext context) {
    if (controller.isLoading && controller.items.isEmpty) {
      return const _ProductSurface(
        height: 280,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (controller.errorMessage != null && controller.items.isEmpty) {
      return _ProductSurface(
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

    final products = controller.items;
    if (products.isEmpty) {
      final hasFilter = controller.search.trim().isNotEmpty ||
          controller.categoryId != null ||
          controller.statusFilter != ProductStatusFilter.all;
      return _ProductSurface(
        height: 280,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.medication_outlined,
                size: 42,
                color: AppColors.textHint,
              ),
              const SizedBox(height: 12),
              Text(
                hasFilter ? 'Produk tidak ditemukan' : 'Belum ada produk',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                hasFilter
                    ? 'Ubah kata kunci atau filter untuk mencoba lagi.'
                    : 'Tambahkan produk untuk mulai mengelola katalog.',
                style: const TextStyle(color: AppColors.textHint, fontSize: 11),
              ),
              if (controller.errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  controller.errorMessage!,
                  style: const TextStyle(
                    color: AppColors.error,
                    fontSize: 11,
                  ),
                ),
                TextButton(onPressed: onRetry, child: const Text('Coba Lagi')),
              ],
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
        _ProductSurface(
          child: compact
              ? Column(
                  children: [
                    for (var index = 0; index < products.length; index++) ...[
                      _CompactProductRow(
                        product: products[index],
                        onDetails: () => onDetails(products[index]),
                        onEdit: () => onEdit(products[index]),
                        onStatusChange: () => onStatusChange(products[index]),
                      ),
                      if (index != products.length - 1)
                        const Divider(height: 1, color: Color(0xFFEEF1F4)),
                    ],
                  ],
                )
              : _ProductTable(
                  products: products,
                  onDetails: onDetails,
                  onEdit: onEdit,
                  onStatusChange: onStatusChange,
                ),
        ),
      ],
    );
  }
}

class _ProductSurface extends StatelessWidget {
  const _ProductSurface({this.height, required this.child});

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

class _ProductTable extends StatelessWidget {
  const _ProductTable({
    required this.products,
    required this.onDetails,
    required this.onEdit,
    required this.onStatusChange,
  });

  final List<Product> products;
  final ValueChanged<Product> onDetails;
  final ValueChanged<Product> onEdit;
  final ValueChanged<Product> onStatusChange;

  @override
  Widget build(BuildContext context) {
    final money = _moneyFormat();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowHeight: 48,
        columns: const [
          DataColumn(label: _TableHeading('KODE / NAMA')),
          DataColumn(label: _TableHeading('KATEGORI')),
          DataColumn(label: _TableHeading('SATUAN')),
          DataColumn(label: _TableHeading('SUPPLIER')),
          DataColumn(label: _TableHeading('HARGA BELI')),
          DataColumn(label: _TableHeading('HARGA JUAL')),
          DataColumn(label: _TableHeading('STOK')),
          DataColumn(label: _TableHeading('STATUS')),
          DataColumn(label: _TableHeading('TINDAKAN')),
        ],
        rows: products
            .map(
              (product) => DataRow(
                cells: [
                  DataCell(
                    SizedBox(
                      width: 190,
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
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${product.productCode}${product.barcodes.isEmpty ? '' : ' · ${product.barcodes.first.barcode}'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textHint,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  DataCell(_CellText(product.category.name, width: 130)),
                  DataCell(_CellText(
                    '${product.baseUnit.name} (${product.baseUnit.symbol})',
                    width: 135,
                  )),
                  DataCell(
                      _CellText(product.supplier?.name ?? '-', width: 150)),
                  DataCell(_CellText(
                    money.format(product.purchasePrice),
                    width: 115,
                  )),
                  DataCell(_CellText(
                    money.format(product.sellingPrice),
                    width: 115,
                    strong: true,
                  )),
                  DataCell(_StockBadge(product: product)),
                  DataCell(_ProductStatusBadge(isActive: product.isActive)),
                  DataCell(
                    _ProductActions(
                      product: product,
                      onDetails: () => onDetails(product),
                      onEdit: () => onEdit(product),
                      onStatusChange: () => onStatusChange(product),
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

class _CompactProductRow extends StatelessWidget {
  const _CompactProductRow({
    required this.product,
    required this.onDetails,
    required this.onEdit,
    required this.onStatusChange,
  });

  final Product product;
  final VoidCallback onDetails;
  final VoidCallback onEdit;
  final VoidCallback onStatusChange;

  @override
  Widget build(BuildContext context) {
    final money = _moneyFormat();
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  product.name,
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
              _ProductStatusBadge(isActive: product.isActive),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${product.productCode} · ${product.category.name}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              Text(
                'Jual ${money.format(product.sellingPrice)}',
                style: const TextStyle(
                  color: AppColors.primaryDark,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'Stok ${product.stock} ${product.baseUnit.symbol}'
                ' · Min. ${product.minimumStock}',
                style: TextStyle(
                  color: product.stock <= product.minimumStock
                      ? AppColors.warning
                      : AppColors.textSecondary,
                  fontSize: 10,
                  fontWeight: product.stock <= product.minimumStock
                      ? FontWeight.w700
                      : FontWeight.normal,
                ),
              ),
            ],
          ),
          _ProductActions(
            product: product,
            onDetails: onDetails,
            onEdit: onEdit,
            onStatusChange: onStatusChange,
            alignEnd: true,
          ),
        ],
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

class _CellText extends StatelessWidget {
  const _CellText(this.value, {required this.width, this.strong = false});

  final String value;
  final double width;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Text(
        value,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: strong ? AppColors.primaryDark : AppColors.textSecondary,
          fontSize: 10,
          fontWeight: strong ? FontWeight.w700 : FontWeight.normal,
        ),
      ),
    );
  }
}

class _StockBadge extends StatelessWidget {
  const _StockBadge({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final low = product.stock <= product.minimumStock;
    final color = low ? AppColors.warning : AppColors.success;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '${product.stock} ${product.baseUnit.symbol}',
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ProductStatusBadge extends StatelessWidget {
  const _ProductStatusBadge({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.success : AppColors.textHint;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isActive ? 'Aktif' : 'Nonaktif',
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ProductActions extends StatelessWidget {
  const _ProductActions({
    required this.product,
    required this.onDetails,
    required this.onEdit,
    required this.onStatusChange,
    this.alignEnd = false,
  });

  final Product product;
  final VoidCallback onDetails;
  final VoidCallback onEdit;
  final VoidCallback onStatusChange;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment:
          alignEnd ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: [
        IconButton(
          tooltip: 'Detail ${product.name}',
          onPressed: onDetails,
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.visibility_outlined, size: 18),
        ),
        IconButton(
          tooltip: 'Edit ${product.name}',
          onPressed: onEdit,
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.edit_outlined, size: 18),
        ),
        IconButton(
          tooltip: product.isActive ? 'Nonaktifkan' : 'Aktifkan',
          onPressed: onStatusChange,
          visualDensity: VisualDensity.compact,
          color: product.isActive ? AppColors.error : AppColors.success,
          icon: Icon(
            product.isActive
                ? Icons.block_rounded
                : Icons.check_circle_outline_rounded,
            size: 18,
          ),
        ),
      ],
    );
  }
}

class _ProductPagination extends StatelessWidget {
  const _ProductPagination({required this.controller});

  final ProductController controller;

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

NumberFormat _moneyFormat() => NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
