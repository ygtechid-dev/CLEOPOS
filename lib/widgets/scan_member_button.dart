import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../providers/cart_provider.dart';
import '../services/member_service.dart';

class ScanMemberButton extends StatefulWidget {
  const ScanMemberButton({super.key});

  @override
  State<ScanMemberButton> createState() => _ScanMemberButtonState();
}

class _ScanMemberButtonState extends State<ScanMemberButton> {
  String? _memberName;
  String? _membershipLevel;
  double _currentDiscount = 0;

  Future<void> _scanQRCode() async {
    final qrCodeController = TextEditingController();
    final qrCode = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Scan Member QR',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: qrCodeController,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.qr_code),
            labelText: 'Kode QR Member',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actionsPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.qr_code_scanner, size: 18),
            onPressed: () => Navigator.pop(context, qrCodeController.text),
            label: const Text('Proses'),
          ),
        ],
      ),
    );

    if (qrCode != null && qrCode.isNotEmpty) {
      _processQRCode(qrCode);
    }
  }

  Future<void> _processQRCode(String qrCode) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    final result = await MemberService.scanAndApplyDiscount(qrCode);
    if (!mounted) return;
    Navigator.pop(context);

    if (result['success']) {
      final member = result['member'];
      final discount = result['discount'];

      setState(() {
        _memberName = member['name'];
        _membershipLevel = member['membership_level'];
        _currentDiscount = discount;
      });

      // 🆕 SIMPAN KE CART PROVIDER
      context.read<CartProvider>().setMemberData(
        qrCode: qrCode, // ⬅️ SIMPAN QR CODE
        name: member['name'],
        membershipLevel: member['membership_level'],
      );
      
      context.read<CartProvider>().setDiscount(discount);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message']),
          backgroundColor: AppTheme.successColor,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message']),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  void _clearMember() {
    setState(() {
      _memberName = null;
      _membershipLevel = null;
      _currentDiscount = 0;
    });
    
    // 🆕 CLEAR DARI CART PROVIDER
    context.read<CartProvider>().clearMemberData();
  }

  @override
  Widget build(BuildContext context) {
    if (_memberName != null) {
      return Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.successColor.withOpacity(0.15),
              AppTheme.successColor.withOpacity(0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.successColor.withOpacity(0.4)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: AppTheme.successColor.withOpacity(0.2),
              child: const Icon(Icons.person, color: AppTheme.successColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _memberName!,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$_membershipLevel • Diskon $_currentDiscount%',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: _clearMember,
              icon: const Icon(Icons.close_rounded, color: Colors.redAccent),
              tooltip: 'Hapus Member',
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(top: 10),
      child: ElevatedButton.icon(
        icon: const Icon(Icons.qr_code_scanner, size: 22),
        label: const Text(
          'Scan QR Member',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        onPressed: _scanQRCode,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryColor,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 2,
        ),
      ),
    );
  }
}