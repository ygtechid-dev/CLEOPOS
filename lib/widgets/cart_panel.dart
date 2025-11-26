import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

// ⚠️ IMPORTS YANG BENAR ⚠️
import '../config/theme.dart';
import '../providers/cart_provider.dart';
import '../providers/outlet_provider.dart';
import '../providers/service_type_provider.dart';
import '../models/cart_item.dart';
import '../models/product.dart'; // ✅ IMPORT DARI MODELS
import '../models/barber_service.dart'; // ✅ IMPORT DARI MODELS
import '../models/capster.dart'; // ✅ IMPORT DARI MODELS
import '../models/outlet.dart'; // ✅ IMPORT DARI MODELS
import '../models/transaction.dart';
import '../services/transaction_service.dart';
import '../widgets/scan_member_button.dart';
import '../services/printer_service.dart';

// ❌ HAPUS SEMUA CLASS DUMMY INI ❌
// class Capster {...}
// class Product {...}
// class BarberService {...}
// class Outlet {...}

// --- WHATSAPP SERVICE (Menggunakan Fonnte API) ---
class WhatsAppService {
  static const String _fontteApiKey = 'ScSuD6CbrZakniT79zut';
  static const String _fontteUrl = 'https://api.fonnte.com/send';

  static Future<bool> sendReceipt({
    required String phoneNumber,
    required Map<String, dynamic> transactionData,
  }) async {
    try {
      String formattedPhone = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');
      if (formattedPhone.startsWith('0')) {
        formattedPhone = '62${formattedPhone.substring(1)}';
      } else if (!formattedPhone.startsWith('62')) {
        formattedPhone = '62$formattedPhone';
      }

      final message = _buildReceiptMessage(transactionData);

      final response = await http.post(
        Uri.parse(_fontteUrl),
        headers: {
          'Authorization': _fontteApiKey,
        },
        body: {
          'target': formattedPhone,
          'message': message,
        },
      );

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        return result['status'] == true;
      }
      return false;
    } catch (e) {
      print('❌ WhatsApp send error: $e');
      return false;
    }
  }

  static int _calculatePointsForMessage(dynamic totalAmount, String membershipLevel) {
  final amount = totalAmount is int ? totalAmount : (totalAmount as num).toInt();
  const baseAmount = 10000;
  
  if (membershipLevel == 'Non-Member') {
    return (amount ~/ baseAmount);
  } else {
    return (amount ~/ baseAmount) * 2;
  }
}

  static String _buildReceiptMessage(Map<String, dynamic> data) {
    final buffer = StringBuffer();
    buffer.writeln('🧾 *STRUK PEMBAYARAN*');
    buffer.writeln('*CLEO BARBER & COFFEE*');
    buffer.writeln('━━━━━━━━━━━━━━━━━━━━');
    buffer.writeln('');
    buffer.writeln('No Trans: ${data['id']}');
    buffer.writeln('Tanggal: ${DateTime.now().toString().substring(0, 16)}');
    buffer.writeln('Outlet: ${data['cabang_name'] ?? data['outlet_id']}');
    buffer.writeln('Service: ${data['service_type']}');
    
    if (data['service_type'] == 'Cafe') {
      buffer.writeln('Tipe Order: ${data['metode_serving'] ?? '-'}');
      buffer.writeln('No. Meja: ${data['no_meja'] ?? '-'}');
    }

    if (data['capster_name'] != null) {
      buffer.writeln('Capster: ${data['capster_name']}');
    }
    
    buffer.writeln('');
    buffer.writeln('*ITEMS:*');
    
    final items = data['transaction_items'] ?? [];
    for (var item in items) {
      buffer.writeln('${item['quantity']}x ${item['item_name']}');
      buffer.writeln('   ${_formatPrice(item['subtotal'])}');
    }
    
    buffer.writeln('');
    buffer.writeln('━━━━━━━━━━━━━━━━━━━━');
    buffer.writeln('Subtotal: ${data['subtotal'] != null ? _formatPrice(data['subtotal']) : '0'}');
    
    if ((data['discount_amount'] ?? 0) > 0) {
      buffer.writeln('Discount: -${_formatPrice(data['discount_amount'])}');
    }
    
    buffer.writeln('*TOTAL: ${_formatPrice(data['total_amount'])}*');
    buffer.writeln('');
    buffer.writeln('Payment: ${data['metode_bayar']}');

    final membershipLevel = data['user_membership_level'] ?? 'Non-Member';
  final totalAmount = data['total_amount'] ?? 0;
  final pointsEarned = _calculatePointsForMessage(totalAmount, membershipLevel);
  
  if (pointsEarned > 0) {
    buffer.writeln('');
    buffer.writeln('━━━━━━━━━━━━━━━━━━━━');
    buffer.writeln('⭐ *+$pointsEarned POIN*');
    buffer.writeln('Membership: $membershipLevel');
  }
 
    buffer.writeln('');
    buffer.writeln('Terima kasih atas kunjungan Anda! 🙏');

    return buffer.toString();
  }

  static String _formatPrice(dynamic price) {
    final amount = price is int ? price : (price as num).toInt();
    return 'Rp ${amount.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    )}';
  }
}

class CartPanel extends StatelessWidget {
  const CartPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(-2, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildCartHeader(context),
          Expanded(child: _buildCartItems()),
          const CartSummary(),
        ],
      ),
    );
  }

  Widget _buildCartHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.shopping_cart, size: 24),
              const SizedBox(width: 12),
              Text('Cart', style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              Consumer<CartProvider>(
                builder: (context, cart, _) {
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${cart.itemCount} items',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          const ScanMemberButton(),
        ],
      ),
    );
  }

  Widget _buildCartItems() {
    return Consumer<CartProvider>(
      builder: (context, cart, _) {
        if (cart.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.shopping_cart_outlined,
                    size: 80, color: Colors.grey.shade300),
                const SizedBox(height: 16),
                Text('Cart is empty',
                    style:
                        TextStyle(fontSize: 14, color: Colors.grey.shade600)),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: cart.items.length,
          itemBuilder: (context, index) {
            final item = cart.items[index];
            return CartItemWidget(item: item);
          },
        );
      },
    );
  }
}

class CartItemWidget extends StatelessWidget {
  final CartItem item;
  const CartItemWidget({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(
          children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.itemName,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14)),
                    if (item.type == ItemType.barber && item.capster != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text('Capster: ${item.capster!.name}',
                            style: const TextStyle(
                                fontSize: 12, color: AppTheme.textSecondary)),
                      )
                  ]),
            ),
            IconButton(
                icon: const Icon(Icons.delete_outline, size: 20),
                color: AppTheme.errorColor,
                onPressed: () =>
                    context.read<CartProvider>().removeItem(item.id)),
          ],
        ),
        const SizedBox(height: 12),
        Row(children: [
          Container(
              decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8)),
              child: Row(children: [
                IconButton(
                    icon: const Icon(Icons.remove, size: 18),
                    onPressed: () =>
                        context.read<CartProvider>().decrementQuantity(item.id),
                    padding: const EdgeInsets.all(4),
                    constraints:
                        const BoxConstraints(minWidth: 32, minHeight: 32)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text('${item.quantity}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 14)),
                ),
                IconButton(
                    icon: const Icon(Icons.add, size: 18),
                    onPressed: () =>
                        context.read<CartProvider>().incrementQuantity(item.id),
                    padding: const EdgeInsets.all(4),
                    constraints:
                        const BoxConstraints(minWidth: 32, minHeight: 32)),
              ])),
          const Spacer(),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(item.formattedUnitPrice,
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.textSecondary)),
            Text(item.formattedSubtotal,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppTheme.primaryColor))
          ])
        ])
      ]),
    );
  }
}

class CartSummary extends StatelessWidget {
  const CartSummary({super.key});

  void _showCheckoutDialog(BuildContext context) {
    showDialog(
        context: context,
        builder: (context) => const CheckoutDialog(),
        barrierDismissible: false);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CartProvider>(builder: (context, cart, _) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: AppTheme.backgroundColor,
            border:
                Border(top: BorderSide(color: Colors.grey.shade300, width: 2))),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Subtotal', style: TextStyle(fontSize: 14)),
            Text(cart.formattedSubtotal,
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600))
          ]),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Discount (${cart.discountPercentage.toStringAsFixed(0)}%)',
                style: const TextStyle(fontSize: 14)),
            Text('- ${cart.formattedDiscount}',
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.errorColor))
          ]),
          const Divider(height: 24),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('TOTAL',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text(cart.formattedTotal,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor))
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
                child: OutlinedButton(
                    onPressed: cart.isEmpty
                        ? null
                        : () {
                            cart.clearCart();
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Cart cleared'),
                                    duration: Duration(seconds: 1)));
                          },
                    style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: const BorderSide(color: AppTheme.errorColor)),
                    child: const Text('Clear',
                        style: TextStyle(color: AppTheme.errorColor)))),
            const SizedBox(width: 12),
            Expanded(
                flex: 2,
                child: ElevatedButton(
                    onPressed: cart.isEmpty
                        ? null
                        : () => _showCheckoutDialog(context),
                    style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16)),
                    child: const Text('Checkout',
                        style: TextStyle(fontSize: 14))))
          ])
        ]),
      );
    });
  }
}

class CheckoutDialog extends StatefulWidget {
  const CheckoutDialog({super.key});

  @override
  State<CheckoutDialog> createState() => _CheckoutDialogState();
}

class _CheckoutDialogState extends State<CheckoutDialog> {
  String _paymentMethod = 'Cash';
  bool _isProcessing = false;
  
  final TextEditingController _tableNumberController = TextEditingController();
  String _metodeServing = 'Dine In';

  @override
  void dispose() {
    _tableNumberController.dispose();
    super.dispose();
  }

// Di dalam _CheckoutDialogState class, method _processCheckout()

Future<void> _processCheckout() async {
  setState(() => _isProcessing = true);
  
  final navigator = Navigator.of(context, rootNavigator: true);
  final rootContext = navigator.context;
  final scaffoldMessenger = ScaffoldMessenger.of(rootContext);
  
  final cart = context.read<CartProvider>();
  final outlet = context.read<OutletProvider>().selectedOutlet;
  final serviceType = context.read<ServiceTypeProvider>().selectedTypeString;
  
  try {
    if (outlet == null) throw Exception('No outlet selected');
    
    if (serviceType == 'Cafe' && _metodeServing == 'Dine In' && _tableNumberController.text.trim().isEmpty) {
      throw Exception('Nomor Meja wajib diisi untuk tipe Dine In.');
    }
    
    int? capsterId;
    if (serviceType == 'Barber') {
      final barberItem = cart.items.firstWhere(
        (item) => item.type == ItemType.barber,
        orElse: () => cart.items.first,
      );
      capsterId = barberItem.capster?.id;
    }

    print('🔍 DEBUG CART ITEMS:');
    for (var item in cart.items) {
      print('  Item: ${item.itemName}');
      print('  Type: ${item.type}');
      print('  Quantity: ${item.quantity}');
      print('  Product: ${item.product}');
      print('  BarberService: ${item.barberService}');
    }

    // 🆕 DEBUG MEMBER DATA
    print('🔍 DEBUG MEMBER DATA:');
    print('  QR Code: ${cart.scannedQrCode}');
    print('  Member Name: ${cart.memberName}');
    print('  Membership: ${cart.membershipLevel}');

    final items = <TransactionItemRequest>[];
    print('🔍 Building items for transaction...');

    for (var item in cart.items) {
      print('  Processing: ${item.itemName} (${item.type})');
      
      try {
        int inventoryId;
        
        if (item.type == ItemType.cafe) {
          if (item.product == null) {
            print('    ❌ CAFE - Product is NULL, skipping');
            continue;
          }
          inventoryId = item.product!.id;
          print('    ✅ CAFE - Product ID: $inventoryId');
        } else {
          if (item.barberService == null) {
            print('    ❌ BARBER - BarberService is NULL, skipping');
            continue;
          }
          inventoryId = item.barberService!.id;
          print('    ✅ BARBER - Service ID: $inventoryId');
        }
        
        items.add(TransactionItemRequest(
          inventoryId: inventoryId,
          quantity: item.quantity,
        ));
        
      } catch (e, stack) {
        print('    ❌ Exception: $e');
        print('    Stack: $stack');
        continue;
      }
    }

    print('✅ Total items built: ${items.length}');

    if (items.isEmpty) {
      throw Exception('No valid items to checkout');
    }

    final String finalNoMeja = serviceType == 'Cafe' && _metodeServing == 'Dine In'
        ? _tableNumberController.text.trim()
        : 'N/A';
    
    final String finalMetodeServing = serviceType == 'Cafe' 
        ? _metodeServing 
        : 'N/A';
    
    final transaction = Transaction(
      userQrCode: cart.scannedQrCode, // 🆕 KIRIM QR CODE
      outletId: outlet.id,
      serviceType: serviceType,
      capsterId: capsterId,
      metodeBayar: _paymentMethod,
      subtotal: cart.subtotal,
      discountPercentage: cart.discountPercentage,
      discountAmount: cart.discountAmount,
      totalAmount: cart.total,
      statusBayar: _paymentMethod != 'Cash',
      items: items,
      metodeServing: finalMetodeServing,
      noMeja: finalNoMeja,
    );

    print('🚀 Sending transaction with QR Code: ${cart.scannedQrCode}');
    final response = await TransactionService.createTransaction(transaction);
    print('📥 Response received: ${response != null}');

    if (response != null && response['success'] == true) {
      print('✅ Transaction successful!');
      
      final transactionData = response['data'] as Map<String, dynamic>;
      
      transactionData['service_type'] = serviceType;
      transactionData['metode_serving'] = finalMetodeServing;
      transactionData['no_meja'] = finalNoMeja;
      
      print('🔍 Building transaction_items...');
      final List<Map<String, dynamic>> safeItems = [];
      
      for (int i = 0; i < cart.items.length; i++) {
        try {
          final item = cart.items[i];
          print('  Item $i: Checking ${item.itemName}...');
          
          final qty = item.quantity ?? 1;
          print('    - Quantity: $qty');
          
          final name = item.itemName ?? 'Unknown';
          print('    - Name: $name');
          
          double unitPrice = 0;
          try {
            final formatted = item.formattedUnitPrice ?? 'Rp 0';
            print('    - Formatted: $formatted');
            final cleanPrice = formatted.replaceAll(RegExp(r'[^0-9]'), '');
            unitPrice = double.tryParse(cleanPrice) ?? 0;
            print('    - Price parsed: $unitPrice');
          } catch (priceError) {
            print('    ⚠️ Price error: $priceError');
            unitPrice = 0;
          }
          
          final subtotal = unitPrice * qty;
          print('    - Subtotal: $subtotal');
          
          final itemType = item.type == ItemType.cafe ? 'Cafe' : 'Barber';
          print('    - Type: $itemType');
          
          safeItems.add({
            'quantity': qty,
            'item_name': name,
            'unit_price': unitPrice,
            'subtotal': subtotal,
            'item_type': itemType,
          });
          
          print('    ✅ Item added successfully');
          
        } catch (itemError, itemStack) {
          print('    ❌ Error with item $i: $itemError');
          print('    Stack: $itemStack');
          continue;
        }
      }
      
      transactionData['transaction_items'] = safeItems;
      print('✅ Total items built: ${safeItems.length}');

      cart.clearCart();
      navigator.pop();
      await Future.delayed(const Duration(milliseconds: 300));
      
      if (rootContext.mounted) {
        showDialog(
          context: rootContext,
          barrierDismissible: false,
          builder: (dialogContext) => _buildSuccessDialog(dialogContext, transactionData),
        );
      }
    } else {
      throw Exception('Transaction failed: ${response?['message'] ?? 'Unknown API error'}');
    }
  } catch (e, stackTrace) {
    print('❌❌❌ FULL ERROR ❌❌❌');
    print('Error: $e');
    print('Stack trace:');
    print(stackTrace);
    print('❌❌❌❌❌❌❌❌❌❌❌❌');
    
    scaffoldMessenger.showSnackBar(
      SnackBar(
        content: Text('Checkout failed: $e'),
        backgroundColor: AppTheme.errorColor,
        duration: const Duration(seconds: 10),
      ),
    );
  } finally {
    if (mounted) setState(() => _isProcessing = false);
  }
}

int _calculatePoints(dynamic totalAmount, String membershipLevel) {
  final amount = totalAmount is int ? totalAmount : (totalAmount as num).toInt();
  const baseAmount = 10000; // Rp 10,000
  
  if (membershipLevel == 'Non-Member') {
    return (amount ~/ baseAmount); // 1 point per Rp 10,000
  } else {
    return (amount ~/ baseAmount) * 2; // 2 points per Rp 10,000
  }
}


  Widget _buildSuccessDialog(BuildContext context, Map<String, dynamic> data) {
    // 🟢 Logika penentuan printer
    final List<String> printersToCall = [];
    final String serviceType = data['service_type'] ?? 'Barber';
    
    // ✅ UPDATE LOGIC - Support 3 printer
    // Kasir: ALWAYS print (untuk semua transaksi)
    printersToCall.add('kasir');
    
    // Cafe: print ke kasir + dapur
    if (serviceType == 'Cafe') {
      printersToCall.add('dapur');
    }
    
    // Barber: print ke kasir + bar
    if (serviceType == 'Barber') {
      printersToCall.add('bar');
    }

 final membershipLevel = data['user_membership_level'] ?? 'Non-Member';
  final totalAmount = data['total_amount'] ?? 0;
  final pointsEarned = _calculatePoints(totalAmount, membershipLevel);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_circle, color: Colors.green, size: 60),
          const SizedBox(height: 12),
          const Text('Transaction Success!',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(
            'Total: ${WhatsAppService._formatPrice(data['total_amount'])}',
            style: const TextStyle(
                fontSize: 18, color: Colors.green, fontWeight: FontWeight.bold),
          ),
          if (pointsEarned > 0) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.shade200),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.stars, color: Colors.amber, size: 20),
                const SizedBox(width: 8),
                Text(
                  '+$pointsEarned Points Earned!',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.amber,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Membership: $membershipLevel',
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],

          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                icon: const Icon(Icons.print),
                label: Text('Print (${printersToCall.join(' & ').toUpperCase()})'),
                onPressed: () async {
                  await PrinterService.printReceipt(
                      context: context,
                      transactionData: data,
                      printerTypes: printersToCall
                  );
                      
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text('Struk dikirim ke printer: ${printersToCall.join(', ')}'),
                          duration: const Duration(seconds: 2)));
                },
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                icon: const FaIcon(FontAwesomeIcons.whatsapp,
                    color: Colors.white, size: 18),
                label: const Text('Kirim WA'),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                onPressed: () async {
                  if (context.mounted) {
                    showWhatsAppInputDialog(context, data);
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
            ),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final serviceType = context.watch<ServiceTypeProvider>().selectedTypeString;
    final isCafe = serviceType == 'Cafe';

    return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
            width: 400,
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('Checkout', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 24),
              
              if (isCafe) ...[
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Tipe Pesanan',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                ),
                Row(
                  children: [
                    Expanded(
                      child: RadioListTile<String>(
                        title: const Text('Dine In'),
                        value: 'Dine In',
                        groupValue: _metodeServing,
                        onChanged: (value) => setState(() {
                            _metodeServing = value!;
                            if (value == 'Takeaway') {
                                _tableNumberController.clear();
                            }
                        }),
                        contentPadding: EdgeInsets.zero,
                        activeColor: AppTheme.primaryColor,
                      ),
                    ),
                    Expanded(
                      child: RadioListTile<String>(
                        title: const Text('Takeaway'),
                        value: 'Takeaway',
                        groupValue: _metodeServing,
                        onChanged: (value) => setState(() => _metodeServing = value!),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 0),
                        visualDensity: VisualDensity.compact,
                        dense: true,
                        activeColor: AppTheme.primaryColor,
                      ),
                    ),
                  ],
                ),
                if (_metodeServing == 'Dine In') ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: _tableNumberController,
                    keyboardType: TextInputType.text,
                    decoration: const InputDecoration(
                      labelText: 'Nomor Meja',
                      hintText: 'Cth: A05',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
                const Divider(height: 30),
              ],

              const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Metode Pembayaran',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.bold))),
              const SizedBox(height: 12),
              ...['Cash', 'Debit Card', 'Credit Card', 'E-Wallet']
                  .map((method) => RadioListTile<String>(
                        title: Text(method),
                        value: method,
                        groupValue: _paymentMethod,
                        onChanged: (value) =>
                            setState(() => _paymentMethod = value!),
                        activeColor: AppTheme.primaryColor,
                      )),
              const SizedBox(height: 24),
              Consumer<CartProvider>(
                  builder: (context, cart, _) => Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                          color: AppTheme.backgroundColor,
                          borderRadius: BorderRadius.circular(12)),
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Total yang Harus Dibayar',
                                style: TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.bold)),
                            Text(cart.formattedTotal,
                                style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.primaryColor))
                          ]))),
              const SizedBox(height: 24),
              Row(children: [
                Expanded(
                    child: OutlinedButton(
                        onPressed: _isProcessing
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: const Text('Batal'))),
                const SizedBox(width: 12),
                Expanded(
                    child: ElevatedButton(
                        onPressed:
                            _isProcessing ? null : () => _processCheckout(),
                        child: _isProcessing
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor:
                                        AlwaysStoppedAnimation(Colors.white)))
                            : const Text('Konfirmasi Pembayaran')))
              ])
            ])));
  }
}




void showWhatsAppInputDialog(
    BuildContext context, Map<String, dynamic> transactionData) {
  final controller = TextEditingController();
  
  showDialog(
    context: context,
    builder: (dialogContext) {
      bool isLoading = false;

      return StatefulBuilder(
        builder: (BuildContext statefulContext, StateSetter setState) {
          return AlertDialog(
            title: const Text('Kirim Struk ke WhatsApp'),
            content: TextField(
              controller: controller,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Nomor WA',
                hintText: '8xx...',
                prefixText: '+62',
              ),
            ),
            actions: [
              TextButton(
                onPressed: isLoading ? null : () => Navigator.pop(dialogContext),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                onPressed: isLoading ? null : () async {
                  final phone = controller.text.trim();
                  if (phone.isEmpty) return;

                  setState(() => isLoading = true);
                  
                  final success = await WhatsAppService.sendReceipt(
                    phoneNumber: phone,
                    transactionData: transactionData,
                  );
                  
                  Navigator.pop(dialogContext);
                  
                  final rootNavigator = Navigator.of(context, rootNavigator: true);
                  if (rootNavigator.canPop()) {
                    rootNavigator.pop();
                  }
                  
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(success
                            ? '✅ Struk berhasil dikirim ke WA.'
                            : '❌ Gagal kirim WA. Cek log atau Fonnte API Key.'),
                        backgroundColor: success ? Colors.green : AppTheme.errorColor,
                      ),
                    );
                  }
                },
                child: isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      )
                    : const Text('Kirim'),
              ),
            ],
          );
        },
      );
    },
  );
}