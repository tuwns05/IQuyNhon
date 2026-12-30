import '../../../constants/domain_enums.dart';

/// Lý do từ chối phản ánh không hợp lệ (khớp REJECT_CODES backend).
enum RejectCode {
  spam('SPAM', 'Tin rác / Spam'),
  duplicate('DUPLICATE', 'Trùng lặp phản ánh khác'),
  falseInfo('FALSE_INFO', 'Thông tin sai sự thật'),
  noEvidence('NO_EVIDENCE', 'Thiếu bằng chứng / ảnh mờ');

  const RejectCode(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static RejectCode fromApiValue(String value) {
    final normalized = value.trim().toUpperCase();
    return RejectCode.values.firstWhere(
      (c) => c.apiValue == normalized,
      orElse: () => RejectCode.falseInfo,
    );
  }
}

class DashboardSummary {
  const DashboardSummary({
    required this.total,
    required this.pending,
    required this.inProgress,
    required this.pendingVerification,
    required this.resolved,
    required this.closed,
    required this.reopened,
    required this.rejected,
    required this.cancelled,
    required this.overdue,
    required this.urgentPending,
    required this.duplicateFlagged,
  });

  final int total;
  final int pending;
  final int inProgress;
  final int pendingVerification;
  final int resolved;
  final int closed;
  final int reopened;
  final int rejected;
  final int cancelled;
  final int overdue;
  final int urgentPending;
  final int duplicateFlagged;

  int get completedTotal => resolved + closed;

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    return DashboardSummary(
      total: _asInt(json['total']),
      pending: _asInt(json['pending']),
      inProgress: _asInt(json['inProgress']),
      pendingVerification: _asInt(json['pendingVerification']),
      resolved: _asInt(json['resolved']),
      closed: _asInt(json['closed']),
      reopened: _asInt(json['reopened']),
      rejected: _asInt(json['rejected']),
      cancelled: _asInt(json['cancelled']),
      overdue: _asInt(json['overdue']),
      urgentPending: _asInt(json['urgentPending']),
      duplicateFlagged: _asInt(json['duplicateFlagged']),
    );
  }
}

class AgencyPerformanceStat {
  const AgencyPerformanceStat({
    required this.agencyId,
    required this.code,
    required this.name,
    this.hotline,
    required this.isActive,
    required this.totalAssigned,
    required this.inProgress,
    required this.pendingVerification,
    required this.resolved,
    required this.closed,
    required this.reopened,
    required this.overdue,
    required this.onTimeCompleted,
    required this.onTimeRate,
  });

  final int agencyId;
  final String code;
  final String name;
  final String? hotline;
  final bool isActive;
  final int totalAssigned;
  final int inProgress;
  final int pendingVerification;
  final int resolved;
  final int closed;
  final int reopened;
  final int overdue;
  final int onTimeCompleted;
  final int onTimeRate;

  int get completedTotal => resolved + closed;

  factory AgencyPerformanceStat.fromJson(Map<String, dynamic> json) {
    return AgencyPerformanceStat(
      agencyId: _asInt(json['agencyId']),
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      hotline: json['hotline']?.toString(),
      isActive: json['isActive'] as bool? ?? true,
      totalAssigned: _asInt(json['totalAssigned']),
      inProgress: _asInt(json['inProgress']),
      pendingVerification: _asInt(json['pendingVerification']),
      resolved: _asInt(json['resolved']),
      closed: _asInt(json['closed']),
      reopened: _asInt(json['reopened']),
      overdue: _asInt(json['overdue']),
      onTimeCompleted: _asInt(json['onTimeCompleted']),
      onTimeRate: _asInt(json['onTimeRate']),
    );
  }
}

class DispatcherDashboardData {
  const DispatcherDashboardData({
    required this.summary,
    required this.agencies,
  });

  final DashboardSummary summary;
  final List<AgencyPerformanceStat> agencies;

  factory DispatcherDashboardData.fromJson(Map<String, dynamic> json) {
    final summaryMap = json['summary'] is Map<String, dynamic>
        ? json['summary'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final rawAgencies = json['agencies'] is List
        ? json['agencies'] as List
        : const [];

    return DispatcherDashboardData(
      summary: DashboardSummary.fromJson(summaryMap),
      agencies: rawAgencies
          .whereType<Map<String, dynamic>>()
          .map(AgencyPerformanceStat.fromJson)
          .toList(),
    );
  }
}

class NearbyDuplicateReport {
  const NearbyDuplicateReport({
    required this.id,
    required this.title,
    required this.address,
    required this.status,
    required this.distanceMeters,
    this.createdAt,
  });

  final int id;
  final String title;
  final String address;
  final String status;
  final int distanceMeters;
  final DateTime? createdAt;

  String get statusLabel {
    final parsed = ReportStatus.tryFromApiValue(status);
    return parsed?.label ?? status;
  }

  factory NearbyDuplicateReport.fromJson(Map<String, dynamic> json) {
    return NearbyDuplicateReport(
      id: _asInt(json['id']),
      title: json['title']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      status: json['status']?.toString() ?? 'PENDING',
      distanceMeters: _asInt(json['distanceMeters']),
      createdAt: _parseDate(json['createdAt']),
    );
  }
}

class DispatcherReportItem {
  const DispatcherReportItem({
    required this.id,
    required this.title,
    required this.description,
    required this.lat,
    required this.lng,
    required this.address,
    this.wardName,
    required this.beforeImages,
    required this.afterImages,
    this.thumbnailUrl,
    required this.isAnonymous,
    required this.status,
    required this.priority,
    required this.progressPercent,
    required this.upvoteCount,
    this.rejectCode,
    this.rejectReason,
    required this.reportType,
    this.urgentStatus,
    required this.categoryId,
    this.categoryName,
    this.defaultAgencyId,
    required this.citizenId,
    this.citizenName,
    this.citizenPhone,
    this.assignedAgencyId,
    this.assignedAgencyCode,
    this.assignedAgencyName,
    this.startedAt,
    this.verifiedAt,
    this.dueDate,
    this.resolvedAt,
    this.createdAt,
    required this.duplicateCount,
    required this.duplicateReports,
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
  final String? rejectCode;
  final String? rejectReason;
  final String reportType;
  final String? urgentStatus;
  final int categoryId;
  final String? categoryName;
  final int? defaultAgencyId;
  final int citizenId;
  final String? citizenName;
  final String? citizenPhone;
  final int? assignedAgencyId;
  final String? assignedAgencyCode;
  final String? assignedAgencyName;
  final DateTime? startedAt;
  final DateTime? verifiedAt;
  final DateTime? dueDate;
  final DateTime? resolvedAt;
  final DateTime? createdAt;
  final int duplicateCount;
  final List<NearbyDuplicateReport> duplicateReports;

  bool get isUrgent => reportType.toUpperCase() == 'URGENT';
  bool get hasDuplicates => duplicateCount > 0;

  ReportPriority get priorityEnum =>
      ReportPriority.tryFromApiValue(priority) ?? ReportPriority.medium;

  ReportStatus get statusEnum =>
      ReportStatus.tryFromApiValue(status) ?? ReportStatus.pendingApproval;

  factory DispatcherReportItem.fromJson(Map<String, dynamic> json) {
    return DispatcherReportItem(
      id: _asInt(json['id']),
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      lat: _asDouble(json['lat']),
      lng: _asDouble(json['lng']),
      address: json['address']?.toString() ?? '',
      wardName: json['wardName']?.toString(),
      beforeImages: _asStringList(json['beforeImages']),
      afterImages: _asStringList(json['afterImages']),
      thumbnailUrl: json['thumbnailUrl']?.toString(),
      isAnonymous: json['isAnonymous'] as bool? ?? false,
      status: json['status']?.toString() ?? 'PENDING',
      priority: json['priority']?.toString() ?? 'MEDIUM',
      progressPercent: _asInt(json['progressPercent']),
      upvoteCount: _asInt(json['upvoteCount']),
      rejectCode: json['rejectCode']?.toString(),
      rejectReason: json['rejectReason']?.toString(),
      reportType: json['reportType']?.toString() ?? 'NORMAL',
      urgentStatus: json['urgentStatus']?.toString(),
      categoryId: _asInt(json['categoryId']),
      categoryName: json['categoryName']?.toString(),
      defaultAgencyId: _asNullableInt(json['defaultAgencyId']),
      citizenId: _asInt(json['citizenId']),
      citizenName: json['citizenName']?.toString(),
      citizenPhone: json['citizenPhone']?.toString(),
      assignedAgencyId: _asNullableInt(json['assignedAgencyId']),
      assignedAgencyCode: json['assignedAgencyCode']?.toString(),
      assignedAgencyName: json['assignedAgencyName']?.toString(),
      startedAt: _parseDate(json['startedAt']),
      verifiedAt: _parseDate(json['verifiedAt']),
      dueDate: _parseDate(json['dueDate']),
      resolvedAt: _parseDate(json['resolvedAt']),
      createdAt: _parseDate(json['createdAt']),
      duplicateCount: _asInt(json['duplicateCount']),
      duplicateReports: (json['duplicateReports'] is List
              ? json['duplicateReports'] as List
              : const [])
          .whereType<Map<String, dynamic>>()
          .map(NearbyDuplicateReport.fromJson)
          .toList(),
    );
  }
}

class AgencyItem {
  const AgencyItem({
    required this.id,
    required this.code,
    required this.name,
    this.hotline,
    required this.isActive,
  });

  final int id;
  final String code;
  final String name;
  final String? hotline;
  final bool isActive;

  factory AgencyItem.fromJson(Map<String, dynamic> json) {
    return AgencyItem(
      id: _asInt(json['id']),
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      hotline: json['hotline']?.toString(),
      isActive: json['isActive'] as bool? ?? true,
    );
  }
}

class CategoryItem {
  const CategoryItem({
    required this.id,
    required this.name,
    this.defaultAgencyId,
    this.defaultAgencyCode,
    this.defaultAgencyName,
  });

  final int id;
  final String name;
  final int? defaultAgencyId;
  final String? defaultAgencyCode;
  final String? defaultAgencyName;

  factory CategoryItem.fromJson(Map<String, dynamic> json) {
    final agency = json['defaultAgency'];
    int? agencyId = _asNullableInt(json['defaultAgencyId']);
    String? agencyCode;
    String? agencyName;
    if (agency is Map<String, dynamic>) {
      agencyId ??= _asNullableInt(agency['id']);
      agencyCode = agency['code']?.toString();
      agencyName = agency['name']?.toString();
    } else {
      agencyCode = json['defaultAgencyCode']?.toString();
      agencyName = json['defaultAgencyName']?.toString();
    }

    return CategoryItem(
      id: _asInt(json['id']),
      name: json['name']?.toString() ?? '',
      defaultAgencyId: agencyId,
      defaultAgencyCode: agencyCode,
      defaultAgencyName: agencyName,
    );
  }
}

class StaffUserItem {
  const StaffUserItem({
    required this.id,
    required this.fullName,
    this.phone,
    this.email,
    required this.role,
    this.agencyId,
    this.agencyCode,
    this.agencyName,
    this.managedWard,
    this.homeWard,
    required this.isActive,
    this.createdAt,
  });

  final int id;
  final String fullName;
  final String? phone;
  final String? email;
  final String role;
  final int? agencyId;
  final String? agencyCode;
  final String? agencyName;
  final String? managedWard;
  final String? homeWard;
  final bool isActive;
  final DateTime? createdAt;

  String get roleLabel {
    final parsed = UserRole.tryFromApiValue(role);
    return parsed?.label ?? role;
  }

  factory StaffUserItem.fromJson(Map<String, dynamic> json) {
    final agency = json['agency'];
    String? agencyCode = json['agencyCode']?.toString();
    String? agencyName = json['agencyName']?.toString();
    int? agencyId = _asNullableInt(json['agencyId']);
    if (agency is Map<String, dynamic>) {
      agencyId ??= _asNullableInt(agency['id']);
      agencyCode ??= agency['code']?.toString();
      agencyName ??= agency['name']?.toString();
    }

    return StaffUserItem(
      id: _asInt(json['id']),
      fullName: json['fullName']?.toString() ?? '',
      phone: json['phone']?.toString(),
      email: json['email']?.toString(),
      role: json['role']?.toString() ?? 'agency',
      agencyId: agencyId,
      agencyCode: agencyCode,
      agencyName: agencyName,
      managedWard: json['managedWard']?.toString(),
      homeWard: json['homeWard']?.toString(),
      isActive: json['isActive'] as bool? ?? true,
      createdAt: _parseDate(json['createdAt']),
    );
  }
}

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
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

List<String> _asStringList(dynamic value) {
  if (value is List) {
    return value.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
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
