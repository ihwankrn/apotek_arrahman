import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/networking/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../application/users_controller.dart';
import '../data/users_repository.dart';
import '../models/user_account.dart';

class UsersPage extends StatefulWidget {
  const UsersPage({
    required this.apiClient,
    required this.currentUserId,
    this.canManage = false,
    super.key,
  });

  final ApiClient apiClient;
  final String currentUserId;
  final bool canManage;

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  late final UsersController _controller;
  final _searchController = TextEditingController();
  Timer? _searchTimer;

  @override
  void initState() {
    super.initState();
    _controller = UsersController(
      repository: UsersRepository(widget.apiClient),
    );
    if (widget.canManage) {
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
      builder: (_) => _UserFormDialog(controller: _controller),
    );
    if (created == true) {
      _showSnack('Pengguna baru berhasil ditambahkan.');
    }
  }

  Future<void> _openEditDialog(UserAccount user) async {
    final updated = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _UserFormDialog(
        controller: _controller,
        editingUser: user,
        isSelf: user.id == widget.currentUserId,
      ),
    );
    if (updated == true) {
      _showSnack('Data pengguna berhasil diperbarui.');
    }
  }

  Future<void> _openResetPasswordDialog(UserAccount user) async {
    final reset = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ResetPasswordDialog(
        controller: _controller,
        user: user,
      ),
    );
    if (reset == true) {
      _showSnack('Password untuk ${user.username} berhasil direset.');
    }
  }

  Future<void> _confirmToggleStatus(UserAccount user) async {
    final nextActive = !user.isActive;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(nextActive ? 'Aktifkan Pengguna' : 'Nonaktifkan Pengguna'),
        content: Text(
          nextActive
              ? 'Aktifkan kembali akun "${user.fullName}" (${user.username})?'
              : 'Nonaktifkan akun "${user.fullName}" (${user.username})? Pengguna tidak akan bisa login dan sesi aktif akan dihentikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: nextActive ? AppColors.primary : AppColors.error,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(nextActive ? 'Aktifkan' : 'Nonaktifkan'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final ok = await _controller.toggleStatus(user);
    if (ok) {
      _showSnack(
        nextActive
            ? 'Pengguna ${user.username} berhasil diaktifkan.'
            : 'Pengguna ${user.username} berhasil dinonaktifkan.',
      );
    } else {
      _showSnack(
        _controller.submitError ?? 'Gagal memperbarui status pengguna.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.canManage) {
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
                  'Halaman pengelolaan pengguna hanya dapat diakses oleh Owner.',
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
                        'Pengelolaan Pengguna',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Kelola akun pegawai, hak akses role, status aktif, dan reset password.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                      ),
                    ],
                  ),
                  FilledButton.icon(
                    onPressed: _openCreateDialog,
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: const Text('Tambah Pengguna'),
                  ),
                ],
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
                            hintText: 'Cari username atau nama lengkap...',
                            prefixIcon: Icon(Icons.search_rounded),
                            isDense: true,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 220,
                        child: DropdownButtonFormField<String?>(
                          isExpanded: true,
                          initialValue: _controller.roleFilter,
                          decoration: const InputDecoration(
                            labelText: 'Role',
                            isDense: true,
                          ),
                          items: const [
                            DropdownMenuItem(value: null, child: Text('Semua Role')),
                            DropdownMenuItem(value: 'OWNER', child: Text('Owner')),
                            DropdownMenuItem(value: 'PEGAWAI', child: Text('Pegawai / Kasir')),
                            DropdownMenuItem(
                              value: 'MANAJEMEN_BARANG',
                              child: Text('Manajemen Barang'),
                            ),
                          ],
                          onChanged: (value) => unawaited(_controller.setRoleFilter(value)),
                        ),
                      ),
                      SizedBox(
                        width: 200,
                        child: DropdownButtonFormField<bool?>(
                          isExpanded: true,
                          initialValue: _controller.isActiveFilter,
                          decoration: const InputDecoration(
                            labelText: 'Status',
                            isDense: true,
                          ),
                          items: const [
                            DropdownMenuItem(value: null, child: Text('Semua Status')),
                            DropdownMenuItem(value: true, child: Text('Aktif')),
                            DropdownMenuItem(value: false, child: Text('Nonaktif')),
                          ],
                          onChanged: (value) => unawaited(_controller.setStatusFilter(value)),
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
              Card(
                child: _buildBody(context),
              ),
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
          child: Text('Belum ada data pengguna yang cocok dengan filter.'),
        ),
      );
    }

    final dateFormat = DateFormat('dd MMM yyyy');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: const [
              DataColumn(label: Text('Username')),
              DataColumn(label: Text('Nama Lengkap')),
              DataColumn(label: Text('Role')),
              DataColumn(label: Text('Status')),
              DataColumn(label: Text('Dibuat')),
              DataColumn(label: Text('Aksi')),
            ],
            rows: _controller.items.map((user) {
              final isSelf = user.id == widget.currentUserId;
              return DataRow(
                cells: [
                  DataCell(
                    Text(
                      user.username,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  DataCell(Text(user.fullName)),
                  DataCell(_RoleBadge(role: user.role, label: user.roleLabel)),
                  DataCell(_StatusBadge(isActive: user.isActive)),
                  DataCell(Text(dateFormat.format(user.createdAt.toLocal()))),
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Edit Pengguna',
                          onPressed: () => unawaited(_openEditDialog(user)),
                          icon: const Icon(Icons.edit_outlined, size: 20),
                        ),
                        IconButton(
                          tooltip: 'Reset Password',
                          onPressed: () => unawaited(_openResetPasswordDialog(user)),
                          icon: const Icon(Icons.key_rounded, size: 20),
                        ),
                        IconButton(
                          tooltip: isSelf
                              ? 'Tidak dapat menonaktifkan akun sendiri'
                              : (user.isActive ? 'Nonaktifkan' : 'Aktifkan'),
                          onPressed: isSelf
                              ? null
                              : () => unawaited(_confirmToggleStatus(user)),
                          icon: Icon(
                            user.isActive
                                ? Icons.person_off_outlined
                                : Icons.person_outline_rounded,
                            size: 20,
                            color: isSelf
                                ? AppColors.textSecondary
                                : (user.isActive ? AppColors.error : AppColors.success),
                          ),
                        ),
                      ],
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
                'Total: ${_controller.total} pengguna · Halaman ${_controller.page} dari ${_controller.totalPages}',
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

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role, required this.label});

  final String role;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = switch (role) {
      'OWNER' => AppColors.primary,
      'PEGAWAI' => const Color(0xFF0F766E),
      'MANAJEMEN_BARANG' => const Color(0xFF7C3AED),
      _ => AppColors.textSecondary,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.success : AppColors.error;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isActive ? 'Aktif' : 'Nonaktif',
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _UserFormDialog extends StatefulWidget {
  const _UserFormDialog({
    required this.controller,
    this.editingUser,
    this.isSelf = false,
  });

  final UsersController controller;
  final UserAccount? editingUser;
  final bool isSelf;

  @override
  State<_UserFormDialog> createState() => _UserFormDialogState();
}

class _UserFormDialogState extends State<_UserFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _usernameController;
  late final TextEditingController _fullNameController;
  final _passwordController = TextEditingController();
  late String _role;
  String? _error;

  bool get _isEditing => widget.editingUser != null;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(
      text: widget.editingUser?.username ?? '',
    );
    _fullNameController = TextEditingController(
      text: widget.editingUser?.fullName ?? '',
    );
    _role = widget.editingUser?.role ?? 'PEGAWAI';
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _fullNameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _error = null);
    final ok = _isEditing
        ? await widget.controller.updateUser(
            id: widget.editingUser!.id,
            fullName: _fullNameController.text,
            role: _role,
          )
        : await widget.controller.createUser(
            username: _usernameController.text,
            password: _passwordController.text,
            fullName: _fullNameController.text,
            role: _role,
          );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = widget.controller.submitError ?? 'Terjadi kesalahan.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) => AlertDialog(
        title: Text(_isEditing ? 'Edit Pengguna' : 'Tambah Pengguna Baru'),
        content: SizedBox(
          width: 420,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _usernameController,
                  enabled: !_isEditing,
                  decoration: const InputDecoration(
                    labelText: 'Username',
                    hintText: 'contoh: kasir2',
                  ),
                  validator: (value) {
                    final v = value?.trim() ?? '';
                    if (v.length < 3) return 'Username minimal 3 karakter.';
                    if (!RegExp(r'^[a-zA-Z0-9._-]+$').hasMatch(v)) {
                      return 'Hanya huruf, angka, titik, underscore, atau strip.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _fullNameController,
                  decoration: const InputDecoration(labelText: 'Nama Lengkap'),
                  validator: (value) =>
                      (value?.trim().isEmpty ?? true) ? 'Nama lengkap wajib diisi.' : null,
                ),
                if (!_isEditing) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Password'),
                    validator: (value) =>
                        (value?.length ?? 0) < 6 ? 'Password minimal 6 karakter.' : null,
                  ),
                ],
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _role,
                  decoration: const InputDecoration(labelText: 'Role'),
                  items: const [
                    DropdownMenuItem(value: 'OWNER', child: Text('Owner')),
                    DropdownMenuItem(value: 'PEGAWAI', child: Text('Pegawai / Kasir')),
                    DropdownMenuItem(
                      value: 'MANAJEMEN_BARANG',
                      child: Text('Manajemen Barang'),
                    ),
                  ],
                  onChanged: widget.isSelf
                      ? null
                      : (value) {
                          if (value != null) setState(() => _role = value);
                        },
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: const TextStyle(color: AppColors.error, fontSize: 13),
                  ),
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

class _ResetPasswordDialog extends StatefulWidget {
  const _ResetPasswordDialog({
    required this.controller,
    required this.user,
  });

  final UsersController controller;
  final UserAccount user;

  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _error = null);
    final ok = await widget.controller.resetPassword(
      id: widget.user.id,
      newPassword: _passwordController.text,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = widget.controller.submitError ?? 'Gagal mereset password.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) => AlertDialog(
        title: Text('Reset Password · ${widget.user.username}'),
        content: SizedBox(
          width: 400,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password Baru'),
                  validator: (value) =>
                      (value?.length ?? 0) < 6 ? 'Minimal 6 karakter.' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _confirmController,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Konfirmasi Password Baru'),
                  validator: (value) => value != _passwordController.text
                      ? 'Konfirmasi password tidak cocok.'
                      : null,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: const TextStyle(color: AppColors.error, fontSize: 13),
                  ),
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
            child: Text(widget.controller.isSubmitting ? 'Menyimpan...' : 'Reset Password'),
          ),
        ],
      ),
    );
  }
}
