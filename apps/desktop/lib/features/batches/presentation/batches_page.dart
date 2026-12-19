import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/networking/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../products/models/product.dart';
import '../application/batches_controller.dart';
import '../data/batches_repository.dart';
import '../models/product_batch.dart';

class BatchesPage extends StatefulWidget {
  const BatchesPage({
    required this.apiClient,
    this.canManage = false,
    super.key,
  });

  final ApiClient apiClient;
  final bool canManage;

  @override
  State<BatchesPage> createState() => _BatchesPageState();
}

class _BatchesPageState extends State<BatchesPage> {
  late final BatchesController _controller;
  final _searchController = TextEditingController();
  Timer? _searchTimer;

  @override
  void initState() {
    super.initState();
    _controller = BatchesController(
      repository: BatchesRepository(widget.apiClient),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_controller.fetch());
    });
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
      if (!mounted) return;
      unawaited(_controller.setSearch(value));
    });
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: isError ? AppColors.error : AppColors.success,
          content: Text(message),
        ),
      );
  }

  Future<void> _openCreateDialog() async {
    final created = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _BatchFormDialog(controller: _controller),
    );
    if (created == true) {
      _showSnack('Batch & tanggal kedaluwarsa berhasil ditambahkan.');
    }
  }

  Future<void> _openEditDialog(ProductBatchItem batch) async {
    final updated = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _BatchEditDialog(controller: _controller, batch: batch),
    );
    if (updated == true) {
      _showSnack('Data batch ${batch.batchNumber} berhasil diperbarui.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final summary = _controller.summary;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Batch & Kedaluwarsa',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Pantau nomor batch, sisa stok per batch, dan peringatan obat mendekati kedaluwarsa.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                      ),
                    ],
                  ),
                  if (widget.canManage)
                    FilledButton.icon(
                      onPressed: _openCreateDialog,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Tambah Batch'),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  _SummaryCard(
                    title: 'Sudah Kedaluwarsa',
                    value: '${summary?.expiredCount ?? 0}',
                    icon: Icons.dangerous_outlined,
                    color: AppColors.error,
                  ),
                  _SummaryCard(
                    title: 'Segera Kedaluwarsa (≤${summary?.daysAhead ?? 30} hr)',
                    value: '${summary?.expiringSoonCount ?? 0}',
                    icon: Icons.warning_amber_rounded,
                    color: AppColors.warning,
                  ),
                  _SummaryCard(
                    title: 'Batch Aktif',
                    value: '${summary?.totalActiveBatches ?? 0}',
                    icon: Icons.inventory_2_outlined,
                    color: AppColors.primary,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: 280,
                        child: TextField(
                          controller: _searchController,
                          onChanged: _onSearchChanged,
                          decoration: const InputDecoration(
                            hintText: 'Cari nomor batch atau nama produk...',
                            prefixIcon: Icon(Icons.search_rounded),
                            isDense: true,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 230,
                        child: DropdownButtonFormField<String?>(
                          isExpanded: true,
                          initialValue: _controller.statusFilter,
                          decoration: const InputDecoration(
                            labelText: 'Status Kedaluwarsa',
                            isDense: true,
                          ),
                          items: const [
                            DropdownMenuItem(value: null, child: Text('Semua Batch')),
                            DropdownMenuItem(value: 'expired', child: Text('Sudah Kedaluwarsa')),
                            DropdownMenuItem(
                              value: 'expiring_soon',
                              child: Text('Segera Kedaluwarsa'),
                            ),
                            DropdownMenuItem(value: 'active', child: Text('Batch Aktif')),
                          ],
                          onChanged: (value) => unawaited(_controller.setStatusFilter(value)),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed:
                            _controller.isLoading ? null : () => unawaited(_controller.fetch()),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Muat Ulang'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(child: _buildTable(context)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTable(BuildContext context) {
    if (_controller.isLoading && _controller.items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_controller.errorMessage != null && _controller.items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(36),
        child: Column(
          children: [
            const Icon(Icons.error_outline_rounded, size: 42, color: AppColors.error),
            const SizedBox(height: 10),
            Text(_controller.errorMessage!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => unawaited(_controller.fetch()),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    if (_controller.items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: Text('Belum ada data batch yang sesuai filter.')),
      );
    }

    final dateFormat = DateFormat('dd MMM yyyy');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: [
              const DataColumn(label: Text('No. Batch')),
              const DataColumn(label: Text('Produk')),
              const DataColumn(label: Text('Tgl Kedaluwarsa')),
              const DataColumn(label: Text('Sisa / Awal')),
              const DataColumn(label: Text('Status')),
              if (widget.canManage) const DataColumn(label: Text('Aksi')),
            ],
            rows: _controller.items.map((batch) {
              return DataRow(
                cells: [
                  DataCell(
                    Text(
                      batch.batchNumber,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  DataCell(
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(batch.productName, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(
                          batch.productCode,
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  DataCell(
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(dateFormat.format(batch.expiryDate.toLocal())),
                        Text(
                          batch.daysUntilExpiry < 0
                              ? 'Lewat ${batch.daysUntilExpiry.abs()} hari'
                              : '${batch.daysUntilExpiry} hari lagi',
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  DataCell(
                    Text('${batch.remainingQuantity} / ${batch.initialQuantity} ${batch.unitSymbol}'),
                  ),
                  DataCell(_ExpiryBadge(status: batch.expiryStatus, label: batch.statusLabel)),
                  if (widget.canManage)
                    DataCell(
                      IconButton(
                        tooltip: 'Edit Batch',
                        onPressed: () => unawaited(_openEditDialog(batch)),
                        icon: const Icon(Icons.edit_outlined, size: 20),
                      ),
                    ),
                ],
              );
            }).toList(growable: false),
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total: ${_controller.total} batch · Halaman ${_controller.page} dari ${_controller.totalPages}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Row(
                children: [
                  OutlinedButton(
                    onPressed: _controller.page > 1 && !_controller.isLoading
                        ? () => unawaited(_controller.changePage(_controller.page - 1))
                        : null,
                    child: const Text('Sebelumnya'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: _controller.page < _controller.totalPages && !_controller.isLoading
                        ? () => unawaited(_controller.changePage(_controller.page + 1))
                        : null,
                    child: const Text('Berikutnya'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 240,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExpiryBadge extends StatelessWidget {
  const _ExpiryBadge({required this.status, required this.label});

  final String status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'EXPIRED' => AppColors.error,
      'EXPIRING_SOON' => AppColors.warning,
      _ => AppColors.success,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _BatchFormDialog extends StatefulWidget {
  const _BatchFormDialog({required this.controller});

  final BatchesController controller;

  @override
  State<_BatchFormDialog> createState() => _BatchFormDialogState();
}

class _BatchFormDialogState extends State<_BatchFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _batchNumberController = TextEditingController();
  final _qtyController = TextEditingController(text: '1');
  final _priceController = TextEditingController();
  final _notesController = TextEditingController();
  List<Product> _products = [];
  String? _selectedProductId;
  DateTime _expiryDate = DateTime.now().add(const Duration(days: 180));
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_loadProducts());
    });
  }

  Future<void> _loadProducts() async {
    try {
      final list = await widget.controller.searchProducts('');
      if (!mounted) return;
      setState(() {
        _products = list;
        if (list.isNotEmpty) {
          _selectedProductId = list.first.id;
        }
      });
    } catch (_) {
      // Ignore silently in dropdown load
    }
  }

  @override
  void dispose() {
    _batchNumberController.dispose();
    _qtyController.dispose();
    _priceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2040),
    );
    if (picked != null && mounted) {
      setState(() => _expiryDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final productId = _selectedProductId;
    if (productId == null) {
      setState(() => _error = 'Pilih produk terlebih dahulu.');
      return;
    }
    setState(() => _error = null);
    final qty = int.parse(_qtyController.text.trim());
    final priceText = _priceController.text.trim().replaceAll(',', '.');
    final price = priceText.isEmpty ? null : double.tryParse(priceText);

    final ok = await widget.controller.createBatch(
      productId: productId,
      batchNumber: _batchNumberController.text,
      expiryDate: _expiryDate,
      initialQuantity: qty,
      purchasePrice: price,
      notes: _notesController.text,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = widget.controller.submitError ?? 'Gagal menyimpan batch.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateText = DateFormat('dd MMM yyyy').format(_expiryDate);
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) => AlertDialog(
        title: const Text('Tambah Batch Baru'),
        content: SizedBox(
          width: 440,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _selectedProductId,
                    decoration: const InputDecoration(labelText: 'Produk'),
                    items: _products
                        .map(
                          (p) => DropdownMenuItem(
                            value: p.id,
                            child: Text('${p.name} (${p.productCode})'),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: (value) => setState(() => _selectedProductId = value),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _batchNumberController,
                    decoration: const InputDecoration(
                      labelText: 'Nomor Batch',
                      hintText: 'Contoh: LOT-2026-A1',
                    ),
                    validator: (value) =>
                        (value?.trim().isEmpty ?? true) ? 'Nomor batch wajib diisi.' : null,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.event_rounded),
                    label: Text('Tanggal Kedaluwarsa: $dateText'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _qtyController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Jumlah Awal'),
                    validator: (value) {
                      final parsed = int.tryParse(value?.trim() ?? '');
                      if (parsed == null || parsed <= 0) return 'Masukkan angka > 0.';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _priceController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Harga Beli per Unit (Opsional)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _notesController,
                    decoration: const InputDecoration(labelText: 'Catatan (Opsional)'),
                    maxLines: 2,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(_error!, style: const TextStyle(color: AppColors.error, fontSize: 13)),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: widget.controller.isSubmitting
                ? null
                : () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: widget.controller.isSubmitting ? null : _submit,
            child: Text(widget.controller.isSubmitting ? 'Menyimpan...' : 'Simpan'),
          ),
        ],
      ),
    );
  }
}

class _BatchEditDialog extends StatefulWidget {
  const _BatchEditDialog({required this.controller, required this.batch});

  final BatchesController controller;
  final ProductBatchItem batch;

  @override
  State<_BatchEditDialog> createState() => _BatchEditDialogState();
}

class _BatchEditDialogState extends State<_BatchEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _qtyController;
  late final TextEditingController _notesController;
  late DateTime _expiryDate;
  late bool _isActive;
  String? _error;

  @override
  void initState() {
    super.initState();
    _qtyController = TextEditingController(text: '${widget.batch.remainingQuantity}');
    _notesController = TextEditingController(text: widget.batch.notes ?? '');
    _expiryDate = widget.batch.expiryDate;
    _isActive = widget.batch.isActive;
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2040),
    );
    if (picked != null && mounted) {
      setState(() => _expiryDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _error = null);
    final ok = await widget.controller.updateBatch(
      id: widget.batch.id,
      expiryDate: _expiryDate,
      remainingQuantity: int.parse(_qtyController.text.trim()),
      notes: _notesController.text,
      isActive: _isActive,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = widget.controller.submitError ?? 'Gagal memperbarui batch.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateText = DateFormat('dd MMM yyyy').format(_expiryDate);
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) => AlertDialog(
        title: Text('Edit Batch · ${widget.batch.batchNumber}'),
        content: SizedBox(
          width: 420,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(widget.batch.productName, style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.event_rounded),
                  label: Text('Tanggal Kedaluwarsa: $dateText'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _qtyController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Sisa Jumlah'),
                  validator: (value) {
                    final parsed = int.tryParse(value?.trim() ?? '');
                    if (parsed == null || parsed < 0) return 'Masukkan angka ≥ 0.';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  decoration: const InputDecoration(labelText: 'Catatan'),
                  maxLines: 2,
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Batch Aktif'),
                  value: _isActive,
                  onChanged: (value) => setState(() => _isActive = value),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: const TextStyle(color: AppColors.error, fontSize: 13)),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: widget.controller.isSubmitting
                ? null
                : () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: widget.controller.isSubmitting ? null : _submit,
            child: Text(widget.controller.isSubmitting ? 'Menyimpan...' : 'Simpan'),
          ),
        ],
      ),
    );
  }
}
