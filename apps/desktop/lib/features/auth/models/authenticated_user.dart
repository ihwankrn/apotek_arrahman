class AuthenticatedUser {
  const AuthenticatedUser({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
    required this.permissions,
  });

  final String id;
  final String username;
  final String fullName;
  final String role;
  final List<String> permissions;

  factory AuthenticatedUser.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('User response must be an object.');
    }

    final id = value['id'];
    final username = value['username'];
    final fullName = value['fullName'];
    final role = value['role'];
    final permissions = value['permissions'];
    if (id is! String ||
        username is! String ||
        fullName is! String ||
        role is! String ||
        permissions is! List ||
        permissions.any((permission) => permission is! String)) {
      throw const FormatException('User response has an invalid shape.');
    }

    return AuthenticatedUser(
      id: id,
      username: username,
      fullName: fullName,
      role: role,
      permissions: List<String>.unmodifiable(permissions.cast<String>()),
    );
  }

  Map<String, Object> toJson() => {
        'id': id,
        'username': username,
        'fullName': fullName,
        'role': role,
        'permissions': permissions,
      };
}
