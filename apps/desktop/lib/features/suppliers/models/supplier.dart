class Supplier {
  const Supplier({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    required this.address,
    required this.contactPerson,
    required this.notes,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String name;
  final String? phone;
  final String? email;
  final String? address;
  final String? contactPerson;
  final String? notes;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Supplier.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('Supplier response must be an object.');
    }

    final id = value['id'];
    final name = value['name'];
    final isActive = value['isActive'];
    if (id is! int || name is! String || isActive is! bool) {
      throw const FormatException('Supplier response has an invalid shape.');
    }

    return Supplier(
      id: id,
      name: name,
      phone: _optionalString(value, 'phone'),
      email: _optionalString(value, 'email'),
      address: _optionalString(value, 'address'),
      contactPerson: _optionalString(value, 'contactPerson'),
      notes: _optionalString(value, 'notes'),
      isActive: isActive,
      createdAt: _parseDate(value['createdAt']),
      updatedAt: _parseDate(value['updatedAt']),
    );
  }

  static String? _optionalString(Map value, String key) {
    final field = value[key];
    if (field == null) return null;
    if (field is! String) {
      throw FormatException('Supplier $key must be a string or null.');
    }
    return field;
  }

  static DateTime? _parseDate(Object? value) {
    if (value == null || value == '') return null;
    if (value is! String) {
      throw const FormatException('Supplier date must be a string or null.');
    }
    final date = DateTime.tryParse(value);
    if (date == null) {
      throw const FormatException('Supplier date has an invalid format.');
    }
    return date;
  }
}

class SupplierPage {
  const SupplierPage({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
  });

  final List<Supplier> items;
  final int total;
  final int page;
  final int limit;

  factory SupplierPage.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('Supplier page response must be an object.');
    }
    final data = value['data'];
    final total = value['total'];
    final page = value['page'];
    final limit = value['limit'];
    if (data is! List || total is! int || page is! int || limit is! int) {
      throw const FormatException(
          'Supplier page response has an invalid shape.');
    }
    return SupplierPage(
      items: data.map(Supplier.fromJson).toList(growable: false),
      total: total,
      page: page,
      limit: limit,
    );
  }
}
