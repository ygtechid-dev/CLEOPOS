import 'package:flutter/material.dart';
import '../models/cart_item.dart';
import '../models/product.dart';
import '../models/barber_service.dart';
import '../models/capster.dart';

class CartProvider with ChangeNotifier {
  final List<CartItem> _items = [];
  double _discountPercentage = 0;
  
  // 🆕 MEMBER DATA
  String? _scannedQrCode;
  String? _memberName;
  String? _membershipLevel;

  // Getters
  List<CartItem> get items => _items;
  int get itemCount => _items.length;
  bool get isEmpty => _items.isEmpty;
  double get discountPercentage => _discountPercentage;
  
  // 🆕 MEMBER GETTERS
  String? get scannedQrCode => _scannedQrCode;
  String? get memberName => _memberName;
  String? get membershipLevel => _membershipLevel;
  bool get hasMember => _scannedQrCode != null;

  // Calculate subtotal
  double get subtotal {
    return _items.fold(0, (sum, item) => sum + item.subtotal);
  }

  // Calculate discount amount
  double get discountAmount {
    return subtotal * (_discountPercentage / 100);
  }

  // Calculate total
  double get total {
    return subtotal - discountAmount;
  }

  // Format currency
  String _formatCurrency(double amount) {
    return 'Rp ${amount.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    )}';
  }

  String get formattedSubtotal => _formatCurrency(subtotal);
  String get formattedDiscount => _formatCurrency(discountAmount);
  String get formattedTotal => _formatCurrency(total);

  // Add cafe product to cart
  void addCafeProduct(Product product, {int quantity = 1}) {
    final existingIndex = _items.indexWhere(
      (item) => item.type == ItemType.cafe && item.product?.id == product.id,
    );

    if (existingIndex >= 0) {
      _items[existingIndex].quantity += quantity;
    } else {
      _items.add(CartItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        type: ItemType.cafe,
        product: product,
        quantity: quantity,
      ));
    }

    notifyListeners();
  }

  // Add barber service to cart
  void addBarberService(
    BarberService service,
    Capster capster, {
    int quantity = 1,
  }) {
    _items.add(CartItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: ItemType.barber,
      barberService: service,
      capster: capster,
      quantity: quantity,
    ));

    notifyListeners();
  }

  // Remove item from cart
  void removeItem(String itemId) {
    _items.removeWhere((item) => item.id == itemId);
    notifyListeners();
  }

  // Update quantity
  void updateQuantity(String itemId, int quantity) {
    final index = _items.indexWhere((item) => item.id == itemId);
    if (index >= 0) {
      if (quantity > 0) {
        _items[index].quantity = quantity;
      } else {
        _items.removeAt(index);
      }
      notifyListeners();
    }
  }

  // Increment quantity
  void incrementQuantity(String itemId) {
    final index = _items.indexWhere((item) => item.id == itemId);
    if (index >= 0) {
      _items[index].increment();
      notifyListeners();
    }
  }

  // Decrement quantity
  void decrementQuantity(String itemId) {
    final index = _items.indexWhere((item) => item.id == itemId);
    if (index >= 0) {
      if (_items[index].quantity > 1) {
        _items[index].decrement();
      } else {
        _items.removeAt(index);
      }
      notifyListeners();
    }
  }

  // Set discount
  void setDiscount(double percentage) {
    _discountPercentage = percentage.clamp(0, 100);
    notifyListeners();
  }

  // 🆕 SET MEMBER DATA (dipanggil dari ScanMemberButton)
  void setMemberData({
    required String qrCode,
    required String name,
    required String membershipLevel,
  }) {
    _scannedQrCode = qrCode;
    _memberName = name;
    _membershipLevel = membershipLevel;
    notifyListeners();
  }

  // 🆕 CLEAR MEMBER DATA
  void clearMemberData() {
    _scannedQrCode = null;
    _memberName = null;
    _membershipLevel = null;
    _discountPercentage = 0;
    notifyListeners();
  }

  // Clear cart
  void clearCart() {
    _items.clear();
    _discountPercentage = 0;
    // 🆕 JUGA CLEAR MEMBER DATA
    _scannedQrCode = null;
    _memberName = null;
    _membershipLevel = null;
    notifyListeners();
  }

  // Add notes to item
  void addNotes(String itemId, String notes) {
    final index = _items.indexWhere((item) => item.id == itemId);
    if (index >= 0) {
      _items[index].notes = notes;
      notifyListeners();
    }
  }

  // Get total items quantity
  int get totalQuantity {
    return _items.fold(0, (sum, item) => sum + item.quantity);
  }
}