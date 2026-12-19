import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/networking/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../application/category_controller.dart';
import '../data/category_repository.dart';
import '../models/category.dart';
import 'category_form_dialog.dart';

class CategoryPage extends StatefulWidget {
  const CategoryPage({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  State<CategoryPage> createState() => _CategoryPageState();
}

class _CategoryPageState extends State<CategoryPage> {
  late final CategoryController _controller;
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchTimer;

  @override
  void initState() {
    super.initState();
    _controller = CategoryController(
      repository: CategoryRepository(widget.apiClient),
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
    _searchTimer = Timer(const Duration(milliseconds: 350), () {
      unawaited(_controller.setSearch(value));
    });
  }

  Future<void> _openCreateDialog() async {
    final result = await showCategoryFormDialog(context: context);
    if (!mounted || result == null) return;
    final success = await _controller.create(
      name: result.name,
      description: result.description,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success
            ? 'Kategori berhasil ditambahkan.'
            : (_controller.errorMessage ?? 'Gagal menambahkan kategori.')),
      ),
    );
  }

  Future<void> _openEditDialog(Category category) async {
    final result = await showCategoryFormDialog(
      context: context,
      category: category,
    );
    if (!mounted || result == null) return;
    final success = await _controller.updateCategory(
      category: category,
      name: result.name,
      description: result.description,
      isActive: result.isActive,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success
            ? 'Kategori berhasil diperbarui.'
            : (_controller.errorMessage ?? 'Gagal memperbarui kategori.')),
      ),
    );
  }

  Future<void> _confirmDeactivate(Category category) async {
    if (!category.isActive) {
      await _reactivate(category);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nonaktifkan kategori?'),
        content: Text(
          'Kategori "${category.name}" akan dinonaktifkan. '
          'Data kategori tetap tersimpan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Nonaktifkan'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    final success = await _controller.deactivateCategory(category);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success
            ? 'Kategori berhasil dinonaktifkan.'
            : (_controller.errorMessage ?? 'Gagal menonaktifkan kategori.')),
      ),
    );
  }

  Future<void> _reactivate(Category category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Aktifkan kembali kategori?'),
        content: Text('Kategori "${category.name}" akan kembali aktif.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Aktifkan'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    final success = await _controller.updateCategory(
      category: category,
      name: category.name,
      description: category.description,
      isActive: true,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success
            ? 'Kategori berhasil diaktifkan.'
            : (_controller.errorMessage ?? 'Gagal mengaktifkan kategori.')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 720;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    compact ? 18 : 28,
                    24,
                    compact ? 18 : 28,
                    0,
                  ),
                  child: _PageHeader(
                    compact: compact,
                    onAdd: _openCreateDialog,
                    isMutating: _controller.isMutating,
                  ),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      compact ? 18 : 28,
                      0,
                      compact ? 18 : 28,
                      28,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SummaryCard(total: _controller.total),
                        const SizedBox(height: 16),
                        _CategoryToolbar(
                          searchController: _searchController,
                          statusFilter: _controller.statusFilter,
                          isLoading: _controller.isLoading,
                          onSearchChanged: _onSearchChanged,
                          onStatusChanged: (value) =>
                              unawaited(_controller.setStatusFilter(value)),
                          onRefresh: () => unawaited(
                              _controller.fetch(page: _controller.page)),
                        ),
                        const SizedBox(height: 12),
                        _CategoryContent(
                          controller: _controller,
                          compact: compact,
                          onRetry: () => unawaited(_controller.fetch(page: 1)),
                          onEdit: _openEditDialog,
                          onDeactivate: _confirmDeactivate,
                        ),
                        const SizedBox(height: 14),
                        _Pagination(
                          controller: _controller,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _PageHeader extends StatelessWidget {
  const _PageHeader({
    required this.compact,
    required this.onAdd,
    required this.isMutating,
  });

  final bool compact;
  final VoidCallback onAdd;
  final bool isMutating;

  @override
  Widget build(BuildContext context) {
    const title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Kategori Barang',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 5),
        Text(
          'Kelola klasifikasi obat dan produk apotek.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
    final button = ElevatedButton.icon(
      onPressed: isMutating ? null : onAdd,
      icon: const Icon(Icons.add_rounded, size: 18),
      label: const Text('Tambah Kategori'),
    );

    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          title,
          const SizedBox(height: 14),
          button,
        ],
      );
    }
    return Row(
      children: [
        const Expanded(child: title),
        button,
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.total});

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
              color: AppColors.primary.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.category_rounded,
              color: AppColors.primary,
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
                'Total kategori',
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

class _CategoryToolbar extends StatelessWidget {
  const _CategoryToolbar({
    required this.searchController,
    required this.statusFilter,
    required this.isLoading,
    required this.onSearchChanged,
    required this.onStatusChanged,
    required this.onRefresh,
  });

  final TextEditingController searchController;
  final CategoryStatusFilter statusFilter;
  final bool isLoading;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<CategoryStatusFilter> onStatusChanged;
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
              hintText: 'Cari nama kategori',
              prefixIcon: Icon(Icons.search_rounded, size: 20),
              isDense: true,
            ),
          ),
        );
        final controls = Wrap(
          spacing: 8,
          runSpacing: 8,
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
                child: DropdownButton<CategoryStatusFilter>(
                  value: statusFilter,
                  isDense: true,
                  items: const [
                    DropdownMenuItem(
                      value: CategoryStatusFilter.all,
                      child: Text('Semua status'),
                    ),
                    DropdownMenuItem(
                      value: CategoryStatusFilter.active,
                      child: Text('Aktif'),
                    ),
                    DropdownMenuItem(
                      value: CategoryStatusFilter.inactive,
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

class _CategoryContent extends StatelessWidget {
  const _CategoryContent({
    required this.controller,
    required this.compact,
    required this.onRetry,
    required this.onEdit,
    required this.onDeactivate,
  });

  final CategoryController controller;
  final bool compact;
  final VoidCallback onRetry;
  final ValueChanged<Category> onEdit;
  final ValueChanged<Category> onDeactivate;

  @override
  Widget build(BuildContext context) {
    if (controller.isLoading && controller.items.isEmpty) {
      return const _CategorySurface(
        height: 280,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (controller.errorMessage != null && controller.items.isEmpty) {
      return _CategorySurface(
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
      final isSearchEmpty = controller.search.isNotEmpty &&
          controller.statusFilter == CategoryStatusFilter.all;
      return _CategorySurface(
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
                  Icons.category_outlined,
                  color: AppColors.textHint,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                isSearchEmpty
                    ? 'Tidak ada kategori yang cocok'
                    : 'Tidak ada kategori',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                isSearchEmpty
                    ? 'Coba kata kunci pencarian lain.'
                    : 'Kategori baru dapat ditambahkan dengan tombol di atas.',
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
      return _CategorySurface(
        child: Column(
          children: [
            for (var index = 0; index < items.length; index++) ...[
              _CompactCategoryRow(
                category: items[index],
                onEdit: () => onEdit(items[index]),
                onDeactivate: () => onDeactivate(items[index]),
              ),
              if (index != items.length - 1)
                const Divider(height: 1, color: Color(0xFFEEF1F4)),
            ],
          ],
        ),
      );
    }

    return _CategorySurface(
      child: Column(
        children: [
          const _CategoryTableHeader(),
          const Divider(height: 1, color: Color(0xFFE8EDF2)),
          for (var index = 0; index < items.length; index++) ...[
            _CategoryTableRow(
              category: items[index],
              onEdit: () => onEdit(items[index]),
              onDeactivate: () => onDeactivate(items[index]),
            ),
            if (index != items.length - 1)
              const Divider(height: 1, color: Color(0xFFEEF1F4)),
          ],
        ],
      ),
    );
  }
}

class _CategorySurface extends StatelessWidget {
  const _CategorySurface({this.height, required this.child});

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

class _CategoryTableHeader extends StatelessWidget {
  const _CategoryTableHeader();

  @override
  Widget build(BuildContext context) {
    const textStyle = TextStyle(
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
            Expanded(flex: 3, child: Text('NAMA KATEGORI', style: textStyle)),
            Expanded(flex: 4, child: Text('DESKRIPSI', style: textStyle)),
            Expanded(flex: 2, child: Text('STATUS', style: textStyle)),
            Expanded(flex: 2, child: Text('DIPERBARUI', style: textStyle)),
            SizedBox(
              width: 96,
              child: Text('TINDAKAN', style: textStyle),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryTableRow extends StatelessWidget {
  const _CategoryTableRow({
    required this.category,
    required this.onEdit,
    required this.onDeactivate,
  });

  final Category category;
  final VoidCallback onEdit;
  final VoidCallback onDeactivate;

  @override
  Widget build(BuildContext context) {
    final date = category.updatedAt;
    final dateText = date == null
        ? '-'
        : DateFormat('dd MMM yyyy, HH:mm').format(date.toLocal());
    return SizedBox(
      height: 68,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Text(
                category.name,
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
              flex: 4,
              child: Text(
                category.description ?? '-',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _StatusBadge(isActive: category.isActive),
              ),
            ),
            Expanded(
              flex: 2,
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
                  IconButton(
                    tooltip:
                        category.isActive ? 'Nonaktifkan' : 'Aktifkan kembali',
                    onPressed: onDeactivate,
                    icon: Icon(
                      category.isActive
                          ? Icons.archive_outlined
                          : Icons.unarchive_outlined,
                      size: 18,
                      color: category.isActive
                          ? AppColors.error
                          : AppColors.success,
                    ),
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

class _CompactCategoryRow extends StatelessWidget {
  const _CompactCategoryRow({
    required this.category,
    required this.onEdit,
    required this.onDeactivate,
  });

  final Category category;
  final VoidCallback onEdit;
  final VoidCallback onDeactivate;

  @override
  Widget build(BuildContext context) {
    final date = category.updatedAt;
    final dateText =
        date == null ? '-' : DateFormat('dd MMM yyyy').format(date.toLocal());
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  category.name,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _StatusBadge(isActive: category.isActive),
            ],
          ),
          if (category.description != null) ...[
            const SizedBox(height: 7),
            Text(
              category.description!,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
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
              IconButton(
                tooltip: category.isActive ? 'Nonaktifkan' : 'Aktifkan kembali',
                onPressed: onDeactivate,
                icon: Icon(
                  category.isActive
                      ? Icons.archive_outlined
                      : Icons.unarchive_outlined,
                  size: 18,
                  color:
                      category.isActive ? AppColors.error : AppColors.success,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.isActive});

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

class _Pagination extends StatelessWidget {
  const _Pagination({required this.controller});

  final CategoryController controller;

  @override
  Widget build(BuildContext context) {
    final from = controller.total == 0
        ? 0
        : ((controller.page - 1) * controller.limit) + 1;
    final to = controller.total == 0
        ? 0
        : (controller.page * controller.limit).clamp(from, controller.total);
    return LayoutBuilder(
      builder: (context, constraints) {
        final text = Text(
          controller.total == 0
              ? 'Tidak ada data'
              : '$from-$to dari ${controller.total} kategori',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
          ),
        );
        final buttons = Row(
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
              text,
              const Spacer(),
              buttons,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            text,
            const SizedBox(height: 6),
            buttons,
          ],
        );
      },
    );
  }
}
