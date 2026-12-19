class AuditLogUser {
  const AuditLogUser({
    required this.id,
    required this.username,
    required this.fullName,
    this.role,
  });

  final String id;
  final String username;
  final String fullName;
  final String? role;

  factory AuditLogUser.fromJson(Map<String, dynamic> json) {
    return AuditLogUser(
      id: json['id']?.toString() ?? '',
      username: json['username']?.toString() ?? '-',
      fullName: json['fullName']?.toString() ?? '-',
      role: json['role']?.toString(),
    );
  }
}

class AuditLogEntry {
  const AuditLogEntry({
    required this.id,
    required this.action,
    required this.entity,
    required this.createdAt,
    this.userId,
    this.user,
    this.entityId,
    this.oldData,
    this.newData,
    this.ipAddress,
  });

  final String id;
  final String? userId;
  final AuditLogUser? user;
  final String action;
  final String entity;
  final String? entityId;
  final Object? oldData;
  final Object? newData;
  final String? ipAddress;
  final DateTime createdAt;

  factory AuditLogEntry.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('AuditLogEntry JSON must be an object');
    }
    final rawUser = json['user'];
    return AuditLogEntry(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString(),
      user: rawUser is Map<String, dynamic> ? AuditLogUser.fromJson(rawUser) : null,
      action: json['action']?.toString() ?? '-',
      entity: json['entity']?.toString() ?? '-',
      entityId: json['entityId']?.toString(),
      oldData: json['oldData'],
      newData: json['newData'],
      ipAddress: json['ipAddress']?.toString(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

class PaginatedAuditLogs {
  const PaginatedAuditLogs({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });

  final List<AuditLogEntry> items;
  final int total;
  final int page;
  final int limit;
  final int totalPages;

  factory PaginatedAuditLogs.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('PaginatedAuditLogs JSON must be an object');
    }
    final rawData = json['data'];
    final rawMeta = json['meta'];
    if (rawData is! List || rawMeta is! Map<String, dynamic>) {
      throw const FormatException('PaginatedAuditLogs data/meta is invalid');
    }
    return PaginatedAuditLogs(
      items: rawData.map(AuditLogEntry.fromJson).toList(growable: false),
      total: (rawMeta['total'] as num?)?.toInt() ?? 0,
      page: (rawMeta['page'] as num?)?.toInt() ?? 1,
      limit: (rawMeta['limit'] as num?)?.toInt() ?? 20,
      totalPages: (rawMeta['totalPages'] as num?)?.toInt() ?? 1,
    );
  }
}
