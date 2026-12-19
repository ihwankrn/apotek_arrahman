import '../../categories/models/category.dart';
import '../../suppliers/models/supplier.dart';
import '../../units/models/unit.dart';

class ProductBarcode {
  const ProductBarcode({required this.barcode});

  final String barcode;

  factory ProductBarcode.fromJson(Object? value) {
    if (value is! Map || value['barcode'] is! String) {
      throw const FormatException('Product barcode response is invalid.');
    }
    return ProductBarcode(barcode: value['barcode'] as String);
  }
}

class ProductUnit {
  const ProductUnit({
    required this.unit,
    required this.conversionFactor,
    required this.sellingPrice,
    required this.isDefault,
  });

  final Unit unit;
  final double conversionFactor;
  final double sellingPrice;
  final bool isDefault;

  factory ProductUnit.fromJson(Object? value) {
    if (value is! Map || value['unit'] == null || value['isDefault'] is! bool) {
      throw const FormatException('Product unit response is invalid.');
    }
    return ProductUnit(
      unit: Unit.fromJson(value['unit']),
      conversionFactor:
          _parseNumber(value['conversionFactor'], 'conversionFactor'),
      sellingPrice: _parseNumber(value['sellingPrice'], 'sellingPrice'),
      isDefault: value['isDefault'] as bool,
    );
  }
}

class Product {
  const Product({
    required this.id,
    required this.category,
    required this.supplier,
    required this.name,
    required this.productCode,
    required this.brand,
    required this.description,
    required this.purchasePrice,
    required this.sellingPrice,
    required this.minimumStock,
    required this.stock,
    required this.baseUnit,
    required this.medicineType,
    required this.requiresPrescription,
    required this.isActive,
    required this.barcodes,
    required this.productUnits,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final Category category;
  final Supplier? supplier;
  final String name;
  final String productCode;
  final String? brand;
  final String? description;
  final double purchasePrice;
  final double sellingPrice;
  final int minimumStock;
  final int stock;
  final Unit baseUnit;
  final String? medicineType;
  final bool requiresPrescription;
  final bool isActive;
  final List<ProductBarcode> barcodes;
  final List<ProductUnit> productUnits;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Product.fromJson(Object? value) {
    if (value is! Map ||
        value['id'] is! String ||
        value['name'] is! String ||
        value['productCode'] is! String ||
        value['minimumStock'] is! int ||
        value['stock'] is! int ||
        value['requiresPrescription'] is! bool ||
        value['isActive'] is! bool ||
        value['category'] == null ||
        value['baseUnit'] == null) {
      throw const FormatException('Product response has an invalid shape.');
    }

    final supplierJson = value['supplier'];
    final brand = _optionalString(value, 'brand');
    final description = _optionalString(value, 'description');
    final medicineType = _optionalString(value, 'medicineType');
    final barcodesJson = value['barcodes'];
    final productUnitsJson = value['productUnits'];
    if (barcodesJson != null && barcodesJson is! List) {
      throw const FormatException('Product barcodes response is invalid.');
    }
    if (productUnitsJson != null && productUnitsJson is! List) {
      throw const FormatException('Product units response is invalid.');
    }

    return Product(
      id: value['id'] as String,
      category: Category.fromJson(value['category']),
      supplier: supplierJson == null ? null : Supplier.fromJson(supplierJson),
      name: value['name'] as String,
      productCode: value['productCode'] as String,
      brand: brand,
      description: description,
      purchasePrice: _parseNumber(value['purchasePrice'], 'purchasePrice'),
      sellingPrice: _parseNumber(value['sellingPrice'], 'sellingPrice'),
      minimumStock: value['minimumStock'] as int,
      stock: value['stock'] as int,
      baseUnit: Unit.fromJson(value['baseUnit']),
      medicineType: medicineType,
      requiresPrescription: value['requiresPrescription'] as bool,
      isActive: value['isActive'] as bool,
      barcodes: (barcodesJson as List? ?? const [])
          .map(ProductBarcode.fromJson)
          .toList(growable: false),
      productUnits: (productUnitsJson as List? ?? const [])
          .map(ProductUnit.fromJson)
          .toList(growable: false),
      createdAt: _parseDate(value['createdAt']),
      updatedAt: _parseDate(value['updatedAt']),
    );
  }
}

class ProductPage {
  const ProductPage({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
  });

  final List<Product> items;
  final int total;
  final int page;
  final int limit;

  factory ProductPage.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('Product page response must be an object.');
    }
    final data = value['data'];
    final total = value['total'];
    final page = value['page'];
    final limit = value['limit'];
    if (data is! List || total is! int || page is! int || limit is! int) {
      throw const FormatException(
          'Product page response has an invalid shape.');
    }
    return ProductPage(
      items: data.map(Product.fromJson).toList(growable: false),
      total: total,
      page: page,
      limit: limit,
    );
  }
}

class ProductFormOptions {
  const ProductFormOptions({
    required this.categories,
    required this.units,
    required this.suppliers,
  });

  final List<Category> categories;
  final List<Unit> units;
  final List<Supplier> suppliers;
}

String? _optionalString(Map value, String key) {
  final field = value[key];
  if (field == null) return null;
  if (field is! String) {
    throw FormatException('Product $key must be a string or null.');
  }
  return field;
}

double _parseNumber(Object? value, String field) {
  if (value is num) return value.toDouble();
  if (value is String) {
    final parsed = double.tryParse(value);
    if (parsed != null) return parsed;
  }
  throw FormatException('Product $field must be a number.');
}

DateTime? _parseDate(Object? value) {
  if (value == null || value == '') return null;
  if (value is! String) {
    throw const FormatException('Product date must be a string or null.');
  }
  final parsed = DateTime.tryParse(value);
  if (parsed == null) {
    throw const FormatException('Product date has an invalid format.');
  }
  return parsed;
}
