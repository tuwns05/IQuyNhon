import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/domain_enums.dart';
import '../../common/remote/api_client.dart';
import '../model/citizen_report_models.dart';

final citizenReportRepositoryProvider = Provider<CitizenReportRepository>(
  (ref) => CitizenReportRepository(apiClient: ref.watch(apiClientProvider)),
);

class CitizenReportRepository {
  CitizenReportRepository({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<List<ReportCategory>> getCategories({CancelToken? cancelToken}) async {
    final response = await _apiClient.get<dynamic>(
      '/categories',
      cancelToken: cancelToken,
    );
    final rawList = _unwrapList(response);
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(ReportCategory.fromJson)
        .toList();
  }

  Future<ReverseGeoResult> reverseGeocode({
    required double lat,
    required double lng,
    bool checkDuplicate = true,
    int radiusMeters = 50,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/geo/reverse',
      data: {
        'lat': lat,
        'lng': lng,
        'checkDuplicate': checkDuplicate,
        'radiusMeters': radiusMeters,
      },
    );
    return ReverseGeoResult.fromJson(_unwrapMap(response));
  }

  Future<UploadedMedia> uploadMedia({
    required Uint8List bytes,
    required String filename,
    String? mimeType,
  }) async {
    final resolvedMime = _inferMimeType(filename, mimeType);
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: DioMediaType.parse(resolvedMime),
      ),
    });

    final response = await _apiClient.post<Map<String, dynamic>>(
      '/media/upload',
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
    return UploadedMedia.fromJson(_unwrapMap(response));
  }

  Future<ReportDetail> createReport(CreateReportRequest request) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/reports',
      data: request.toJson(),
    );
    return ReportDetail.fromJson(_unwrapMap(response));
  }

  Future<ReportDetail> updateReport(
    int id,
    UpdateReportRequest request,
  ) async {
    final response = await _apiClient.patch<Map<String, dynamic>>(
      '/reports/$id',
      data: request.toJson(),
    );
    return ReportDetail.fromJson(_unwrapMap(response));
  }

  Future<ReportDetail> cancelReport(int id, {String? note}) async {
    final trimmed = note?.trim();
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/reports/$id/cancel',
      data: {
        if (trimmed != null && trimmed.isNotEmpty) 'note': trimmed,
      },
    );
    return ReportDetail.fromJson(_unwrapMap(response));
  }

  Future<MyReportsPage> getMyReports({
    ReportStatus? status,
    int page = 1,
    int limit = 20,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/reports/my',
      queryParameters: {
        'page': page,
        'limit': limit,
        if (status != null) 'status': status.apiValue,
      },
      cancelToken: cancelToken,
    );
    return MyReportsPage.fromJson(_unwrapMap(response));
  }

  Future<ReportDetail> getReportDetail(
    int id, {
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/reports/$id',
      cancelToken: cancelToken,
    );
    return ReportDetail.fromJson(_unwrapMap(response));
  }

  Future<UpvoteResult> upvoteReport(int id) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/reports/$id/upvote',
    );
    return UpvoteResult.fromJson(_unwrapMap(response));
  }

  Future<UpvoteResult> removeUpvote(int id) async {
    final response = await _apiClient.delete<Map<String, dynamic>>(
      '/reports/$id/upvote',
    );
    return UpvoteResult.fromJson(_unwrapMap(response));
  }

  Future<ReportDetail> rateReport(
    int id, {
    required int rating,
    String? feedbackNote,
  }) async {
    final trimmed = feedbackNote?.trim();
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/reports/$id/rate',
      data: {
        'rating': rating,
        if (trimmed != null && trimmed.isNotEmpty) 'feedbackNote': trimmed,
      },
    );
    return ReportDetail.fromJson(_unwrapMap(response));
  }

  Future<ReportDetail> reopenReport(
    int id, {
    required String reopenReason,
    List<String> reopenImages = const [],
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/reports/$id/reopen',
      data: {
        'reopenReason': reopenReason.trim(),
        if (reopenImages.isNotEmpty) 'reopenImages': reopenImages,
      },
    );
    return ReportDetail.fromJson(_unwrapMap(response));
  }

  Map<String, dynamic> _unwrapMap(Map<String, dynamic> raw) {
    final data = raw['data'];
    if (data is Map<String, dynamic>) return data;
    return raw;
  }

  List<dynamic> _unwrapList(dynamic raw) {
    if (raw is List) return raw;
    if (raw is Map<String, dynamic>) {
      final data = raw['data'];
      if (data is List) return data;
    }
    return const [];
  }

  String _inferMimeType(String filename, String? mimeType) {
    final normalizedMime = mimeType?.trim().toLowerCase();
    if (normalizedMime != null && normalizedMime.contains('/')) {
      return normalizedMime;
    }
    final lower = filename.trim().toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.mp4')) return 'video/mp4';
    if (lower.endsWith('.mov')) return 'video/quicktime';
    if (lower.endsWith('.webm')) return 'video/webm';
    return 'image/jpeg';
  }
}
