import 'package:flutter/foundation.dart';

import '../../../core/networking/api_exception.dart';
import '../data/settings_repository.dart';
import '../models/pharmacy_settings.dart';

class SettingsController extends ChangeNotifier {
  SettingsController({required SettingsRepository repository})
      : _repository = repository;

  final SettingsRepository _repository;

  PharmacySettings? _settings;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  String? _saveError;

  PharmacySettings? get settings => _settings;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  String? get saveError => _saveError;

  Future<void> fetch() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _settings = await _repository.fetchPharmacySettings();
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> save({
    required String pharmacyName,
    required String address,
    required String phone,
    required String receiptFooter,
  }) async {
    _isSaving = true;
    _saveError = null;
    notifyListeners();
    try {
      _settings = await _repository.updatePharmacySettings(
        pharmacyName: pharmacyName,
        address: address,
        phone: phone,
        receiptFooter: receiptFooter,
      );
      return true;
    } on ApiException catch (error) {
      _saveError = error.message;
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
