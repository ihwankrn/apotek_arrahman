import 'package:flutter/foundation.dart';

import '../../../core/networking/api_exception.dart';
import '../../products/models/product.dart';
import '../data/sale_repository.dart';
import '../models/sale.dart';

class PosCartItem {
  PosCartItem({
    required this.product,
    required this.quantity,
  });

  final Product product;
  int quantity;

  double get subtotal => product.sellingPrice * quantity;
}

class PosController extends ChangeNotifier {
  PosController({required SaleRepository repository})
      : _repository = repository;

  final SaleRepository _repository;

  List<Product> _products = [];
  String _searchQuery = '';
  bool _isLoadingProducts = false;
  String? _productsError;

  final List<PosCartItem> _cart = [];
  PaymentMethod _paymentMethod = PaymentMethod.cash;
  double _paidAmount = 0;

  bool _isSubmitting = false;
  String? _submitError;
  Sale? _lastCompletedSale;

  List<Product> get products => List.unmodifiable(_products);
  String get searchQuery => _searchQuery;
  bool get isLoadingProducts => _isLoadingProducts;
  String? get productsError => _productsError;

  List<PosCartItem> get cart => List.unmodifiable(_cart);
  PaymentMethod get paymentMethod => _paymentMethod;
  double get paidAmount => _paidAmount;

  bool get isSubmitting => _isSubmitting;
  String? get submitError => _submitError;
  Sale? get lastCompletedSale => _lastCompletedSale;

  double get totalAmount =>
      _cart.fold<double>(0, (sum, item) => sum + item.subtotal);

  double get effectivePaidAmount =>
      _paymentMethod == PaymentMethod.cash ? _paidAmount : totalAmount;

  double get changeAmount {
    if (_paymentMethod != PaymentMethod.cash) return 0;
    final diff = _paidAmount - totalAmount;
    return diff > 0 ? diff : 0;
  }

  bool get isPaymentValid {
    if (_cart.isEmpty) return false;
    if (_paymentMethod == PaymentMethod.cash) {
      return _paidAmount >= totalAmount;
    }
    return true;
  }

  bool get canSubmit => !_isSubmitting && isPaymentValid;

  Future<void> fetchProducts({String? search}) async {
    if (search != null) {
      _searchQuery = search;
    }
    _isLoadingProducts = true;
    _productsError = null;
    notifyListeners();
    try {
      _products = await _repository.fetchActiveProducts(search: _searchQuery);
    } on ApiException catch (error) {
      _productsError = error.message;
    } finally {
      _isLoadingProducts = false;
      notifyListeners();
    }
  }

  String? addToCart(Product product) {
    _submitError = null;
    if (!product.isActive) {
      const msg = 'Produk tidak aktif dan tidak dapat dijual.';
      _submitError = msg;
      notifyListeners();
      return msg;
    }
    if (product.stock <= 0) {
      final msg = 'Stok ${product.name} habis.';
      _submitError = msg;
      notifyListeners();
      return msg;
    }

    final existingIndex =
        _cart.indexWhere((item) => item.product.id == product.id);
    if (existingIndex >= 0) {
      final currentQty = _cart[existingIndex].quantity;
      if (currentQty + 1 > product.stock) {
        final msg = 'Stok ${product.name} hanya tersisa ${product.stock}.';
        _submitError = msg;
        notifyListeners();
        return msg;
      }
      _cart[existingIndex].quantity += 1;
    } else {
      _cart.add(PosCartItem(product: product, quantity: 1));
    }
    notifyListeners();
    return null;
  }

  String? updateQuantity(String productId, int quantity) {
    _submitError = null;
    final index = _cart.indexWhere((item) => item.product.id == productId);
    if (index < 0) return null;

    if (quantity <= 0) {
      _cart.removeAt(index);
      notifyListeners();
      return null;
    }

    final product = _cart[index].product;
    if (quantity > product.stock) {
      final msg = 'Stok ${product.name} hanya tersisa ${product.stock}.';
      _submitError = msg;
      notifyListeners();
      return msg;
    }

    _cart[index].quantity = quantity;
    notifyListeners();
    return null;
  }

  void removeFromCart(String productId) {
    _submitError = null;
    _cart.removeWhere((item) => item.product.id == productId);
    notifyListeners();
  }

  void clearCart() {
    _submitError = null;
    _cart.clear();
    _paidAmount = 0;
    notifyListeners();
  }

  void setPaymentMethod(PaymentMethod method) {
    _submitError = null;
    _paymentMethod = method;
    notifyListeners();
  }

  void setPaidAmount(double amount) {
    _submitError = null;
    _paidAmount = amount < 0 ? 0 : amount;
    notifyListeners();
  }

  Future<Sale?> submitSale({
    String? customerName,
    String? notes,
  }) async {
    if (_isSubmitting) return null;
    if (!isPaymentValid) {
      _submitError = _cart.isEmpty
          ? 'Keranjang masih kosong.'
          : 'Jumlah uang diterima kurang dari total belanja.';
      notifyListeners();
      return null;
    }

    _isSubmitting = true;
    _submitError = null;
    notifyListeners();

    try {
      final sale = await _repository.createSale(
        paymentMethod: _paymentMethod,
        paidAmount: effectivePaidAmount,
        customerName: customerName,
        notes: notes,
        items: _cart
            .map(
              (item) => {
                'productId': item.product.id,
                'quantity': item.quantity,
              },
            )
            .toList(growable: false),
      );
      _lastCompletedSale = sale;
      _cart.clear();
      _paidAmount = 0;
      await fetchProducts(search: _searchQuery);
      return sale;
    } on ApiException catch (error) {
      _submitError = error.message;
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
