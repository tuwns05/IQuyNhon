import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../../../constants/domain_enums.dart';
import '../../../extensions/date_time_extension.dart';
import '../../common/ui/widgets/quy_nhon_map_view.dart';

int _asInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

int? _asNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

double _asDouble(dynamic value, {double fallback = 0}) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

String? _asNullableString(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

List<String> _asStringList(dynamic value) {
  if (value is! List) return const [];
  return value
      .map((item) => item?.toString().trim() ?? '')
      .where((item) => item.isNotEmpty)
      .toList();
}

DateTime? _asNullableDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String && value.trim().isNotEmpty) {
    return DateTime.tryParse(value.trim())?.toLocal();
  }
  return null;
}

@immutable
class ReportCategory {
  const ReportCategory({
    required this.id,
    required this.name,
    this.defaultAgencyId,
  });

  final int id;
  final String name;
  final int? defaultAgencyId;

  factory ReportCategory.fromJson(Map<String, dynamic> json) => ReportCategory(
        id: _asInt(json['id']),
        name: (json['name'] ?? '').toString(),
        defaultAgencyId: _asNullableInt(json['defaultAgencyId']),
      );
}

@immutable
class NearbyDuplicate {
  const NearbyDuplicate({
    required this.id,
    required this.title,
    required this.status,
    required this.address,
    required this.distanceMeters,
  });

  final int id;
  final String title;
  final ReportStatus status;
  final String address;
  final double distanceMeters;

  factory NearbyDuplicate.fromJson(Map<String, dynamic> json) =>
      NearbyDuplicate(
        id: _asInt(json['id']),
        title: (json['title'] ?? '').toString(),
        status: ReportStatus.tryFromApiValue(json['status']?.toString()) ??
            ReportStatus.pending,
        address: (json['address'] ?? '').toString(),
        distanceMeters: _asDouble(json['distanceMeters']),
      );
}

@immutable
class ReverseGeoResult {
  const ReverseGeoResult({
    required this.isWithinQuyNhon,
    required this.lat,
    required this.lng,
    this.wardName,
    this.formattedArea,
    this.nearbyDuplicates = const [],
  });

  final bool isWithinQuyNhon;
  final double lat;
  final double lng;
  final String? wardName;
  final String? formattedArea;
  final List<NearbyDuplicate> nearbyDuplicates;

  bool get hasDuplicates => nearbyDuplicates.isNotEmpty;

  factory ReverseGeoResult.fromJson(Map<String, dynamic> json) {
    final rawDuplicates = json['nearbyDuplicates'];
    return ReverseGeoResult(
      isWithinQuyNhon: json['isWithinQuyNhon'] != false,
      lat: _asDouble(json['lat']),
      lng: _asDouble(json['lng']),
      wardName: _asNullableString(json['wardName']),
      formattedArea: _asNullableString(json['formattedArea']),
      nearbyDuplicates: rawDuplicates is List
          ? rawDuplicates
              .whereType<Map<String, dynamic>>()
              .map(NearbyDuplicate.fromJson)
              .toList()
          : const [],
    );
  }
}

@immutable
class UploadedMedia {
  const UploadedMedia({
    required this.url,
    this.thumbnailUrl,
    required this.mediaType,
    required this.mimeType,
    required this.size,
  });

  final String url;
  final String? thumbnailUrl;
  final String mediaType;
  final String mimeType;
  final int size;

  factory UploadedMedia.fromJson(Map<String, dynamic> json) => UploadedMedia(
        url: (json['url'] ?? '').toString(),
        thumbnailUrl: _asNullableString(json['thumbnailUrl']),
        mediaType: (json['mediaType'] ?? 'image').toString(),
        mimeType: (json['mimeType'] ?? 'image/jpeg').toString(),
        size: _asInt(json['size']),
      );
}

@immutable
class ReportLogItem {
  const ReportLogItem({
    required this.id,
    required this.status,
    this.progressPercent = 0,
    this.note,
    this.imageUrl,
    this.updatedByUserId,
    this.updatedByName,
    required this.createdAt,
  });

  final int id;
  final ReportStatus status;
  final int progressPercent;
  final String? note;
  final String? imageUrl;
  final int? updatedByUserId;
  final String? updatedByName;
  final DateTime createdAt;

  factory ReportLogItem.fromJson(Map<String, dynamic> json) => ReportLogItem(
        id: _asInt(json['id']),
        status: ReportStatus.tryFromApiValue(json['status']?.toString()) ??
            ReportStatus.pending,
        progressPercent: _asInt(json['progressPercent']),
        note: _asNullableString(json['note']),
        imageUrl: _asNullableString(json['imageUrl']),
        updatedByUserId: _asNullableInt(json['updatedByUserId']),
        updatedByName: _asNullableString(json['updatedByName']),
        createdAt: _asNullableDateTime(json['createdAt']) ?? DateTime.now(),
      );
}

@immutable
class ReportDetail {
  const ReportDetail({
    required this.id,
    required this.title,
    required this.description,
    required this.lat,
    required this.lng,
    required this.address,
    this.wardName,
    this.beforeImages = const [],
    this.afterImages = const [],
    this.thumbnailUrl,
    this.isAnonymous = false,
    required this.status,
    this.priority,
    this.progressPercent = 0,
    this.upvoteCount = 0,
    this.hasUpvoted = false,
    this.rejectCode,
    this.rejectReason,
    this.rating,
    this.feedbackNote,
    this.reopenReason,
    this.reopenImages = const [],
    this.reportType = ReportType.normal,
    this.urgentStatus,
    this.categoryId,
    this.categoryName,
    this.citizenId,
    this.citizenName,
    this.assignedAgencyId,
    this.assignedAgencyCode,
    this.assignedAgencyName,
    this.handledByUserId,
    this.handledByName,
    this.startedAt,
    this.verifiedAt,
    this.dueDate,
    this.resolvedAt,
    required this.createdAt,
    this.logs = const [],
  });

  final int id;
  final String title;
  final String description;
  final double lat;
  final double lng;
  final String address;
  final String? wardName;
  final List<String> beforeImages;
  final List<String> afterImages;
  final String? thumbnailUrl;
  final bool isAnonymous;
  final ReportStatus status;
  final ReportPriority? priority;
  final int progressPercent;
  final int upvoteCount;
  final bool hasUpvoted;
  final String? rejectCode;
  final String? rejectReason;
  final int? rating;
  final String? feedbackNote;
  final String? reopenReason;
  final List<String> reopenImages;
  final ReportType reportType;
  final String? urgentStatus;
  final int? categoryId;
  final String? categoryName;
  final int? citizenId;
  final String? citizenName;
  final int? assignedAgencyId;
  final String? assignedAgencyCode;
  final String? assignedAgencyName;
  final int? handledByUserId;
  final String? handledByName;
  final DateTime? startedAt;
  final DateTime? verifiedAt;
  final DateTime? dueDate;
  final DateTime? resolvedAt;
  final DateTime createdAt;
  final List<ReportLogItem> logs;

  LatLng get position => LatLng(lat, lng);
  bool get isUrgent => reportType == ReportType.urgent;
  bool get isResolved =>
      status == ReportStatus.resolved || status == ReportStatus.closed;
  String? get displayThumbnail =>
      thumbnailUrl ?? (beforeImages.isNotEmpty ? beforeImages.first : null);
  String get displayReporterName =>
      isAnonymous ? 'Ẩn danh' : (citizenName ?? 'Công dân');

  String get timeAgoLabel {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) return 'Vừa xong';
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return '${diff.inHours} giờ trước';
    if (diff.inDays < 7) return '${diff.inDays} ngày trước';
    return createdAt.toddMMYYYY();
  }

  ReportMapPin toMapPin() => ReportMapPin(
        id: id.toString(),
        position: position,
        title: title,
        subtitle: wardName ?? address,
        isUrgent: isUrgent,
        isResolved: isResolved,
        thumbnailUrl: displayThumbnail,
      );

  ReportDetail copyWith({
    ReportStatus? status,
    int? upvoteCount,
    bool? hasUpvoted,
    int? rating,
    String? feedbackNote,
    String? reopenReason,
    List<String>? reopenImages,
    List<ReportLogItem>? logs,
  }) =>
      ReportDetail(
        id: id,
        title: title,
        description: description,
        lat: lat,
        lng: lng,
        address: address,
        wardName: wardName,
        beforeImages: beforeImages,
        afterImages: afterImages,
        thumbnailUrl: thumbnailUrl,
        isAnonymous: isAnonymous,
        status: status ?? this.status,
        priority: priority,
        progressPercent: progressPercent,
        upvoteCount: upvoteCount ?? this.upvoteCount,
        hasUpvoted: hasUpvoted ?? this.hasUpvoted,
        rejectCode: rejectCode,
        rejectReason: rejectReason,
        rating: rating ?? this.rating,
        feedbackNote: feedbackNote ?? this.feedbackNote,
        reopenReason: reopenReason ?? this.reopenReason,
        reopenImages: reopenImages ?? this.reopenImages,
        reportType: reportType,
        urgentStatus: urgentStatus,
        categoryId: categoryId,
        categoryName: categoryName,
        citizenId: citizenId,
        citizenName: citizenName,
        assignedAgencyId: assignedAgencyId,
        assignedAgencyCode: assignedAgencyCode,
        assignedAgencyName: assignedAgencyName,
        handledByUserId: handledByUserId,
        handledByName: handledByName,
        startedAt: startedAt,
        verifiedAt: verifiedAt,
        dueDate: dueDate,
        resolvedAt: resolvedAt,
        createdAt: createdAt,
        logs: logs ?? this.logs,
      );

  factory ReportDetail.fromJson(Map<String, dynamic> json) {
    final rawLogs = json['logs'];
    return ReportDetail(
      id: _asInt(json['id']),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      lat: _asDouble(json['lat']),
      lng: _asDouble(json['lng']),
      address: (json['address'] ?? '').toString(),
      wardName: _asNullableString(json['wardName']),
      beforeImages: _asStringList(json['beforeImages']),
      afterImages: _asStringList(json['afterImages']),
      thumbnailUrl: _asNullableString(json['thumbnailUrl']),
      isAnonymous: json['isAnonymous'] == true,
      status: ReportStatus.tryFromApiValue(json['status']?.toString()) ??
          ReportStatus.pending,
      priority: ReportPriority.tryFromApiValue(json['priority']?.toString()),
      progressPercent: _asInt(json['progressPercent']),
      upvoteCount: _asInt(json['upvoteCount']),
      hasUpvoted: json['hasUpvoted'] == true,
      rejectCode: _asNullableString(json['rejectCode']),
      rejectReason: _asNullableString(json['rejectReason']),
      rating: _asNullableInt(json['rating']),
      feedbackNote: _asNullableString(json['feedbackNote']),
      reopenReason: _asNullableString(json['reopenReason']),
      reopenImages: _asStringList(json['reopenImages']),
      reportType: ReportType.tryFromApiValue(json['reportType']?.toString()) ??
          ReportType.normal,
      urgentStatus: _asNullableString(json['urgentStatus']),
      categoryId: _asNullableInt(json['categoryId']),
      categoryName: _asNullableString(json['categoryName']),
      citizenId: _asNullableInt(json['citizenId']),
      citizenName: _asNullableString(json['citizenName']),
      assignedAgencyId: _asNullableInt(json['assignedAgencyId']),
      assignedAgencyCode: _asNullableString(json['assignedAgencyCode']),
      assignedAgencyName: _asNullableString(json['assignedAgencyName']),
      handledByUserId: _asNullableInt(json['handledByUserId']),
      handledByName: _asNullableString(json['handledByName']),
      startedAt: _asNullableDateTime(json['startedAt']),
      verifiedAt: _asNullableDateTime(json['verifiedAt']),
      dueDate: _asNullableDateTime(json['dueDate']),
      resolvedAt: _asNullableDateTime(json['resolvedAt']),
      createdAt: _asNullableDateTime(json['createdAt']) ?? DateTime.now(),
      logs: rawLogs is List
          ? rawLogs
              .whereType<Map<String, dynamic>>()
              .map(ReportLogItem.fromJson)
              .toList()
          : const [],
    );
  }
}

@immutable
class PaginationMeta {
  const PaginationMeta({
    this.page = 1,
    this.limit = 20,
    this.total = 0,
    this.totalPages = 1,
  });

  final int page;
  final int limit;
  final int total;
  final int totalPages;

  factory PaginationMeta.fromJson(Map<String, dynamic> json) => PaginationMeta(
        page: _asInt(json['page'], fallback: 1),
        limit: _asInt(json['limit'], fallback: 20),
        total: _asInt(json['total']),
        totalPages: _asInt(json['totalPages'], fallback: 1),
      );
}

@immutable
class MyReportsPage {
  const MyReportsPage({
    required this.items,
    required this.meta,
  });

  final List<ReportDetail> items;
  final PaginationMeta meta;

  factory MyReportsPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final rawMeta = json['meta'];
    return MyReportsPage(
      items: rawItems is List
          ? rawItems
              .whereType<Map<String, dynamic>>()
              .map(ReportDetail.fromJson)
              .toList()
          : const [],
      meta: rawMeta is Map<String, dynamic>
          ? PaginationMeta.fromJson(rawMeta)
          : PaginationMeta(
              total: rawItems is List ? rawItems.length : 0,
            ),
    );
  }
}

@immutable
class UpvoteResult {
  const UpvoteResult({
    required this.reportId,
    required this.upvoteCount,
    required this.hasUpvoted,
  });

  final int reportId;
  final int upvoteCount;
  final bool hasUpvoted;

  factory UpvoteResult.fromJson(Map<String, dynamic> json) => UpvoteResult(
        reportId: _asInt(json['reportId']),
        upvoteCount: _asInt(json['upvoteCount']),
        hasUpvoted: json['hasUpvoted'] == true,
      );
}

@immutable
class CreateReportRequest {
  const CreateReportRequest({
    required this.title,
    required this.description,
    required this.lat,
    required this.lng,
    required this.address,
    required this.categoryId,
    this.beforeImages = const [],
    this.thumbnailUrl,
    this.isAnonymous = false,
  });

  final String title;
  final String description;
  final double lat;
  final double lng;
  final String address;
  final int categoryId;
  final List<String> beforeImages;
  final String? thumbnailUrl;
  final bool isAnonymous;

  Map<String, dynamic> toJson() => {
        'title': title.trim(),
        'description': description.trim(),
        'lat': lat,
        'lng': lng,
        'address': address.trim(),
        'categoryId': categoryId,
        'beforeImages': beforeImages,
        if (thumbnailUrl != null && thumbnailUrl!.trim().isNotEmpty)
          'thumbnailUrl': thumbnailUrl!.trim(),
        'isAnonymous': isAnonymous,
      };
}

@immutable
class UpdateReportRequest {
  const UpdateReportRequest({
    this.title,
    this.description,
    this.lat,
    this.lng,
    this.address,
    this.categoryId,
    this.beforeImages,
    this.thumbnailUrl,
    this.clearThumbnailUrl = false,
    this.isAnonymous,
  });

  final String? title;
  final String? description;
  final double? lat;
  final double? lng;
  final String? address;
  final int? categoryId;
  final List<String>? beforeImages;
  final String? thumbnailUrl;
  final bool clearThumbnailUrl;
  final bool? isAnonymous;

  Map<String, dynamic> toJson() => {
        if (title != null) 'title': title!.trim(),
        if (description != null) 'description': description!.trim(),
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        if (address != null) 'address': address!.trim(),
        if (categoryId != null) 'categoryId': categoryId,
        if (beforeImages != null) 'beforeImages': beforeImages,
        if (clearThumbnailUrl)
          'thumbnailUrl': null
        else if (thumbnailUrl != null)
          'thumbnailUrl': thumbnailUrl!.trim(),
        if (isAnonymous != null) 'isAnonymous': isAnonymous,
      };
}
