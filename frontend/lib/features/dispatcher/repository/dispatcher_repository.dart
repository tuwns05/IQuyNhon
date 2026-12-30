import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../common/remote/api_client.dart';
import '../model/dispatcher_models.dart';

final dispatcherRepositoryProvider = Provider<DispatcherRepository>((ref) {
  return DispatcherRepository(apiClient: ref.watch(apiClientProvider));
});

class DispatcherRepository {
  DispatcherRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<DispatcherDashboardData> fetchDashboard() async {
    final response =
        await _apiClient.get<Map<String, dynamic>>('/reports/dashboard');
    return DispatcherDashboardData.fromJson(_unwrapMap(response));
  }

  Future<List<DispatcherReportItem>> fetchReports({
    String? status,
    String? search,
    int page = 1,
    int limit = 50,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/reports',
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'page': page,
        'limit': limit,
      },
    );
    final data = _unwrapMap(response);
    final items = data['items'];
    if (items is List) {
      return items
          .whereType<Map<String, dynamic>>()
          .map(DispatcherReportItem.fromJson)
          .toList();
    }
    return const [];
  }

  Future<DispatcherReportItem> approveReport({
    required int reportId,
    required int assignedAgencyId,
    required String priority,
    required DateTime dueDate,
    String? note,
  }) async {
    final response = await _apiClient.patch<Map<String, dynamic>>(
      '/reports/$reportId/approve',
      data: {
        'assignedAgencyId': assignedAgencyId,
        'priority': priority,
        'dueDate': dueDate.toUtc().toIso8601String(),
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
    );
    return DispatcherReportItem.fromJson(_unwrapMap(response));
  }

  Future<DispatcherReportItem> rejectReport({
    required int reportId,
    required RejectCode rejectCode,
    String? rejectReason,
  }) async {
    final response = await _apiClient.patch<Map<String, dynamic>>(
      '/reports/$reportId/reject',
      data: {
        'rejectCode': rejectCode.apiValue,
        if (rejectReason != null && rejectReason.trim().isNotEmpty)
          'rejectReason': rejectReason.trim(),
      },
    );
    return DispatcherReportItem.fromJson(_unwrapMap(response));
  }

  Future<DispatcherReportItem> verifyReport({
    required int reportId,
    required bool approved,
    String? note,
  }) async {
    final response = await _apiClient.patch<Map<String, dynamic>>(
      '/reports/$reportId/verify',
      data: {
        'approved': approved,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
    );
    return DispatcherReportItem.fromJson(_unwrapMap(response));
  }

  // ---- Agencies ----
  Future<List<AgencyItem>> fetchAgencies() async {
    final response =
        await _apiClient.get<Map<String, dynamic>>('/agencies/manage');
    final list = _unwrapList(response);
    return list
        .whereType<Map<String, dynamic>>()
        .map(AgencyItem.fromJson)
        .toList();
  }

  Future<AgencyItem> updateAgency({
    required int id,
    String? name,
    String? hotline,
    bool? isActive,
  }) async {
    final response = await _apiClient.patch<Map<String, dynamic>>(
      '/agencies/$id',
      data: {
        if (name != null) 'name': name.trim(),
        if (hotline != null) 'hotline': hotline.trim().isEmpty ? null : hotline.trim(),
        if (isActive != null) 'isActive': isActive,
      },
    );
    return AgencyItem.fromJson(_unwrapMap(response));
  }

  // ---- Categories ----
  Future<List<CategoryItem>> fetchCategories() async {
    final response = await _apiClient.get<Map<String, dynamic>>('/categories');
    final list = _unwrapList(response);
    return list
        .whereType<Map<String, dynamic>>()
        .map(CategoryItem.fromJson)
        .toList();
  }

  Future<CategoryItem> createCategory({
    required String name,
    int? defaultAgencyId,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/categories',
      data: {
        'name': name.trim(),
        'defaultAgencyId': defaultAgencyId,
      },
    );
    return CategoryItem.fromJson(_unwrapMap(response));
  }

  Future<CategoryItem> updateCategory({
    required int id,
    String? name,
    int? defaultAgencyId,
  }) async {
    final response = await _apiClient.patch<Map<String, dynamic>>(
      '/categories/$id',
      data: {
        if (name != null) 'name': name.trim(),
        'defaultAgencyId': defaultAgencyId,
      },
    );
    return CategoryItem.fromJson(_unwrapMap(response));
  }

  // ---- Users (Staff accounts) ----
  Future<List<StaffUserItem>> fetchUsers({
    String? role,
    bool? isActive,
    String? search,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/users',
      queryParameters: {
        if (role != null && role.isNotEmpty) 'role': role,
        if (isActive != null) 'isActive': isActive,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'page': 1,
        'limit': 100,
      },
    );
    final data = _unwrapMap(response);
    final items = data['items'];
    if (items is List) {
      return items
          .whereType<Map<String, dynamic>>()
          .map(StaffUserItem.fromJson)
          .toList();
    }
    return const [];
  }

  Future<StaffUserItem> createStaffAccount({
    required String fullName,
    String? phone,
    String? email,
    required String password,
    required String role,
    int? agencyId,
    String? managedWard,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/users',
      data: {
        'fullName': fullName.trim(),
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
        'password': password,
        'role': role,
        if (role == 'agency' && agencyId != null) 'agencyId': agencyId,
        if (managedWard != null && managedWard.trim().isNotEmpty)
          'managedWard': managedWard.trim(),
      },
    );
    return StaffUserItem.fromJson(_unwrapMap(response));
  }

  Future<StaffUserItem> updateUserActive({
    required int id,
    required bool isActive,
  }) async {
    final response = await _apiClient.patch<Map<String, dynamic>>(
      '/users/$id',
      data: {'isActive': isActive},
    );
    return StaffUserItem.fromJson(_unwrapMap(response));
  }

  Map<String, dynamic> _unwrapMap(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    return response;
  }

  List<dynamic> _unwrapList(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is List) {
      return data;
    }
    return const [];
  }
}
