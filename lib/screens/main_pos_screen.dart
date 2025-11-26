import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/outlet_provider.dart';
import '../providers/service_type_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/product_provider.dart';
import '../providers/barber_provider.dart';
import '../providers/draft_provider.dart';
import '../providers/cashier_provider.dart'; // ✅ TAMBAH
import '../models/cart_item.dart';
import '../widgets/product_grid.dart';
import '../widgets/barber_service_grid.dart';
import '../widgets/cart_panel.dart';
import '../widgets/outlet_selector.dart';
import '../widgets/draft_list_dialog.dart';
import '../widgets/open_cashier_dialog.dart'; // ✅ TAMBAH
import '../widgets/close_cashier_dialog.dart'; // ✅ TAMBAH
import '../screens/printer_setting_screen.dart';
import '../screens/report_screen.dart';

// 🎨 ELEGANT COLOR SCHEME - Navy Blue & Silver
const Color primaryColor = Color(0xFF1E3A8A);
const Color primaryLight = Color(0xFF3B82F6);
const Color primaryDark = Color(0xFF1E293B);
const Color accentColor = Color(0xFF64748B);
const Color surfaceColor = Color(0xFFFFFFFF);
const Color backgroundColor = Color(0xFFF8FAFC);
const Color textPrimary = Color(0xFF0F172A);
const Color textSecondary = Color(0xFF475569);
const Color textTertiary = Color(0xFF94A3B8);
const Color borderColor = Color(0xFFE2E8F0);
const Color successColor = Color(0xFF059669);
const Color errorColor = Color(0xFFDC2626);
const Color warningColor = Color(0xFFF59E0B); // ✅ TAMBAH

class MainPOSScreen extends StatefulWidget {
  const MainPOSScreen({super.key});

  @override
  State<MainPOSScreen> createState() => _MainPOSScreenState();
}

class _MainPOSScreenState extends State<MainPOSScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeData();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initializeData() async {
    // ✅ Load cashier session dari local storage
    await context.read<CashierProvider>().loadSession();
    
    final cashierProvider = context.read<CashierProvider>();
    final outletProvider = context.read<OutletProvider>();
    
    await outletProvider.loadOutlets();
    
    // ✅ Jika ada active session, load outlet dari session (no popup)
    if (cashierProvider.hasActiveSession) {
      final session = cashierProvider.currentSession!;
      final outlet = outletProvider.outlets.firstWhere(
        (o) => o.id == session.outletId,
        orElse: () => outletProvider.outlets.first,
      );
      outletProvider.selectOutlet(outlet);
      _loadDrafts();
    } 
    // ✅ Jika ga ada session, wajib pilih outlet dulu (baru bisa open cashier)
    else if (!outletProvider.hasSelectedOutlet && mounted) {
      _showOutletSelector();
    } else {
      _loadDrafts();
    }
  }

  // ✅ TAMBAH METHOD INI
  void _loadDrafts() {
    final outlet = context.read<OutletProvider>().selectedOutlet;
    if (outlet != null) {
      context.read<DraftProvider>().loadDrafts(outletId: outlet.id);
    }
  }

  void _showOutletSelector() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const OutletSelectorDialog(),
    ).then((_) {
      _loadDrafts(); // ✅ TAMBAH
    });
  }

  void _onSearchChanged(String query) {
    final serviceType = context.read<ServiceTypeProvider>();
    if (serviceType.isCafe) {
      context.read<ProductProvider>().searchProducts(query);
    }
  }

  // ✅ TAMBAH METHOD INI - OPEN CASHIER
  Future<void> _showOpenCashier() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const OpenCashierDialog(),
    );

    if (result == true && mounted) {
      setState(() {}); // Refresh UI
    }
  }

  // ✅ TAMBAH METHOD INI - CLOSE CASHIER  
  Future<void> _showCloseCashier() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const CloseCashierDialog(),
    );

    if (result == true && mounted) {
      // ✅ Clear outlet selection setelah close
      context.read<OutletProvider>().clearSelection();
      
      // ✅ Force pilih outlet lagi untuk session berikutnya
      _showOutletSelector();
    }
  }

  // ✅ TAMBAH METHOD INI - SHOW DRAFT LIST
  void _showDraftList() {
    showDialog(
      context: context,
      builder: (context) => DraftListDialog(
        onDraftSelected: _loadDraftToCart,
      ),
    );
  }

  // ✅ TAMBAH METHOD INI - LOAD DRAFT TO CART
  Future<void> _loadDraftToCart(DraftTransaction draft) async {
    final cart = context.read<CartProvider>();
    final serviceType = context.read<ServiceTypeProvider>();
    final productProvider = context.read<ProductProvider>();
    final barberProvider = context.read<BarberProvider>();
    
    try {
      cart.clearCart();
      
      if (draft.serviceType == 'Cafe') {
        serviceType.selectCafe();
        await productProvider.loadProducts();
      } else {
        serviceType.selectBarber();
        await barberProvider.loadServices();
      }
      
      // ✅ CARA AMAN - Pakai products/services yang ada
      for (var item in draft.items) {
        if (item.itemType == 'cafe') {
          // Cari product by ID
          try {
            final product = productProvider.products.firstWhere(
              (p) => p.id == item.inventoryId,
            );
            cart.addCafeProduct(product, quantity: item.quantity);
          } catch (e) {
            print('⚠️ Product ${item.itemName} not found, skipping');
          }
        } else {
          // Cari service by ID
          try {
            final service = barberProvider.services.firstWhere(
              (s) => s.id == item.inventoryId,
            );
            
            // Cari capster
            final capster = barberProvider.capsters.isNotEmpty
                ? (draft.capsterId != null 
                    ? barberProvider.capsters.firstWhere(
                        (c) => c.id == draft.capsterId,
                        orElse: () => barberProvider.capsters.first,
                      )
                    : barberProvider.capsters.first)
                : barberProvider.capsters.first; // Fallback ke first
            
            cart.addBarberService(service, capster, quantity: item.quantity);
          } catch (e) {
            print('⚠️ Service ${item.itemName} not found, skipping');
          }
        }
      }
      
      // Set discount
      if (draft.discountPercentage > 0) {
        cart.setDiscount(draft.discountPercentage);
      }
      
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Draft loaded: ${cart.itemCount} items'),
            backgroundColor: successColor,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load draft: $e'),
            backgroundColor: errorColor,
          ),
        );
      }
    }
  }

  // ✅ TAMBAH METHOD INI - SAVE DRAFT
  Future<void> _saveDraft() async {
    final cart = context.read<CartProvider>();
    final outlet = context.read<OutletProvider>().selectedOutlet;
    final serviceType = context.read<ServiceTypeProvider>();
    final draftProvider = context.read<DraftProvider>();

    if (cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cart is empty. Add items before saving draft.'),
          backgroundColor: warningColor,
        ),
      );
      return;
    }

    if (outlet == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an outlet first.'),
          backgroundColor: errorColor,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(color: primaryColor),
      ),
    );

    try {
      final draftItems = cart.items.map((item) {
        return DraftItem(
          inventoryId: item.type == ItemType.cafe
              ? item.product!.id
              : item.barberService!.id,
          itemName: item.itemName,
          itemType: item.type == ItemType.cafe ? 'cafe' : 'barber',
          quantity: item.quantity,
          unitPrice: item.unitPrice,
          subtotal: item.subtotal,
        );
      }).toList();

      final savedDraft = await draftProvider.saveDraft(
        outletId: outlet.id,
        outletName: outlet.name,
        serviceType: serviceType.isCafe ? 'Cafe' : 'Barber',
        items: draftItems,
        subtotal: cart.subtotal,
        discountPercentage: cart.discountPercentage,
        discountAmount: cart.discountAmount,
        totalAmount: cart.total,
      );

      if (mounted) {
        Navigator.pop(context);

        if (savedDraft != null) {
          cart.clearCart();
          
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✓ Draft saved successfully!'),
              backgroundColor: successColor,
              duration: Duration(seconds: 2),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to save draft'),
              backgroundColor: errorColor,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: errorColor,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: Row(
                children: [
                  Expanded(flex: 7, child: _buildProductPanel()),
                  Expanded(flex: 4, child: const CartPanel()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        border: Border(bottom: BorderSide(color: borderColor, width: 1)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                _buildLogo(),
                const SizedBox(width: 16),
                _buildBrandInfo(),
                const Spacer(),
                _buildHeaderActions(),
              ],
            ),
          ),
          
          Container(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Row(
              children: [
                _buildServiceTypeToggle(),
                const SizedBox(width: 16),
                Expanded(child: _buildSearchBar()),
                const SizedBox(width: 16),
                _buildDraftButton(), // ✅ TAMBAH
                const SizedBox(width: 8),
                _buildCartBadge(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: primaryColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Icon(
        Icons.storefront_rounded,
        color: Colors.white,
        size: 28,
      ),
    );
  }

  Widget _buildBrandInfo() {
    return Consumer<OutletProvider>(
      builder: (context, provider, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'CLEO POS',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: textPrimary,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: successColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  provider.selectedOutlet?.name ?? 'Select Outlet',
                  style: const TextStyle(
                    fontSize: 13,
                    color: textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildHeaderActions() {
    return Consumer<CashierProvider>(
      builder: (context, cashierProvider, _) {
        final hasActiveSession = cashierProvider.hasActiveSession;
        
        return Row(
          children: [
            // ✅ HAPUS Change Outlet button - outlet cuma bisa ganti setelah closing
            // _buildHeaderButton(
            //   icon: Icons.store_rounded,
            //   label: 'Change Outlet',
            //   onTap: hasActiveSession ? null : _showOutletSelector,
            //   disabled: hasActiveSession,
            // ),
            // const SizedBox(width: 8),
            _buildHeaderButton(
              icon: Icons.assessment_rounded,
              label: 'Reports',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ReportScreen()),
              ),
            ),
            const SizedBox(width: 8),
            // ✅ Open/Close Cashier Button
            if (!hasActiveSession)
              _buildHeaderButton(
                icon: Icons.login_rounded,
                label: 'Open Cashier',
                onTap: _showOpenCashier,
                color: Colors.green,
              )
            else
              _buildHeaderButton(
                icon: Icons.logout_rounded,
                label: 'Close Cashier',
                onTap: _showCloseCashier,
                color: Colors.red,
              ),
            const SizedBox(width: 8),
            _buildHeaderButton(
              icon: Icons.save_alt_rounded,
              label: 'Save Draft',
              onTap: _saveDraft,
            ),
            const SizedBox(width: 8),
            _buildIconButton(
              icon: Icons.settings_rounded,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const PrinterSettingScreen()),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHeaderButton({
    required IconData icon,
    required String label,
    required VoidCallback? onTap, // ✅ NULLABLE
    bool disabled = false, // ✅ TAMBAH
    Color? color, // ✅ TAMBAH
  }) {
    final isDisabled = onTap == null || disabled;
    
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isDisabled ? null : onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: isDisabled 
                ? Colors.grey.shade200 
                : (color?.withOpacity(0.1) ?? backgroundColor),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isDisabled 
                  ? Colors.grey.shade300 
                  : (color?.withOpacity(0.3) ?? borderColor),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon, 
                size: 18, 
                color: isDisabled 
                    ? Colors.grey 
                    : (color ?? textSecondary),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isDisabled 
                      ? Colors.grey 
                      : (color ?? textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor),
          ),
          child: Icon(icon, size: 20, color: textSecondary),
        ),
      ),
    );
  }

  Widget _buildServiceTypeToggle() {
    return Consumer<ServiceTypeProvider>(
      builder: (context, provider, _) {
        return Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildToggleButton(
                icon: Icons.restaurant_rounded,
                label: 'Cafe',
                isActive: provider.isCafe,
                onTap: () {
                  provider.selectCafe();
                  context.read<ProductProvider>().loadProducts();
                  _searchController.clear();
                },
              ),
              const SizedBox(width: 4),
              _buildToggleButton(
                icon: Icons.content_cut_rounded,
                label: 'Barber',
                isActive: provider.isBarber,
                onTap: () {
                  provider.selectBarber();
                  final outlet = context.read<OutletProvider>().selectedOutlet;
                  if (outlet != null) {
                    context.read<BarberProvider>().loadServices();
                    context.read<BarberProvider>().loadCapstersByOutlet(outlet.id);
                  }
                  _searchController.clear();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildToggleButton({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? primaryColor : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: isActive ? Colors.white : textSecondary,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                  color: isActive ? Colors.white : textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        style: const TextStyle(fontSize: 14, color: textPrimary),
        decoration: InputDecoration(
          hintText: 'Search products or services...',
          hintStyle: const TextStyle(fontSize: 14, color: textTertiary),
          prefixIcon: const Icon(Icons.search_rounded, size: 20, color: textSecondary),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18, color: textSecondary),
                  onPressed: () {
                    _searchController.clear();
                    _onSearchChanged('');
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }

  // ✅ TAMBAH WIDGET INI - DRAFT BUTTON
  Widget _buildDraftButton() {
    return Consumer<DraftProvider>(
      builder: (context, draft, _) {
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _showDraftList,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: warningColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: warningColor.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.drafts_rounded, size: 18, color: warningColor),
                      const SizedBox(width: 8),
                      Text(
                        'Drafts',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: warningColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (draft.draftCount > 0)
              Positioned(
                top: -6,
                right: -6,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: errorColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: surfaceColor, width: 2),
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 20,
                    minHeight: 20,
                  ),
                  child: Center(
                    child: Text(
                      '${draft.draftCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildCartBadge() {
    return Consumer<CartProvider>(
      builder: (context, cart, _) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: primaryColor,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.shopping_bag_rounded, size: 18, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                '${cart.itemCount}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 1,
                height: 16,
                color: Colors.white.withOpacity(0.3),
              ),
              const SizedBox(width: 8),
              Text(
                cart.formattedTotal,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProductPanel() {
    return Container(
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Consumer<ServiceTypeProvider>(
          builder: (context, provider, _) {
            return provider.isCafe ? const ProductGrid() : const BarberServiceGrid();
          },
        ),
      ),
    );
  }
}