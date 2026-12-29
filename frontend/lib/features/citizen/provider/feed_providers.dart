import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/domain_enums.dart';
import '../../common/remote/api_client.dart';
import '../model/feed_models.dart';

final feedRepositoryProvider = Provider<FeedRepository>(
  (ref) => FeedRepository(apiClient: ref.watch(apiClientProvider)),
);

class FeedRepository {
  FeedRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<FeedReportsPage> getFeedReports({
    int page = 1,
    int limit = 20,
    ReportStatus? status,
    String? search,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/feed/reports',
      queryParameters: {
        'page': page,
        'limit': limit,
        if (status != null) 'status': status.apiValue,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
      cancelToken: cancelToken,
    );
    return FeedReportsPage.fromJson(_unwrapData(response));
  }

  Future<List<FeedReport>> getMapMarkers({
    required double minLat,
    required double minLng,
    required double maxLat,
    required double maxLng,
    ReportStatus? status,
    ReportType? reportType,
    int limit = 200,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/feed/map',
      queryParameters: {
        'minLat': minLat,
        'minLng': minLng,
        'maxLat': maxLat,
        'maxLng': maxLng,
        'limit': limit,
        if (status != null) 'status': status.apiValue,
        if (reportType != null) 'reportType': reportType.apiValue,
      },
      cancelToken: cancelToken,
    );
    final rawItems =
        (_unwrapData(response)['items'] as List<dynamic>? ?? const []);
    return rawItems
        .whereType<Map<String, dynamic>>()
        .map(FeedReport.fromJson)
        .toList();
  }

  Map<String, dynamic> _unwrapData(Map<String, dynamic> raw) =>
      raw['data'] is Map<String, dynamic>
          ? raw['data'] as Map<String, dynamic>
          : raw;
}

typedef FeedQuery = ({
  int page,
  int limit,
  ReportStatus? status,
  String search,
});

FeedQuery feedQuery({
  int page = 1,
  int limit = 20,
  ReportStatus? status,
  String search = '',
}) =>
    (page: page, limit: limit, status: status, search: search);

typedef MapBoundsQuery = ({
  double minLat,
  double minLng,
  double maxLat,
  double maxLng,
  ReportStatus? status,
  ReportType? reportType,
  int limit,
});

/// Rounds coordinates to 4 decimals (~11m) to avoid redundant calls on micro-panning.
MapBoundsQuery mapBoundsQuery({
  required double minLat,
  required double minLng,
  required double maxLat,
  required double maxLng,
  ReportStatus? status,
  ReportType? reportType,
  int limit = 200,
}) {
  double r(double v) => (v * 10000).round() / 10000;
  return (
    minLat: r(minLat),
    minLng: r(minLng),
    maxLat: r(maxLat),
    maxLng: r(maxLng),
    status: status,
    reportType: reportType,
    limit: limit,
  );
}

final feedReportsProvider = FutureProvider.autoDispose
    .family<FeedReportsPage, FeedQuery>((ref, q) async {
  final cancelToken = CancelToken();
  ref.onDispose(cancelToken.cancel);
  return ref.watch(feedRepositoryProvider).getFeedReports(
        page: q.page,
        limit: q.limit,
        status: q.status,
        search: q.search,
        cancelToken: cancelToken,
      );
});

final mapMarkersProvider = FutureProvider.autoDispose
    .family<List<FeedReport>, MapBoundsQuery>((ref, q) async {
  final cancelToken = CancelToken();
  ref.onDispose(cancelToken.cancel);
  return ref.watch(feedRepositoryProvider).getMapMarkers(
        minLat: q.minLat,
        minLng: q.minLng,
        maxLat: q.maxLat,
        maxLng: q.maxLng,
        status: q.status,
        reportType: q.reportType,
        limit: q.limit,
        cancelToken: cancelToken,
      );
});
