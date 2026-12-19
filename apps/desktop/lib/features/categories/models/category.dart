class Category {
  const Category({
    required this.id,
    required this.name,
    required this.description,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String name;
  final String? description;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Category.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('Category response must be an object.');
    }
    final id = value['id'];
    final name = value['name'];
    final isActive = value['isActive'];
    if (id is! int || name is! String || isActive is! bool) {
      throw const FormatException('Category response has an invalid shape.');
    }
    final description = value['description'];
    return Category(
      id: id,
      name: name,
      description:
          description is String && description.isNotEmpty ? description : null,
      isActive: isActive,
      createdAt: _parseDate(value['createdAt']),
      updatedAt: _parseDate(value['updatedAt']),
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'isActive': isActive,
        'createdAt': createdAt?.toIso8601String(),
        'updatedAt': updatedAt?.toIso8601String(),
      };

  static DateTime? _parseDate(Object? value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }
}

class CategoryPage {
  const CategoryPage({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
  });

  final List<Category> items;
  final int total;
  final int page;
  final int limit;

  factory CategoryPage.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('Category page response must be an object.');
    }
    final data = value['data'];
    final total = value['total'];
    final page = value['page'];
    final limit = value['limit'];
    if (data is! List || total is! int || page is! int || limit is! int) {
      throw const FormatException(
          'Category page response has an invalid shape.');
    }
    return CategoryPage(
      items: data.map(Category.fromJson).toList(growable: false),
      total: total,
      page: page,
      limit: limit,
    );
  }
}
