import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../models/unit.dart' as unit_model;

class UnitFormResult {
  const UnitFormResult({
    required this.name,
    required this.symbol,
    required this.isActive,
  });

  final String name;
  final String symbol;
  final bool isActive;
}

Future<UnitFormResult?> showUnitFormDialog({
  required BuildContext context,
  unit_model.Unit? unit,
}) {
  return showDialog<UnitFormResult>(
    context: context,
    barrierDismissible: false,
    builder: (context) => UnitFormDialog(unit: unit),
  );
}

class UnitFormDialog extends StatefulWidget {
  const UnitFormDialog({this.unit, super.key});

  final unit_model.Unit? unit;

  @override
  State<UnitFormDialog> createState() => _UnitFormDialogState();
}

class _UnitFormDialogState extends State<UnitFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _symbolController;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.unit?.name);
    _symbolController = TextEditingController(text: widget.unit?.symbol);
    _isActive = widget.unit?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _symbolController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      UnitFormResult(
        name: _nameController.text.trim(),
        symbol: _symbolController.text.trim(),
        isActive: _isActive,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.unit != null;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isEditing ? 'Edit Satuan' : 'Tambah Satuan',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Nama dan simbol satuan harus diisi.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 22),
                TextFormField(
                  controller: _nameController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nama satuan',
                    hintText: 'Contoh: Tablet',
                    prefixIcon: Icon(Icons.straighten_rounded),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Nama satuan wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _symbolController,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Simbol satuan',
                    hintText: 'Contoh: tab',
                    prefixIcon: Icon(Icons.short_text_rounded),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Simbol satuan wajib diisi.'
                      : null,
                  onFieldSubmitted: (_) => _submit(),
                ),
                if (isEditing) ...[
                  const SizedBox(height: 14),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Satuan aktif',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: const Text(
                      'Satuan tidak aktif tidak digunakan untuk pilihan baru.',
                      style: TextStyle(
                        color: AppColors.textHint,
                        fontSize: 11,
                      ),
                    ),
                    value: _isActive,
                    activeThumbColor: AppColors.success,
                    onChanged: (value) => setState(() => _isActive = value),
                  ),
                ],
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Batal'),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: _submit,
                      child: Text(isEditing ? 'Simpan Perubahan' : 'Tambah'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
