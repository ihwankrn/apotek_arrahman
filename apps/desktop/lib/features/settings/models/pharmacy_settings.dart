import '../../sales/models/receipt_config.dart';

class PharmacySettings {
  const PharmacySettings({
    required this.pharmacyName,
    required this.address,
    required this.phone,
    required this.receiptFooter,
  });

  final String pharmacyName;
  final String address;
  final String phone;
  final String receiptFooter;

  factory PharmacySettings.fromJson(Object? value) {
    if (value is! Map ||
        value['pharmacyName'] is! String ||
        value['address'] is! String ||
        value['phone'] is! String ||
        value['receiptFooter'] is! String) {
      throw const FormatException('Pharmacy settings response is invalid.');
    }
    return PharmacySettings(
      pharmacyName: value['pharmacyName'] as String,
      address: value['address'] as String,
      phone: value['phone'] as String,
      receiptFooter: value['receiptFooter'] as String,
    );
  }

  ReceiptConfig toReceiptConfig() => ReceiptConfig(
        pharmacyName: pharmacyName,
        address: address.trim().isEmpty ? null : address.trim(),
        phone: phone.trim().isEmpty ? null : phone.trim(),
        footerNote: receiptFooter,
      );
}
