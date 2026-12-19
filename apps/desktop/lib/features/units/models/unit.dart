class Unit {
  const Unit({
    required this.id,
    required this.name,
    required this.symbol,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String name;
  final String symbol;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Unit.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('Unit response must be an object.');
    }
    final id = value['id'];
    final name = value['name'];
    final symbol = value['symbol'];
    final isActive = value['isActive'];
    if (id is! int ||
        name is! String ||
        symbol is! String ||
        isActive is! bool) {
      throw const FormatException('Unit response has an invalid shape.');
    }

    return Unit(
      id: id,
      name: name,
      symbol: symbol,
      isActive: isActive,
      createdAt: _parseDate(value['createdAt']),
      updatedAt: _parseDate(value['updatedAt']),
    );
  }

  static DateTime? _parseDate(Object? value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }
}

class UnitPage {
  const UnitPage({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
  });

  final List<Unit> items;
  final int total;
  final int page;
  final int limit;

  factory UnitPage.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('Unit page response must be an object.');
    }
    final data = value['data'];
    final total = value['total'];
    final page = value['page'];
    final limit = value['limit'];
    if (data is! List || total is! int || page is! int || limit is! int) {
      throw const FormatException('Unit page response has an invalid shape.');
    }
    return UnitPage(
      items: data.map(Unit.fromJson).toList(growable: false),
      total: total,
      page: page,
      limit: limit,
    );
  }
}
