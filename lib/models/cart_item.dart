import 'product.dart';
import 'barber_service.dart';
import 'capster.dart';

enum ItemType { cafe, barber }

class CartItem {
  final String id; // unique ID untuk cart
  final ItemType type;
  
  // Untuk Cafe
  final Product? product;
  
  // Untuk Barber
  final BarberService? barberService;
  final Capster? capster;
  
  int quantity;
  String? notes;

  CartItem({
    required this.id,
    required this.type,
    this.product,
    this.barberService,
    this.capster,
    this.quantity = 1,
    this.notes,
  });

  // Nama item
  String get itemName {
    if (type == ItemType.cafe) {
      return product?.name ?? '';
    } else {
      return barberService?.serviceName ?? '';
    }
  }

  // Harga satuan
  double get unitPrice {
    if (type == ItemType.cafe) {
      return product?.harga ?? 0;
    } else {
      return barberService?.price ?? 0;
    }
  }

  // Total harga item ini
  double get subtotal => unitPrice * quantity;

  // Format subtotal
  String get formattedSubtotal {
    return 'Rp ${subtotal.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    )}';
  }

  // Format unit price
  String get formattedUnitPrice {
    return 'Rp ${unitPrice.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    )}';
  }

  // Increment quantity
  void increment() {
    if (type == ItemType.cafe) {
      // Check stock untuk cafe
      if (quantity < (product?.stock ?? 0)) {
        quantity++;
      }
    } else {
      // Barber bisa unlimited
      quantity++;
    }
  }

  // Decrement quantity
  void decrement() {
    if (quantity > 1) {
      quantity--;
    }
  }

  // Convert to JSON untuk API
  Map<String, dynamic> toJson() {
    return {
      'inventory_id': type == ItemType.cafe ? product?.id : barberService?.id,
      'item_name': itemName,
      'item_type': type == ItemType.cafe ? 'cafe' : 'barber',
      'quantity': quantity,
      'unit_price': unitPrice,
      'subtotal': subtotal,
      'notes': notes,
    };
  }
}