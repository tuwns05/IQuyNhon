import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../../../constants/domain_enums.dart';
import '../../../extensions/date_time_extension.dart';
import '../../common/ui/widgets/quy_nhon_map_view.dart';

@immutable
class FeedReport {
  const FeedReport({
    required this.id,
    required this.title,
    required this.lat,
    required this.lng,
    required this.address,
    this.wardName,
    this.description,
    this.thumbnailUrl,
    required this.status,
    this.reportType = ReportType.normal,
    this.categoryName,
    this.assignedAgencyName,
    this.upvoteCount = 0,
    this.progressPercent = 0,
    required this.createdAt,
  });

  final int id;
  final String title;
  final double lat;
  final double lng;
  final String address;
  final String? wardName;
  final String? description;
  final String? thumbnailUrl;
  final ReportStatus status;
  final ReportType reportType;
  final String? categoryName;
  final String? assignedAgencyName;
  final int upvoteCount;
  final int progressPercent;
  final DateTime createdAt;

  LatLng get position => LatLng(lat, lng);
  bool get isUrgent => reportType == ReportType.urgent;
  bool get isResolved =>
      status == ReportStatus.resolved || status == ReportStatus.closed;
  String get idString => id.toString();

  String get timeAgoLabel {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) return 'Vừa xong';
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return '${diff.inHours} giờ trước';
    if (diff.inDays < 7) return '${diff.inDays} ngày trước';
    return createdAt.toddMMYYYY();
  }

  ReportMapPin toMapPin({VoidCallback? onTap}) => ReportMapPin(
        id: idString,
        position: position,
        title: title,
        subtitle: wardName,
        isUrgent: isUrgent,
        isResolved: isResolved,
        thumbnailUrl: thumbnailUrl,
        onTap: onTap,
      );

  factory FeedReport.fromJson(Map<String, dynamic> json) => FeedReport(
        id: (json['id'] as num).toInt(),
        title: (json['title'] as String?) ?? '',
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
        address: (json['address'] as String?) ?? '',
        wardName: json['wardName'] as String?,
        description: (json['description'] as String?)?.trim(),
        thumbnailUrl: json['thumbnailUrl'] as String?,
        status: ReportStatus.tryFromApiValue(json['status'] as String?) ??
            ReportStatus.inProgress,
        reportType: ReportType.tryFromApiValue(json['reportType'] as String?) ??
            ReportType.normal,
        categoryName: json['categoryName'] as String?,
        assignedAgencyName: (json['assignedAgencyName'] as String?)?.trim(),
        upvoteCount: (json['upvoteCount'] as num?)?.toInt() ?? 0,
        progressPercent: (json['progressPercent'] as num?)?.toInt() ?? 0,
        createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
            DateTime.now(),
      );
}

@immutable
class FeedReportsPage {
  const FeedReportsPage({
    required this.items,
    this.statusCounts = const {},
  });

  final List<FeedReport> items;
  final Map<String, int> statusCounts;

  int get totalAcrossStatuses =>
      statusCounts.values.fold<int>(0, (sum, count) => sum + count);

  int countForStatus(ReportStatus status) => statusCounts[status.apiValue] ?? 0;

  factory FeedReportsPage.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List<dynamic>? ?? const []);
    final rawCounts =
        (json['statusCounts'] as Map<String, dynamic>? ?? const {});
    return FeedReportsPage(
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(FeedReport.fromJson)
          .toList(),
      statusCounts:
          rawCounts.map((k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0)),
    );
  }
}
