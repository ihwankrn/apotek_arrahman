import 'package:flutter/foundation.dart';

import '../../../core/networking/api_exception.dart';
import '../data/dashboard_repository.dart';

class DashboardController extends ChangeNotifier {
  DashboardController({
    required DashboardRepository repository,
    required this.canViewReports,
  }) : _repository = repository;

  final DashboardRepository _repository;
  final bool canViewReports;

  DashboardSnapshot? _snapshot;
  bool _isLoading = false;
  String? _errorMessage;

  DashboardSnapshot? get snapshot => _snapshot;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetch() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _snapshot = await _repository.fetchDashboard(
        canViewReports: canViewReports,
      );
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
