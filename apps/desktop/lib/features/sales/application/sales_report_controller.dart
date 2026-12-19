import 'package:flutter/foundation.dart';

import '../../../core/networking/api_exception.dart';
import '../data/sale_repository.dart';
import '../models/sale.dart';

enum ReportPeriodPreset {
  today,
  last7Days,
  thisMonth,
  lastMonth,
  custom;

  String get label => switch (this) {
        ReportPeriodPreset.today => 'Hari Ini',
        ReportPeriodPreset.last7Days => '7 Hari Terakhir',
        ReportPeriodPreset.thisMonth => 'Bulan Ini',
        ReportPeriodPreset.lastMonth => 'Bulan Sebelumnya',
        ReportPeriodPreset.custom => 'Rentang Khusus',
      };
}

class SalesReportController extends ChangeNotifier {
  SalesReportController({required SaleRepository repository})
      : _repository = repository {
    _applyPreset(ReportPeriodPreset.thisMonth);
  }

  final SaleRepository _repository;

  ReportPeriodPreset _preset = ReportPeriodPreset.thisMonth;
  late DateTime _startDate;
  late DateTime _endDate;
  String _groupBy = 'day';

  SalesReportSummary? _summary;
  bool _isLoading = false;
  String? _errorMessage;

  ReportPeriodPreset get preset => _preset;
  DateTime get startDate => _startDate;
  DateTime get endDate => _endDate;
  String get groupBy => _groupBy;
  SalesReportSummary? get summary => _summary;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void _applyPreset(ReportPeriodPreset preset, {DateTime? nowOverride}) {
    final now = nowOverride ?? DateTime.now();
    _preset = preset;
    switch (preset) {
      case ReportPeriodPreset.today:
        _startDate = DateTime(now.year, now.month, now.day, 0, 0, 0);
        _endDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
        _groupBy = 'day';
      case ReportPeriodPreset.last7Days:
        final start = now.subtract(const Duration(days: 6));
        _startDate = DateTime(start.year, start.month, start.day, 0, 0, 0);
        _endDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
        _groupBy = 'day';
      case ReportPeriodPreset.thisMonth:
        _startDate = DateTime(now.year, now.month, 1, 0, 0, 0);
        _endDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
        _groupBy = 'day';
      case ReportPeriodPreset.lastMonth:
        final firstOfThisMonth = DateTime(now.year, now.month, 1);
        final lastOfPrevMonth =
            firstOfThisMonth.subtract(const Duration(days: 1));
        _startDate = DateTime(
          lastOfPrevMonth.year,
          lastOfPrevMonth.month,
          1,
          0,
          0,
          0,
        );
        _endDate = DateTime(
          lastOfPrevMonth.year,
          lastOfPrevMonth.month,
          lastOfPrevMonth.day,
          23,
          59,
          59,
        );
        _groupBy = 'day';
      case ReportPeriodPreset.custom:
        break;
    }
  }

  Future<void> selectPreset(ReportPeriodPreset preset) async {
    _applyPreset(preset);
    await fetch();
  }

  Future<void> setCustomRange(DateTime start, DateTime end) async {
    _preset = ReportPeriodPreset.custom;
    _startDate = DateTime(start.year, start.month, start.day, 0, 0, 0);
    _endDate = DateTime(end.year, end.month, end.day, 23, 59, 59);
    await fetch();
  }

  Future<void> setGroupBy(String groupBy) async {
    _groupBy = groupBy;
    await fetch();
  }

  Future<void> fetch() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _summary = await _repository.fetchReportSummary(
        startDate: _startDate,
        endDate: _endDate,
        groupBy: _groupBy,
      );
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
