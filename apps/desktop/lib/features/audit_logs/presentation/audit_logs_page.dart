import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/networking/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../application/audit_logs_controller.dart';
import '../data/audit_logs_repository.dart';
import '../models/audit_log_entry.dart';

class AuditLogsPage extends StatefulWidget {
  const AuditLogsPage({
    required this.apiClient,
    this.canView = false,
    super.key,
  });

  final ApiClient apiClient;
  final bool canView;

  @override
  State<AuditLogsPage> createState() => _AuditLogsPageState();
}

class _AuditLogsPageState extends State<AuditLogsPage> {
  late final AuditLogsController _controller;
  final _searchController = TextEditingController();
  Timer? _searchTimer;

  @override
  void initState() {
    super.initState();
    _controller = AuditLogsController(
      repository: AuditLogsRepository(widget.apiClient),
    );
    if (widget.canView) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(_controller.fetch());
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
    _searchTimer = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      unawaited(_controller.setSearch(value));
    });
  }

  Future<void> _showDetail(AuditLogEntry entry) async {
    const encoder = JsonEncoder.withIndent('  ');
    String formatJson(Object? data) {
      if (data == null) return '-';
      try {
        return encoder.convert(data);
      } catch (_) {
        return data.toString();
      }
    }

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Detail Audit · ${entry.action}'),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Entitas: ${entry.entity} (${entry.entityId ?? '-'})'),
                const SizedBox(height: 4),
                Text(
                  'Pengguna: ${entry.user?.fullName ?? '-'} (${entry.user?.username ?? '-'})',
                ),
                const SizedBox(height: 4),
                Text('IP Address: ${entry.ipAddress ?? '-'}'),
                const SizedBox(height: 4),
                Text(
                  'Waktu: ${DateFormat('dd MMM yyyy HH:mm:ss').format(entry.createdAt.toLocal())}',
                ),
                const SizedBox(height: 16),
                const Text('Data Sebelumnya', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                _JsonBlock(text: formatJson(entry.oldData)),
                const SizedBox(height: 12),
                const Text('Data Baru', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                _JsonBlock(text: formatJson(entry.newData)),
              ],
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.canView) {
      return Center(
        child: Card(
          margin: const EdgeInsets.all(24),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 48,
                  color: AppColors.error,
                ),
                const SizedBox(height: 12),
                Text(
                  'Akses Dibatasi',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Halaman audit log hanya dapat diakses oleh Owner.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Audit Log Aktivitas',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Riwayat perubahan penting pada pengguna, produk, stok, pembelian, penjualan, dan pengaturan.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: 20),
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
                            hintText: 'Cari aksi, entitas, atau pengguna...',
                            prefixIcon: Icon(Icons.search_rounded),
                            isDense: true,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 210,
                        child: DropdownButtonFormField<String?>(
                          isExpanded: true,
                          initialValue: _controller.entityFilter,
                          decoration: const InputDecoration(
                            labelText: 'Entitas',
                            isDense: true,
                          ),
                          items: const [
                            DropdownMenuItem(value: null, child: Text('Semua Entitas')),
                            DropdownMenuItem(value: 'User', child: Text('User')),
                            DropdownMenuItem(value: 'Product', child: Text('Product')),
                            DropdownMenuItem(value: 'Category', child: Text('Category')),
                            DropdownMenuItem(value: 'Unit', child: Text('Unit')),
                            DropdownMenuItem(value: 'Supplier', child: Text('Supplier')),
                            DropdownMenuItem(value: 'Purchase', child: Text('Purchase')),
                            DropdownMenuItem(value: 'Sale', child: Text('Sale')),
                            DropdownMenuItem(value: 'AppConfig', child: Text('Pengaturan')),
                          ],
                          onChanged: (value) => unawaited(_controller.setEntityFilter(value)),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _controller.isLoading ? null : () => unawaited(_controller.fetch()),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Muat Ulang'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(child: _buildBody(context)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context) {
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
        child: Center(
          child: Text('Belum ada catatan audit log yang sesuai.'),
        ),
      );
    }

    final dateFormat = DateFormat('dd MMM yyyy HH:mm');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: const [
              DataColumn(label: Text('Waktu')),
              DataColumn(label: Text('Pengguna')),
              DataColumn(label: Text('Aksi')),
              DataColumn(label: Text('Entitas')),
              DataColumn(label: Text('Detail')),
            ],
            rows: _controller.items.map((entry) {
              return DataRow(
                cells: [
                  DataCell(Text(dateFormat.format(entry.createdAt.toLocal()))),
                  DataCell(
                    Text(
                      entry.user != null
                          ? '${entry.user!.fullName} (${entry.user!.username})'
                          : '-',
                    ),
                  ),
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        entry.action,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                  DataCell(Text(entry.entity)),
                  DataCell(
                    TextButton.icon(
                      onPressed: () => unawaited(_showDetail(entry)),
                      icon: const Icon(Icons.visibility_outlined, size: 18),
                      label: const Text('Lihat'),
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
                'Total: ${_controller.total} log · Halaman ${_controller.page} dari ${_controller.totalPages}',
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

class _JsonBlock extends StatelessWidget {
  const _JsonBlock({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.surfaceVariant),
      ),
      child: SelectableText(
        text,
        style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
      ),
    );
  }
}
