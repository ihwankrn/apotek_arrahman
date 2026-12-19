import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/features/sales/application/pos_controller.dart';
import 'package:apotek_desktop/features/sales/data/sale_repository.dart';
import 'package:apotek_desktop/features/sales/models/sale.dart';

void main() {
  test('PosController manages cart, totals, change, and payment validation',
      () async {
    final api = _api((request) async {
      return http.Response(
        jsonEncode({
          'data': [_productJson(stock: 3, sellingPrice: '7000.00')],
          'total': 1,
          'page': 1,
          'limit': 50,
        }),
        200,
      );
    });
    addTearDown(api.close);

    final controller = PosController(repository: SaleRepository(api));
    addTearDown(controller.dispose);

    await controller.fetchProducts(search: 'PARA');
    expect(controller.products.length, 1);

    final product = controller.products.single;
    expect(controller.addToCart(product), isNull);
    expect(controller.addToCart(product), isNull);
    expect(controller.cart.single.quantity, 2);
    expect(controller.totalAmount, 14000);

    // Cash validation
    controller.setPaidAmount(10000);
    expect(controller.isPaymentValid, isFalse);
    controller.setPaidAmount(20000);
    expect(controller.isPaymentValid, isTrue);
    expect(controller.changeAmount, 6000);

    // Non-cash exact match
    controller.setPaymentMethod(PaymentMethod.qris);
    expect(controller.effectivePaidAmount, 14000);
    expect(controller.changeAmount, 0);
    expect(controller.isPaymentValid, isTrue);

    // Stock limit check
    expect(controller.updateQuantity(product.id, 5), isNotNull);
    expect(controller.cart.single.quantity, 2);

    controller.removeFromCart(product.id);
    expect(controller.cart, isEmpty);
  });

  test('PosController prevents double submit and handles API errors', () async {
    final saleCompleter = Completer<http.Response>();
    var saleCalls = 0;
    final api = _api((request) async {
      if (request.url.path == '/api/v1/sales') {
        saleCalls++;
        return saleCompleter.future;
      }
      return http.Response(
        jsonEncode({
          'data': [_productJson(stock: 10, sellingPrice: '5000.00')],
          'total': 1,
          'page': 1,
          'limit': 50,
        }),
        200,
      );
    });
    addTearDown(api.close);

    final controller = PosController(repository: SaleRepository(api));
    addTearDown(controller.dispose);

    await controller.fetchProducts();
    controller.addToCart(controller.products.single);
    controller.setPaidAmount(5000);

    final first = controller.submitSale();
    final second = await controller.submitSale();
    expect(second, isNull);
    await Future<void>.delayed(Duration.zero);
    expect(saleCalls, 1);

    saleCompleter.complete(
      http.Response('{"message":"Insufficient stock"}', 400),
    );
    final result = await first;
    expect(result, isNull);
    expect(controller.submitError, 'Insufficient stock');
    expect(controller.isSubmitting, isFalse);
  });
}

ApiClient _api(Future<http.Response> Function(http.Request) handler) {
  return ApiClient(
    config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
    client: MockClient(handler),
  );
}

Map<String, Object?> _productJson({
  required int stock,
  required String sellingPrice,
}) =>
    {
      'id': 'prod-1',
      'category': {'id': 1, 'name': 'Obat Bebas', 'isActive': true},
      'supplier': null,
      'name': 'Paracetamol 500 mg',
      'productCode': 'PARA-500',
      'purchasePrice': '5000.00',
      'sellingPrice': sellingPrice,
      'minimumStock': 5,
      'stock': stock,
      'baseUnit': {'id': 1, 'name': 'Tablet', 'symbol': 'tab', 'isActive': true},
      'requiresPrescription': false,
      'isActive': true,
      'barcodes': [],
      'productUnits': [],
    };
