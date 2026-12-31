import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/domain_enums.dart';
import '../model/citizen_report_models.dart';
import '../repository/citizen_report_repository.dart';

typedef MyReportsQuery = ({
  ReportStatus? status,
  int page,
  int limit,
});

MyReportsQuery myReportsQuery({
  ReportStatus? status,
  int page = 1,
  int limit = 20,
}) =>
    (status: status, page: page, limit: limit);

final reportCategoriesProvider =
    FutureProvider.autoDispose<List<ReportCategory>>((ref) async {
  final cancelToken = CancelToken();
  ref.onDispose(cancelToken.cancel);
  return ref
      .watch(citizenReportRepositoryProvider)
      .getCategories(cancelToken: cancelToken);
});

final myReportsProvider = FutureProvider.autoDispose
    .family<MyReportsPage, MyReportsQuery>((ref, query) async {
  final cancelToken = CancelToken();
  ref.onDispose(cancelToken.cancel);
  return ref.watch(citizenReportRepositoryProvider).getMyReports(
        status: query.status,
        page: query.page,
        limit: query.limit,
        cancelToken: cancelToken,
      );
});

final reportDetailProvider =
    FutureProvider.autoDispose.family<ReportDetail, int>((ref, reportId) async {
  final cancelToken = CancelToken();
  ref.onDispose(cancelToken.cancel);
  return ref
      .watch(citizenReportRepositoryProvider)
      .getReportDetail(reportId, cancelToken: cancelToken);
});
