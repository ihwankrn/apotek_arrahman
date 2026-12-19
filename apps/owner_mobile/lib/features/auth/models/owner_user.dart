class OwnerUser {
  const OwnerUser({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
  });

  final String id;
  final String username;
  final String fullName;
  final String role;

  bool get isOwner => role == 'OWNER';

  factory OwnerUser.fromJson(Map<String, dynamic> json) {
    return OwnerUser(
      id: _stringValue(json['id']),
      username: _stringValue(json['username']),
      fullName: _stringValue(json['fullName']).isEmpty
          ? _stringValue(json['username'])
          : _stringValue(json['fullName']),
      role: _stringValue(json['role']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'fullName': fullName,
        'role': role,
      };

  static String _stringValue(Object? value) => value is String ? value : '';
}
