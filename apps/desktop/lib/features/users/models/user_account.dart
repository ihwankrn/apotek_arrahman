class UserAccount {
  const UserAccount({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String username;
  final String fullName;
  final String role;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get roleLabel => switch (role) {
        'OWNER' => 'Owner',
        'PEGAWAI' => 'Pegawai / Kasir',
        'MANAJEMEN_BARANG' => 'Manajemen Barang',
        _ => role,
      };

  factory UserAccount.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('UserAccount JSON must be an object');
    }
    final id = json['id']?.toString() ?? '';
    final username = json['username']?.toString() ?? '';
    if (id.isEmpty || username.isEmpty) {
      throw const FormatException('UserAccount id/username is required');
    }
    return UserAccount(
      id: id,
      username: username,
      fullName: json['fullName']?.toString() ?? username,
      role: json['role']?.toString() ?? 'PEGAWAI',
      isActive: json['isActive'] is bool ? json['isActive'] as bool : true,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

class PaginatedUsers {
  const PaginatedUsers({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });

  final List<UserAccount> items;
  final int total;
  final int page;
  final int limit;
  final int totalPages;

  factory PaginatedUsers.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('PaginatedUsers JSON must be an object');
    }
    final rawData = json['data'];
    final rawMeta = json['meta'];
    if (rawData is! List || rawMeta is! Map<String, dynamic>) {
      throw const FormatException('PaginatedUsers data/meta is invalid');
    }
    return PaginatedUsers(
      items: rawData.map(UserAccount.fromJson).toList(growable: false),
      total: (rawMeta['total'] as num?)?.toInt() ?? 0,
      page: (rawMeta['page'] as num?)?.toInt() ?? 1,
      limit: (rawMeta['limit'] as num?)?.toInt() ?? 20,
      totalPages: (rawMeta['totalPages'] as num?)?.toInt() ?? 1,
    );
  }
}
