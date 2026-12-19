import '../../../core/networking/api_client.dart';
import '../../../core/networking/api_exception.dart';
import '../models/pharmacy_settings.dart';

class SettingsRepository {
  const SettingsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<PharmacySettings> fetchPharmacySettings() async {
    final response = await _apiClient.get('/settings/pharmacy');
    try {
      return PharmacySettings.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Data pengaturan apotek dari server tidak valid.',
        cause: error,
      );
    }
  }

  Future<PharmacySettings> updatePharmacySettings({
    required String pharmacyName,
    required String address,
    required String phone,
    required String receiptFooter,
  }) async {
    final response = await _apiClient.patch(
      '/settings/pharmacy',
      body: {
        'pharmacyName': pharmacyName.trim(),
        'address': address.trim(),
        'phone': phone.trim(),
        'receiptFooter': receiptFooter.trim(),
      },
    );
    try {
      return PharmacySettings.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Respons penyimpanan pengaturan apotek tidak valid.',
        cause: error,
      );
    }
  }
}
