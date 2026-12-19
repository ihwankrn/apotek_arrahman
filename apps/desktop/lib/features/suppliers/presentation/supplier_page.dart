import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/networking/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../application/supplier_controller.dart';
import '../data/supplier_repository.dart';
import '../models/supplier.dart';
import 'supplier_form_dialog.dart';

class SupplierPage extends StatefulWidget {
  const SupplierPage({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  State<SupplierPage> createState() => _SupplierPageState();
}

class _SupplierPageState extends State<SupplierPage> {
  late final SupplierController _controller;
  final _searchController = TextEditingController();
  Timer? _searchTimer;

  @override
  void initState() {
    super.initState();
    _controller =
        SupplierController(repository: SupplierRepository(widget.apiClient));
    unawaited(_controller.fetch());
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

  Future<void> _addSupplier() async {
    final result = await showSupplierFormDialog(context: context);
    if (!mounted || result == null) return;
    final saved = await _controller.create(
      name: result.name,
      phone: result.phone,
      email: result.email,
      address: result.address,
      contactPerson: result.contactPerson,
      notes: result.notes,
    );
    if (!mounted) return;
    _feedback(
      saved ? 'Supplier berhasil ditambahkan.' : _failureMessage('menambahkan'),
    );
  }

  Future<void> _editSupplier(Supplier supplier) async {
    final result = await showSupplierFormDialog(
      context: context,
      supplier: supplier,
    );
    if (!mounted || result == null) return;
    final saved = await _controller.updateSupplier(
      supplier: supplier,
      name: result.name,
      phone: result.phone,
      email: result.email,
      address: result.address,
      contactPerson: result.contactPerson,
      notes: result.notes,
      isActive: supplier.isActive,
    );
    if (!mounted) return;
    _feedback(
      saved ? 'Supplier berhasil diperbarui.' : _failureMessage('memperbarui'),
    );
  }

  Future<void> _changeStatus(Supplier supplier) async {
    final activating = !supplier.isActive;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title:
            Text(activating ? 'Aktifkan supplier?' : 'Nonaktifkan supplier?'),
        content: Text(
          activating
              ? 'Supplier "${supplier.name}" akan diaktifkan kembali.'
              : 'Supplier "${supplier.name}" akan dinonaktifkan. '
                  'Supplier yang masih digunakan produk tidak dapat dinonaktifkan.',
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
        ? await _controller.updateSupplier(
            supplier: supplier,
            name: supplier.name,
            phone: supplier.phone,
            email: supplier.email,
            address: supplier.address,
            contactPerson: supplier.contactPerson,
            notes: supplier.notes,
            isActive: true,
          )
        : await _controller.deactivateSupplier(supplier);
    if (!mounted) return;
    _feedback(
      changed
          ? (activating
              ? 'Supplier berhasil diaktifkan.'
              : 'Supplier berhasil dinonaktifkan.')
          : _failureMessage(activating ? 'mengaktifkan' : 'menonaktifkan'),
    );
  }

  String _failureMessage(String action) =>
      _controller.errorMessage ?? 'Gagal $action supplier.';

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
          final compact = constraints.maxWidth < 720;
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
                child: _SupplierHeader(
                  compact: compact,
                  isMutating: _controller.isMutating,
                  onAdd: _addSupplier,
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
                      _SupplierSummary(total: _controller.total),
                      const SizedBox(height: 16),
                      _SupplierToolbar(
                        searchController: _searchController,
                        statusFilter: _controller.statusFilter,
                        isLoading: _controller.isLoading,
                        onSearchChanged: _search,
                        onStatusChanged: _controller.setStatusFilter,
                        onRefresh: () => unawaited(
                          _controller.fetch(page: _controller.page),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _SupplierContent(
                        controller: _controller,
                        compact: compact,
                        onRetry: () => unawaited(_controller.fetch(page: 1)),
                        onEdit: _editSupplier,
                        onStatusChange: _changeStatus,
                      ),
                      const SizedBox(height: 14),
                      _SupplierPagination(controller: _controller),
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

class _SupplierHeader extends StatelessWidget {
  const _SupplierHeader({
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
          'Supplier',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 5),
        Text(
          'Kelola data pemasok dan informasi kontak usaha.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ],
    );
    final addButton = ElevatedButton.icon(
      onPressed: isMutating ? null : onAdd,
      icon: const Icon(Icons.add_rounded, size: 18),
      label: const Text('Tambah Supplier'),
    );
    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [title, const SizedBox(height: 14), addButton],
      );
    }
    return Row(
      children: [
        const Expanded(child: title),
        addButton,
      ],
    );
  }
}

class _SupplierSummary extends StatelessWidget {
  const _SupplierSummary({required this.total});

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
              Icons.local_shipping_outlined,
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
                'Total supplier',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SupplierToolbar extends StatelessWidget {
  const _SupplierToolbar({
    required this.searchController,
    required this.statusFilter,
    required this.isLoading,
    required this.onSearchChanged,
    required this.onStatusChanged,
    required this.onRefresh,
  });

  final TextEditingController searchController;
  final SupplierStatusFilter statusFilter;
  final bool isLoading;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<SupplierStatusFilter> onStatusChanged;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final search = SizedBox(
          width: constraints.maxWidth >= 720 ? 340 : double.infinity,
          child: TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            decoration: const InputDecoration(
              hintText: 'Cari nama atau email supplier',
              prefixIcon: Icon(Icons.search_rounded, size: 20),
              isDense: true,
            ),
          ),
        );
        final controls = Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DropdownButtonHideUnderline(
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: const Color(0xFFE1E7ED)),
                ),
                child: DropdownButton<SupplierStatusFilter>(
                  value: statusFilter,
                  isDense: true,
                  items: const [
                    DropdownMenuItem(
                      value: SupplierStatusFilter.all,
                      child: Text('Semua status'),
                    ),
                    DropdownMenuItem(
                      value: SupplierStatusFilter.active,
                      child: Text('Aktif'),
                    ),
                    DropdownMenuItem(
                      value: SupplierStatusFilter.inactive,
                      child: Text('Tidak aktif'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) onStatusChanged(value);
                  },
                ),
              ),
            ),
            IconButton(
              tooltip: 'Segarkan',
              onPressed: isLoading ? null : onRefresh,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.white,
                side: const BorderSide(color: Color(0xFFE1E7ED)),
              ),
              icon: isLoading
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded, size: 19),
            ),
          ],
        );
        if (constraints.maxWidth >= 720) {
          return Row(
            children: [search, const Spacer(), controls],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [search, const SizedBox(height: 10), controls],
        );
      },
    );
  }
}

class _SupplierContent extends StatelessWidget {
  const _SupplierContent({
    required this.controller,
    required this.compact,
    required this.onRetry,
    required this.onEdit,
    required this.onStatusChange,
  });

  final SupplierController controller;
  final bool compact;
  final VoidCallback onRetry;
  final ValueChanged<Supplier> onEdit;
  final ValueChanged<Supplier> onStatusChange;

  @override
  Widget build(BuildContext context) {
    if (controller.isLoading && controller.items.isEmpty) {
      return const _SupplierSurface(
        height: 280,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (controller.errorMessage != null && controller.items.isEmpty) {
      return _SupplierSurface(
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

    final suppliers = controller.filteredItems;
    if (suppliers.isEmpty) {
      final noSearchResult = controller.search.trim().isNotEmpty;
      final noStatusResult =
          controller.statusFilter != SupplierStatusFilter.all;
      return _SupplierSurface(
        height: 280,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.local_shipping_outlined,
                  color: AppColors.textHint,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                noSearchResult
                    ? 'Supplier tidak ditemukan'
                    : noStatusResult
                        ? 'Tidak ada supplier dengan status ini'
                        : 'Belum ada supplier',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                noSearchResult
                    ? 'Coba kata kunci pencarian lain.'
                    : noStatusResult
                        ? 'Ubah filter status untuk melihat supplier lainnya.'
                        : 'Tambahkan supplier untuk mulai mengelola data.',
                style: const TextStyle(color: AppColors.textHint, fontSize: 11),
              ),
            ],
          ),
        ),
      );
    }

    if (compact) {
      return _SupplierSurface(
        child: Column(
          children: [
            for (var index = 0; index < suppliers.length; index++) ...[
              _CompactSupplierRow(
                supplier: suppliers[index],
                onEdit: () => onEdit(suppliers[index]),
                onStatusChange: () => onStatusChange(suppliers[index]),
              ),
              if (index != suppliers.length - 1)
                const Divider(height: 1, color: Color(0xFFEEF1F4)),
            ],
          ],
        ),
      );
    }

    return _SupplierSurface(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowHeight: 48,
          columns: const [
            DataColumn(label: _TableHeading('SUPPLIER')),
            DataColumn(label: _TableHeading('KONTAK')),
            DataColumn(label: _TableHeading('TELEPON')),
            DataColumn(label: _TableHeading('EMAIL')),
            DataColumn(label: _TableHeading('ALAMAT')),
            DataColumn(label: _TableHeading('STATUS')),
            DataColumn(label: _TableHeading('DIPERBARUI')),
            DataColumn(label: _TableHeading('TINDAKAN')),
          ],
          rows: suppliers
              .map(
                (supplier) => DataRow(
                  cells: [
                    DataCell(
                        _CellText(supplier.name, width: 180, strong: true)),
                    DataCell(_CellText(
                      supplier.contactPerson ?? '-',
                      width: 140,
                    )),
                    DataCell(_CellText(supplier.phone ?? '-', width: 120)),
                    DataCell(_CellText(supplier.email ?? '-', width: 180)),
                    DataCell(_CellText(supplier.address ?? '-', width: 210)),
                    DataCell(_SupplierStatusBadge(isActive: supplier.isActive)),
                    DataCell(_CellText(
                      _formatDate(supplier.updatedAt),
                      width: 135,
                    )),
                    DataCell(
                      _SupplierActions(
                        supplier: supplier,
                        onEdit: () => onEdit(supplier),
                        onStatusChange: () => onStatusChange(supplier),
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
}

class _SupplierSurface extends StatelessWidget {
  const _SupplierSurface({this.height, required this.child});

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
          color: strong ? AppColors.textPrimary : AppColors.textSecondary,
          fontSize: 11,
          fontWeight: strong ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
    );
  }
}

class _CompactSupplierRow extends StatelessWidget {
  const _CompactSupplierRow({
    required this.supplier,
    required this.onEdit,
    required this.onStatusChange,
  });

  final Supplier supplier;
  final VoidCallback onEdit;
  final VoidCallback onStatusChange;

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
                  supplier.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _SupplierStatusBadge(isActive: supplier.isActive),
            ],
          ),
          if (supplier.contactPerson != null) ...[
            const SizedBox(height: 8),
            _DetailText(
              icon: Icons.person_outline_rounded,
              text: supplier.contactPerson!,
            ),
          ],
          if (supplier.phone != null || supplier.email != null) ...[
            const SizedBox(height: 6),
            _DetailText(
              icon: Icons.contact_phone_outlined,
              text: [supplier.phone, supplier.email]
                  .whereType<String>()
                  .join('  ·  '),
            ),
          ],
          if (supplier.address != null) ...[
            const SizedBox(height: 6),
            _DetailText(
              icon: Icons.location_on_outlined,
              text: supplier.address!,
            ),
          ],
          if (supplier.notes != null) ...[
            const SizedBox(height: 6),
            _DetailText(icon: Icons.notes_rounded, text: supplier.notes!),
          ],
          Align(
            alignment: Alignment.centerRight,
            child: _SupplierActions(
              supplier: supplier,
              onEdit: onEdit,
              onStatusChange: onStatusChange,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailText extends StatelessWidget {
  const _DetailText({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: AppColors.textHint),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
          ),
        ),
      ],
    );
  }
}

class _SupplierStatusBadge extends StatelessWidget {
  const _SupplierStatusBadge({required this.isActive});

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
        isActive ? 'Aktif' : 'Tidak aktif',
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SupplierActions extends StatelessWidget {
  const _SupplierActions({
    required this.supplier,
    required this.onEdit,
    required this.onStatusChange,
  });

  final Supplier supplier;
  final VoidCallback onEdit;
  final VoidCallback onStatusChange;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Edit ${supplier.name}',
          onPressed: onEdit,
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.edit_outlined, size: 18),
        ),
        IconButton(
          tooltip: supplier.isActive ? 'Nonaktifkan' : 'Aktifkan',
          onPressed: onStatusChange,
          visualDensity: VisualDensity.compact,
          color: supplier.isActive ? AppColors.error : AppColors.success,
          icon: Icon(
            supplier.isActive
                ? Icons.block_rounded
                : Icons.check_circle_outline_rounded,
            size: 18,
          ),
        ),
      ],
    );
  }
}

class _SupplierPagination extends StatelessWidget {
  const _SupplierPagination({required this.controller});

  final SupplierController controller;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          '${controller.page} / ${controller.totalPages}',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
          ),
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

String _formatDate(DateTime? date) {
  if (date == null) return '-';
  return DateFormat('dd MMM yyyy, HH:mm').format(date.toLocal());
}
