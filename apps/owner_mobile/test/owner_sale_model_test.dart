import 'package:apotek_owner_mobile/features/monitoring/models/monitoring_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses sales API Decimal fields serialized as numeric strings', () {
    final sale = OwnerSale.fromJson({
      'id': 'sale-id',
      'invoiceNumber': 'INV-TEST',
      'totalAmount': '25000',
      'paidAmount': '30000',
      'changeAmount': '5000',
      'paymentMethod': 'CASH',
      'status': 'COMPLETED',
      'customerName': null,
      'notes': null,
      'createdAt': '2026-12-10T12:00:00.000Z',
      'user': {
        'id': 'owner-id',
        'username': 'owner',
        'fullName': 'Owner',
      },
      'items': [
        {
          'id': 'item-id',
          'productName': 'Test medicine',
          'productCode': 'MED-1',
          'quantity': 2,
          'sellingPrice': '12500',
          'subtotal': '25000',
        },
      ],
    });

    expect(sale.totalAmount, 25000);
    expect(sale.paidAmount, 30000);
    expect(sale.changeAmount, 5000);
    expect(sale.customerName, isNull);
    expect(sale.items.single.quantity, 2);
    expect(sale.items.single.sellingPrice, 12500);
    expect(sale.items.single.subtotal, 25000);
  });

  test('rejects null or malformed required amount fields', () {
    final json = <String, dynamic>{
      'id': 'sale-id',
      'invoiceNumber': 'INV-TEST',
      'totalAmount': null,
      'paidAmount': '30000',
      'changeAmount': '5000',
      'paymentMethod': 'CASH',
      'status': 'COMPLETED',
      'createdAt': '2026-12-10T12:00:00.000Z',
      'user': null,
      'items': [],
    };

    expect(
      () => OwnerSale.fromJson(json),
      throwsA(isA<FormatException>()),
    );

    json['totalAmount'] = 'not-a-number';
    expect(
      () => OwnerSale.fromJson(json),
      throwsA(isA<FormatException>()),
    );
  });
}
