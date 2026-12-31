import '../../../constants/domain_enums.dart';

class AgencyTaskItem {
  const AgencyTaskItem({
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
    required this.priority,
    this.progressPercent = 0,
    this.upvoteCount = 0,
    this.reportType = 'NORMAL',
    this.urgentStatus,
    this.categoryId = 0,
    this.categoryName,
    this.citizenName,
    this.citizenPhone,
    this.assignedAgencyId,
    this.assignedAgencyCode,
    this.assignedAgencyName,
    this.handledByUserId,
    this.handledByName,
    this.startedAt,
    this.dueDate,
    this.resolvedAt,
    this.createdAt,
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
  final String status;
  final String priority;
  final int progressPercent;
  final int upvoteCount;
  final String reportType;
  final String? urgentStatus;
  final int categoryId;
  final String? categoryName;
  final String? citizenName;
  final String? citizenPhone;
  final int? assignedAgencyId;
  final String? assignedAgencyCode;
  final String? assignedAgencyName;
  final int? handledByUserId;
  final String? handledByName;
  final DateTime? startedAt;
  final DateTime? dueDate;
  final DateTime? resolvedAt;
  final DateTime? createdAt;

  ReportStatus get statusEnum =>
      ReportStatus.tryFromApiValue(status) ?? ReportStatus.inProgress;

  ReportPriority get priorityEnum =>
      ReportPriority.tryFromApiValue(priority) ?? ReportPriority.medium;

  bool get isUrgent => reportType.toUpperCase() == 'URGENT';

  bool get isInProgress => status.toUpperCase() == 'IN_PROGRESS';

  bool get needsAcknowledge => isInProgress && handledByUserId == null;

  bool get isOverdue {
    final due = dueDate;
    if (due == null) return false;
    final upperStatus = status.toUpperCase();
    const nonOverdueStatuses = {
      'RESOLVED',
      'CLOSED',
      'REJECTED',
      'CANCELLED',
      'PENDING_VERIFICATION',
    };
    if (nonOverdueStatuses.contains(upperStatus)) return false;
    return due.isBefore(DateTime.now());
  }

  String? get displayThumbnail {
    if (thumbnailUrl != null && thumbnailUrl!.isNotEmpty) {
      return thumbnailUrl;
    }
    if (beforeImages.isNotEmpty) return beforeImages.first;
    if (afterImages.isNotEmpty) return afterImages.first;
    return null;
  }

  AgencyTaskItem copyWith({
    int? id,
    String? title,
    String? description,
    double? lat,
    double? lng,
    String? address,
    String? wardName,
    List<String>? beforeImages,
    List<String>? afterImages,
    String? thumbnailUrl,
    bool? isAnonymous,
    String? status,
    String? priority,
    int? progressPercent,
    int? upvoteCount,
    String? reportType,
    String? urgentStatus,
    int? categoryId,
    String? categoryName,
    String? citizenName,
    String? citizenPhone,
    int? assignedAgencyId,
    String? assignedAgencyCode,
    String? assignedAgencyName,
    int? handledByUserId,
    String? handledByName,
    DateTime? startedAt,
    DateTime? dueDate,
    DateTime? resolvedAt,
    DateTime? createdAt,
  }) {
    return AgencyTaskItem(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      address: address ?? this.address,
      wardName: wardName ?? this.wardName,
      beforeImages: beforeImages ?? this.beforeImages,
      afterImages: afterImages ?? this.afterImages,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      isAnonymous: isAnonymous ?? this.isAnonymous,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      progressPercent: progressPercent ?? this.progressPercent,
      upvoteCount: upvoteCount ?? this.upvoteCount,
      reportType: reportType ?? this.reportType,
      urgentStatus: urgentStatus ?? this.urgentStatus,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      citizenName: citizenName ?? this.citizenName,
      citizenPhone: citizenPhone ?? this.citizenPhone,
      assignedAgencyId: assignedAgencyId ?? this.assignedAgencyId,
      assignedAgencyCode: assignedAgencyCode ?? this.assignedAgencyCode,
      assignedAgencyName: assignedAgencyName ?? this.assignedAgencyName,
      handledByUserId: handledByUserId ?? this.handledByUserId,
      handledByName: handledByName ?? this.handledByName,
      startedAt: startedAt ?? this.startedAt,
      dueDate: dueDate ?? this.dueDate,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory AgencyTaskItem.fromJson(Map<String, dynamic> json) {
    return AgencyTaskItem(
      id: _asInt(json['id']),
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      lat: _asDouble(json['lat']),
      lng: _asDouble(json['lng']),
      address: json['address']?.toString() ?? '',
      wardName: _asNullableString(json['wardName']),
      beforeImages: _asStringList(json['beforeImages']),
      afterImages: _asStringList(json['afterImages']),
      thumbnailUrl: _asNullableString(json['thumbnailUrl']),
      isAnonymous: json['isAnonymous'] as bool? ?? false,
      status: json['status']?.toString() ?? 'IN_PROGRESS',
      priority: json['priority']?.toString() ?? 'MEDIUM',
      progressPercent: _asInt(json['progressPercent']).clamp(0, 100),
      upvoteCount: _asInt(json['upvoteCount']),
      reportType: json['reportType']?.toString() ?? 'NORMAL',
      urgentStatus: _asNullableString(json['urgentStatus']),
      categoryId: _asInt(json['categoryId']),
      categoryName: _asNullableString(json['categoryName']),
      citizenName: _asNullableString(json['citizenName']),
      citizenPhone: _asNullableString(json['citizenPhone']),
      assignedAgencyId: _asNullableInt(json['assignedAgencyId']),
      assignedAgencyCode: _asNullableString(json['assignedAgencyCode']),
      assignedAgencyName: _asNullableString(json['assignedAgencyName']),
      handledByUserId: _asNullableInt(json['handledByUserId']),
      handledByName: _asNullableString(json['handledByName']),
      startedAt: _parseDate(json['startedAt']),
      dueDate: _parseDate(json['dueDate']),
      resolvedAt: _parseDate(json['resolvedAt']),
      createdAt: _parseDate(json['createdAt']),
    );
  }
}

class AgencyTasksSummary {
  const AgencyTasksSummary({
    this.total = 0,
    this.unacknowledged = 0,
    this.inProgress = 0,
    this.pendingVerification = 0,
    this.overdue = 0,
  });

  final int total;
  final int unacknowledged;
  final int inProgress;
  final int pendingVerification;
  final int overdue;

  factory AgencyTasksSummary.fromJson(Map<String, dynamic> json) {
    return AgencyTasksSummary(
      total: _asInt(json['total']),
      unacknowledged: _asInt(json['unacknowledged']),
      inProgress: _asInt(json['inProgress']),
      pendingVerification: _asInt(json['pendingVerification']),
      overdue: _asInt(json['overdue']),
    );
  }
}

class AgencyTasksMeta {
  const AgencyTasksMeta({
    this.page = 1,
    this.limit = 20,
    this.total = 0,
    this.totalPages = 1,
  });

  final int page;
  final int limit;
  final int total;
  final int totalPages;

  factory AgencyTasksMeta.fromJson(Map<String, dynamic> json) {
    return AgencyTasksMeta(
      page: _asInt(json['page'], fallback: 1),
      limit: _asInt(json['limit'], fallback: 20),
      total: _asInt(json['total']),
      totalPages: _asInt(json['totalPages'], fallback: 1),
    );
  }
}

class AgencyTasksPage {
  const AgencyTasksPage({
    required this.items,
    required this.meta,
    required this.summary,
  });

  final List<AgencyTaskItem> items;
  final AgencyTasksMeta meta;
  final AgencyTasksSummary summary;

  factory AgencyTasksPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final rawMeta = json['meta'];
    final rawSummary = json['summary'];

    return AgencyTasksPage(
      items: rawItems is List
          ? rawItems
              .whereType<Map<String, dynamic>>()
              .map(AgencyTaskItem.fromJson)
              .toList()
          : const [],
      meta: rawMeta is Map<String, dynamic>
          ? AgencyTasksMeta.fromJson(rawMeta)
          : const AgencyTasksMeta(),
      summary: rawSummary is Map<String, dynamic>
          ? AgencyTasksSummary.fromJson(rawSummary)
          : const AgencyTasksSummary(),
    );
  }
}

class UploadedResolutionMedia {
  const UploadedResolutionMedia({
    required this.url,
    this.thumbnailUrl,
    this.mediaType,
    this.mimeType,
    this.size,
  });

  final String url;
  final String? thumbnailUrl;
  final String? mediaType;
  final String? mimeType;
  final int? size;

  factory UploadedResolutionMedia.fromJson(Map<String, dynamic> json) {
    return UploadedResolutionMedia(
      url: json['url']?.toString() ?? '',
      thumbnailUrl: _asNullableString(json['thumbnailUrl']),
      mediaType: _asNullableString(json['mediaType']),
      mimeType: _asNullableString(json['mimeType']),
      size: _asNullableInt(json['size']),
    );
  }
}

class ReturnTaskResult {
  const ReturnTaskResult({
    required this.id,
    required this.status,
    required this.returned,
  });

  final int id;
  final String status;
  final bool returned;

  factory ReturnTaskResult.fromJson(Map<String, dynamic> json) {
    return ReturnTaskResult(
      id: _asInt(json['id']),
      status: json['status']?.toString() ?? 'PENDING',
      returned: json['returned'] as bool? ?? true,
    );
  }
}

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

double _asDouble(dynamic value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

String? _asNullableString(dynamic value) {
  if (value == null) return null;
  final str = value.toString().trim();
  return str.isEmpty ? null : str;
}

List<String> _asStringList(dynamic value) {
  if (value is List) {
    return value
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }
  return const [];
}

DateTime? _parseDate(dynamic value) {
  if (value is DateTime) return value;
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value)?.toLocal();
  }
  return null;
}
