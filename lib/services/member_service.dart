import 'api_service.dart';

class MemberService {
  // Scan QR Member
  static Future<Map<String, dynamic>?> scanMemberQR(String qrCode) async {
    try {
      final response = await ApiService.get('/users/qrcode/$qrCode');
      
      if (response['success'] == true && response['data'] != null) {
        return response['data'];
      }
      
      return null;
    } catch (e) {
      print('❌ Error scanning member: $e');
      return null;
    }
  }

  // Get discount by membership level
  static Future<double> getMemberDiscount(String membershipLevel) async {
    try {
      // Non-member = 0% discount
      if (membershipLevel.toLowerCase() == 'non-member') {
        return 0;
      }

      // Convert membership level to config key
      // "Silver" -> "discount_silver"
      final configKey = 'discount_${membershipLevel.toLowerCase()}';
      
      final response = await ApiService.get('/membership-config/$configKey');
      
      if (response['success'] == true && response['data'] != null) {
        final configValue = response['data']['config_value'];
        return (configValue ?? 0).toDouble();
      }
      
      return 0;
    } catch (e) {
      print('❌ Error getting member discount: $e');
      return 0;
    }
  }

  // Scan and apply discount
  static Future<Map<String, dynamic>> scanAndApplyDiscount(String qrCode) async {
    try {
      // 1. Get member data
      final memberData = await scanMemberQR(qrCode);
      
      if (memberData == null) {
        return {
          'success': false,
          'message': 'Member tidak ditemukan',
        };
      }

      // 2. Get discount based on membership level
      final membershipLevel = memberData['membership_level'] ?? 'Non-Member';
      final discount = await getMemberDiscount(membershipLevel);

      return {
        'success': true,
        'member': memberData,
        'discount': discount,
        'message': 'Member ditemukan: ${memberData['name']}',
      };
    } catch (e) {
      print('❌ Error scan and apply discount: $e');
      return {
        'success': false,
        'message': 'Gagal scan member: $e',
      };
    }
  }
}