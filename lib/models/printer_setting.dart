import 'dart:convert';

class PrinterSetting {
  final String connectionType; // 'IP' atau 'Bluetooth'
  final String address; // IP Address atau Device MAC Address/Name

  PrinterSetting({
    required this.connectionType,
    required this.address,
  });

  Map<String, dynamic> toJson() => {
    'type': connectionType,
    'address': address,
  };

  static PrinterSetting fromJson(Map<String, dynamic> json) => PrinterSetting(
    connectionType: json['type'] as String,
    address: json['address'] as String,
  );

  static String encode(PrinterSetting setting) => json.encode(setting.toJson());

  static PrinterSetting? decode(String? encodedString) {
    if (encodedString == null || encodedString.isEmpty) return null;
    try {
      final Map<String, dynamic> jsonMap = json.decode(encodedString);
      return fromJson(jsonMap);
    } catch (e) {
      print('Error decoding PrinterSetting: $e');
      return null;
    }
  }

  @override
  String toString() {
    return '$connectionType: $address';
  }
}