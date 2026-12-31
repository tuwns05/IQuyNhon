import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../common/remote/api_client.dart';
import '../model/agency_task_models.dart';

final agencyTaskRepositoryProvider = Provider<AgencyTaskRepository>((ref) {
  return AgencyTaskRepository(apiClient: ref.watch(apiClientProvider));
});

class AgencyTaskRepository {
  AgencyTaskRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<AgencyTasksPage> fetchTasks({
    String? status,
    String? priority,
    String? search,
    int page = 1,
    int limit = 50,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/agency/tasks',
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status,
        if (priority != null && priority.isNotEmpty) 'priority': priority,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'page': page,
        'limit': limit,
      },
    );
    return AgencyTasksPage.fromJson(_unwrapMap(response));
  }

  Future<AgencyTaskItem> acknowledgeTask(int taskId) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/agency/tasks/$taskId/acknowledge',
    );
    return AgencyTaskItem.fromJson(_unwrapMap(response));
  }

  Future<AgencyTaskItem> updateProgress({
    required int taskId,
    required int progressPercent,
    String? note,
  }) async {
    final trimmedNote = note?.trim();
    final response = await _apiClient.patch<Map<String, dynamic>>(
      '/agency/tasks/$taskId/progress',
      data: {
        'progressPercent': progressPercent.clamp(0, 100),
        if (trimmedNote != null && trimmedNote.isNotEmpty) 'note': trimmedNote,
      },
    );
    return AgencyTaskItem.fromJson(_unwrapMap(response));
  }

  Future<AgencyTaskItem> submitResolution({
    required int taskId,
    required List<String> afterImages,
    String? note,
  }) async {
    final trimmedNote = note?.trim();
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/agency/tasks/$taskId/submit-resolution',
      data: {
        'afterImages': afterImages,
        if (trimmedNote != null && trimmedNote.isNotEmpty) 'note': trimmedNote,
      },
    );
    return AgencyTaskItem.fromJson(_unwrapMap(response));
  }

  Future<ReturnTaskResult> returnTask({
    required int taskId,
    required String reason,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/agency/tasks/$taskId/return',
      data: {
        'reason': reason.trim(),
      },
    );
    return ReturnTaskResult.fromJson(_unwrapMap(response));
  }

  Future<UploadedResolutionMedia> uploadResolutionImage({
    required Uint8List bytes,
    required String filename,
    String? mimeType,
  }) async {
    final resolvedMime = mimeType ?? _inferImageMimeType(filename);
    final safeName = filename.trim().isNotEmpty ? filename.trim() : 'photo.jpg';
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        bytes,
        filename: safeName,
        contentType: DioMediaType.parse(resolvedMime),
      ),
    });
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/media/upload',
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
    return UploadedResolutionMedia.fromJson(_unwrapMap(response));
  }

  String _inferImageMimeType(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.heic')) return 'image/heic';
    return 'image/jpeg';
  }

  Map<String, dynamic> _unwrapMap(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    return response;
  }
}
