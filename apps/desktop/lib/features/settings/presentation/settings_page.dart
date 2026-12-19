import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/networking/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../application/settings_controller.dart';
import '../data/settings_repository.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    required this.apiClient,
    this.canEdit = false,
    super.key,
  });

  final ApiClient apiClient;
  final bool canEdit;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final SettingsController _controller;
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _footerController = TextEditingController();
  bool _hydrated = false;

  @override
  void initState() {
    super.initState();
    _controller = SettingsController(
      repository: SettingsRepository(widget.apiClient),
    );
    unawaited(_load());
  }

  Future<void> _load() async {
    await _controller.fetch();
    if (!mounted) return;
    final settings = _controller.settings;
    if (settings != null) {
      _nameController.text = settings.pharmacyName;
      _addressController.text = settings.address;
      _phoneController.text = settings.phone;
      _footerController.text = settings.receiptFooter;
      setState(() => _hydrated = true);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _footerController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!widget.canEdit || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final saved = await _controller.save(
      pharmacyName: _nameController.text,
      address: _addressController.text,
      phone: _phoneController.text,
      receiptFooter: _footerController.text,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: saved ? AppColors.success : AppColors.error,
          content: Text(
            saved
                ? 'Pengaturan apotek berhasil disimpan.'
                : (_controller.saveError ?? 'Gagal menyimpan pengaturan.'),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 860;
          final horizontalPadding = constraints.maxWidth < 600 ? 18.0 : 28.0;

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              24,
              horizontalPadding,
              28,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pengaturan Apotek',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Atur identitas apotek yang ditampilkan pada struk dan PDF.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Segarkan pengaturan',
                      onPressed:
                          _controller.isLoading ? null : () => unawaited(_load()),
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _buildBody(compact),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(bool compact) {
    if (_controller.isLoading && !_hydrated) {
      return const SizedBox(
        height: 240,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_controller.errorMessage != null && !_hydrated) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE4EAF0)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded,
                size: 36, color: AppColors.error),
            const SizedBox(height: 10),
            Text(
              _controller.errorMessage!,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () => unawaited(_load()),
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    final formCard = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE4EAF0)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!widget.canEdit) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, size: 17, color: AppColors.info),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Hanya role OWNER yang dapat mengubah pengaturan apotek.',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            TextFormField(
              controller: _nameController,
              enabled: widget.canEdit && !_controller.isSaving,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Nama Apotek *',
                hintText: 'Contoh: Apotek Arrahmanfarma',
                isDense: true,
              ),
              validator: (val) => (val == null || val.trim().isEmpty)
                  ? 'Nama apotek wajib diisi.'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _addressController,
              enabled: widget.canEdit && !_controller.isSaving,
              onChanged: (_) => setState(() {}),
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Alamat Apotek',
                hintText: 'Ditampilkan pada header struk jika diisi',
                isDense: true,
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phoneController,
              enabled: widget.canEdit && !_controller.isSaving,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Nomor Telepon',
                hintText: 'Contoh: 0812-xxxx-xxxx',
                isDense: true,
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _footerController,
              enabled: widget.canEdit && !_controller.isSaving,
              onChanged: (_) => setState(() {}),
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Catatan Footer Struk',
                hintText: 'Contoh: Terima kasih atas kunjungan Anda',
                isDense: true,
              ),
            ),
            if (widget.canEdit) ...[
              const SizedBox(height: 18),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  onPressed: _controller.isSaving ? null : _save,
                  icon: _controller.isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : const Icon(Icons.save_rounded, size: 18),
                  label: Text(
                    _controller.isSaving ? 'Menyimpan...' : 'Simpan Pengaturan',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    final previewCard = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE4EAF0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Preview Header & Footer Struk',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFD8E2EE)),
            ),
            child: Column(
              children: [
                Text(
                  _nameController.text.trim().isEmpty
                      ? 'Apotek Arrahmanfarma'
                      : _nameController.text.trim(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (_addressController.text.trim().isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    _addressController.text.trim(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                if (_phoneController.text.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Telp: ${_phoneController.text.trim()}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const Divider(height: 20),
                const Text(
                  '[ Daftar item transaksi ]',
                  style: TextStyle(fontSize: 10, color: AppColors.textHint),
                ),
                const Divider(height: 20),
                Text(
                  _footerController.text.trim().isEmpty
                      ? 'Terima kasih atas kunjungan Anda'
                      : _footerController.text.trim(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (compact) {
      return Column(
        children: [
          formCard,
          const SizedBox(height: 16),
          previewCard,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 3, child: formCard),
        const SizedBox(width: 16),
        Expanded(flex: 2, child: previewCard),
      ],
    );
  }
}
