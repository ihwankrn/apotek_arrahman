import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/networking/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../application/unit_controller.dart';
import '../data/unit_repository.dart';
import '../models/unit.dart' as unit_model;
import 'unit_form_dialog.dart';

class UnitPage extends StatefulWidget {
  const UnitPage({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  State<UnitPage> createState() => _UnitPageState();
}

class _UnitPageState extends State<UnitPage> {
  late final UnitController _controller;
  final _searchController = TextEditingController();
  Timer? _searchTimer;

  @override
  void initState() {
    super.initState();
    _controller = UnitController(repository: UnitRepository(widget.apiClient));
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

  Future<void> _addUnit() async {
    final result = await showUnitFormDialog(context: context);
    if (!mounted || result == null) return;
    final saved = await _controller.create(
      name: result.name,
      symbol: result.symbol,
    );
    if (!mounted) return;
    _showFeedback(
      saved ? 'Satuan berhasil ditambahkan.' : _failureMessage('menambahkan'),
    );
  }

  Future<void> _editUnit(unit_model.Unit unit) async {
    final result = await showUnitFormDialog(context: context, unit: unit);
    if (!mounted || result == null) return;
    final saved = await _controller.updateUnit(
      unit: unit,
      name: result.name,
      symbol: result.symbol,
      isActive: result.isActive,
    );
    if (!mounted) return;
    _showFeedback(
      saved ? 'Satuan berhasil diperbarui.' : _failureMessage('memperbarui'),
    );
  }

  Future<void> _changeStatus(unit_model.Unit unit) async {
    final activating = !unit.isActive;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(activating ? 'Aktifkan satuan?' : 'Nonaktifkan satuan?'),
        content: Text(
          activating
              ? 'Satuan "${unit.name}" akan diaktifkan kembali.'
              : 'Satuan "${unit.name}" akan dinonaktifkan. '
                  'Jika masih digunakan produk, backend akan menolak perubahan ini.',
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
        ? await _controller.updateUnit(
            unit: unit,
            name: unit.name,
            symbol: unit.symbol,
            isActive: true,
          )
        : await _controller.deactivateUnit(unit);
    if (!mounted) return;
    _showFeedback(
      changed
          ? (activating
              ? 'Satuan berhasil diaktifkan.'
              : 'Satuan berhasil dinonaktifkan.')
          : _failureMessage(activating ? 'mengaktifkan' : 'menonaktifkan'),
    );
  }

  String _failureMessage(String action) =>
      _controller.errorMessage ?? 'Gagal $action satuan.';

  void _showFeedback(String message) {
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
                child: _UnitPageHeader(
                  compact: compact,
                  isMutating: _controller.isMutating,
                  onAdd: _addUnit,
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
                      _UnitSummary(total: _controller.total),
                      const SizedBox(height: 16),
                      _UnitToolbar(
                        searchController: _searchController,
                        statusFilter: _controller.statusFilter,
                        isLoading: _controller.isLoading,
                        onSearchChanged: _search,
                        onStatusChanged: _controller.setStatusFilter,
                        onRefresh: () => unawaited(
                            _controller.fetch(page: _controller.page)),
                      ),
                      const SizedBox(height: 12),
                      _UnitContent(
                        controller: _controller,
                        compact: compact,
                        onRetry: () => unawaited(_controller.fetch(page: 1)),
                        onEdit: _editUnit,
                        onStatusChange: _changeStatus,
                      ),
                      const SizedBox(height: 14),
                      _UnitPagination(controller: _controller),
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

class _UnitPageHeader extends StatelessWidget {
  const _UnitPageHeader({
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
          'Satuan Barang',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 5),
        Text(
          'Kelola satuan dasar dan simbol yang digunakan dalam operasional apotek.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ],
    );
    final addButton = ElevatedButton.icon(
      onPressed: isMutating ? null : onAdd,
      icon: const Icon(Icons.add_rounded, size: 18),
      label: const Text('Tambah Satuan'),
    );
    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          title,
          const SizedBox(height: 14),
          addButton,
        ],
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

class _UnitSummary extends StatelessWidget {
  const _UnitSummary({required this.total});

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
              Icons.straighten_rounded,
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
                'Total satuan',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UnitToolbar extends StatelessWidget {
  const _UnitToolbar({
    required this.searchController,
    required this.statusFilter,
    required this.isLoading,
    required this.onSearchChanged,
    required this.onStatusChanged,
    required this.onRefresh,
  });

  final TextEditingController searchController;
  final UnitStatusFilter statusFilter;
  final bool isLoading;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<UnitStatusFilter> onStatusChanged;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final search = SizedBox(
          width: constraints.maxWidth >= 720 ? 320 : double.infinity,
          child: TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            decoration: const InputDecoration(
              hintText: 'Cari nama atau simbol satuan',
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
                child: DropdownButton<UnitStatusFilter>(
                  value: statusFilter,
                  isDense: true,
                  items: const [
                    DropdownMenuItem(
                      value: UnitStatusFilter.all,
                      child: Text('Semua status'),
                    ),
                    DropdownMenuItem(
                      value: UnitStatusFilter.active,
                      child: Text('Aktif'),
                    ),
                    DropdownMenuItem(
                      value: UnitStatusFilter.inactive,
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
            children: [
              search,
              const Spacer(),
              controls,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            search,
            const SizedBox(height: 10),
            controls,
          ],
        );
      },
    );
  }
}

class _UnitContent extends StatelessWidget {
  const _UnitContent({
    required this.controller,
    required this.compact,
    required this.onRetry,
    required this.onEdit,
    required this.onStatusChange,
  });

  final UnitController controller;
  final bool compact;
  final VoidCallback onRetry;
  final ValueChanged<unit_model.Unit> onEdit;
  final ValueChanged<unit_model.Unit> onStatusChange;

  @override
  Widget build(BuildContext context) {
    if (controller.isLoading && controller.items.isEmpty) {
      return const _UnitSurface(
        height: 280,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (controller.errorMessage != null && controller.items.isEmpty) {
      return _UnitSurface(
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

    final units = controller.filteredItems;
    if (units.isEmpty) {
      final searchEmpty = controller.search.isNotEmpty &&
          controller.statusFilter == UnitStatusFilter.all;
      return _UnitSurface(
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
                  Icons.straighten_rounded,
                  color: AppColors.textHint,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                searchEmpty
                    ? 'Tidak ada satuan yang cocok'
                    : 'Belum ada satuan',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                searchEmpty
                    ? 'Coba kata kunci pencarian lain.'
                    : 'Tambahkan satuan untuk mulai mengelola data.',
                style: const TextStyle(
                  color: AppColors.textHint,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (compact) {
      return _UnitSurface(
        child: Column(
          children: [
            for (var index = 0; index < units.length; index++) ...[
              _CompactUnitRow(
                unit: units[index],
                onEdit: () => onEdit(units[index]),
                onStatusChange: () => onStatusChange(units[index]),
              ),
              if (index != units.length - 1)
                const Divider(height: 1, color: Color(0xFFEEF1F4)),
            ],
          ],
        ),
      );
    }

    return _UnitSurface(
      child: Column(
        children: [
          const _UnitTableHeader(),
          const Divider(height: 1, color: Color(0xFFE8EDF2)),
          for (var index = 0; index < units.length; index++) ...[
            _UnitTableRow(
              unit: units[index],
              onEdit: () => onEdit(units[index]),
              onStatusChange: () => onStatusChange(units[index]),
            ),
            if (index != units.length - 1)
              const Divider(height: 1, color: Color(0xFFEEF1F4)),
          ],
        ],
      ),
    );
  }
}

class _UnitSurface extends StatelessWidget {
  const _UnitSurface({this.height, required this.child});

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

class _UnitTableHeader extends StatelessWidget {
  const _UnitTableHeader();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      color: AppColors.textHint,
      fontSize: 10,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.3,
    );
    return const SizedBox(
      height: 48,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 18),
        child: Row(
          children: [
            Expanded(flex: 4, child: Text('NAMA SATUAN', style: style)),
            Expanded(flex: 2, child: Text('SIMBOL', style: style)),
            Expanded(flex: 2, child: Text('STATUS', style: style)),
            Expanded(flex: 3, child: Text('DIPERBARUI', style: style)),
            SizedBox(width: 96, child: Text('TINDAKAN', style: style)),
          ],
        ),
      ),
    );
  }
}

class _UnitTableRow extends StatelessWidget {
  const _UnitTableRow({
    required this.unit,
    required this.onEdit,
    required this.onStatusChange,
  });

  final unit_model.Unit unit;
  final VoidCallback onEdit;
  final VoidCallback onStatusChange;

  @override
  Widget build(BuildContext context) {
    final updatedAt = unit.updatedAt;
    final dateText = updatedAt == null
        ? '-'
        : DateFormat('dd MMM yyyy, HH:mm').format(updatedAt.toLocal());
    return SizedBox(
      height: 66,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: Text(
                unit.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    unit.symbol,
                    style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _UnitStatusBadge(isActive: unit.isActive),
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                dateText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                ),
              ),
            ),
            SizedBox(
              width: 96,
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Edit',
                    onPressed: onEdit,
                    icon: const Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ),
                  _StatusActionButton(
                    isActive: unit.isActive,
                    onPressed: onStatusChange,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactUnitRow extends StatelessWidget {
  const _CompactUnitRow({
    required this.unit,
    required this.onEdit,
    required this.onStatusChange,
  });

  final unit_model.Unit unit;
  final VoidCallback onEdit;
  final VoidCallback onStatusChange;

  @override
  Widget build(BuildContext context) {
    final updatedAt = unit.updatedAt;
    final dateText = updatedAt == null
        ? '-'
        : DateFormat('dd MMM yyyy').format(updatedAt.toLocal());
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  unit.name,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _UnitStatusBadge(isActive: unit.isActive),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  unit.symbol,
                  style: const TextStyle(
                    color: AppColors.primaryDark,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Diperbarui: $dateText',
                  style: const TextStyle(
                    color: AppColors.textHint,
                    fontSize: 10,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Edit',
                onPressed: onEdit,
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
              ),
              _StatusActionButton(
                isActive: unit.isActive,
                onPressed: onStatusChange,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UnitStatusBadge extends StatelessWidget {
  const _UnitStatusBadge({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.success : AppColors.textHint;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isActive ? Icons.check_circle_outline : Icons.pause_circle_outline,
            size: 12,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            isActive ? 'Aktif' : 'Tidak aktif',
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusActionButton extends StatelessWidget {
  const _StatusActionButton({
    required this.isActive,
    required this.onPressed,
  });

  final bool isActive;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: isActive ? 'Nonaktifkan' : 'Aktifkan kembali',
      onPressed: onPressed,
      icon: Icon(
        isActive ? Icons.archive_outlined : Icons.unarchive_outlined,
        size: 18,
        color: isActive ? AppColors.error : AppColors.success,
      ),
    );
  }
}

class _UnitPagination extends StatelessWidget {
  const _UnitPagination({required this.controller});

  final UnitController controller;

  @override
  Widget build(BuildContext context) {
    final from = controller.total == 0
        ? 0
        : (controller.page - 1) * controller.limit + 1;
    final to = controller.total == 0
        ? 0
        : (controller.page * controller.limit).clamp(from, controller.total);
    return LayoutBuilder(
      builder: (context, constraints) {
        final countText = Text(
          controller.total == 0
              ? 'Tidak ada data'
              : '$from-$to dari ${controller.total} satuan',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
          ),
        );
        final pageControls = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Halaman sebelumnya',
              onPressed: controller.page <= 1
                  ? null
                  : () => unawaited(
                        controller.changePage(controller.page - 1),
                      ),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Text(
              '${controller.page}/${controller.totalPages}',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            IconButton(
              tooltip: 'Halaman berikutnya',
              onPressed: controller.page >= controller.totalPages
                  ? null
                  : () => unawaited(
                        controller.changePage(controller.page + 1),
                      ),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        );
        if (constraints.maxWidth >= 520) {
          return Row(
            children: [
              countText,
              const Spacer(),
              pageControls,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            countText,
            const SizedBox(height: 6),
            pageControls,
          ],
        );
      },
    );
  }
}
