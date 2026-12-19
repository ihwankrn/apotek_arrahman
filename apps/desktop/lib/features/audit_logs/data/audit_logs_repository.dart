import '../../../core/networking/api_client.dart';
import '../../../core/networking/api_exception.dart';
import '../models/audit_log_entry.dart';

class AuditLogsRepository {
  const AuditLogsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<PaginatedAuditLogs> fetchAuditLogs({
    int page = 1,
    int limit = 20,
    String? search,
    String? entity,
    String? action,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'limit': '$limit',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (entity != null && entity.trim().isNotEmpty) 'entity': entity.trim(),
      if (action != null && action.trim().isNotEmpty) 'action': action.trim(),
      if (startDate != null) 'startDate': startDate.toUtc().toIso8601String(),
      if (endDate != null) 'endDate': endDate.toUtc().toIso8601String(),
    };

    final response = await _apiClient.get('/audit-logs', queryParameters: query);
    try {
      return PaginatedAuditLogs.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Data audit log dari server tidak valid.',
        cause: error,
      );
    }
  }
}
