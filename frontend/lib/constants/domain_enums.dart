import 'package:json_annotation/json_annotation.dart';

/// 6 phường/xã thuộc địa bàn TP. Quy Nhơn cũ (nay thuộc tỉnh Gia Lai).
const List<String> kQuyNhonWards = [
  'Quy Nhơn',
  'Quy Nhơn Đông',
  'Quy Nhơn Tây',
  'Quy Nhơn Nam',
  'Quy Nhơn Bắc',
  'Nhơn Châu',
];

/// Vai trò người dùng trong hệ thống phản ánh đô thị Quy Nhơn.
enum UserRole {
  citizen('citizen', 'Công dân'),
  dispatcher('dispatcher', 'Điều phối viên'),
  agency('agency', 'Đơn vị xử lý');

  const UserRole(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static UserRole fromApiValue(String value) {
    final normalized = value.trim().toLowerCase();
    return UserRole.values.firstWhere(
      (role) => role.apiValue == normalized,
      orElse: () => throw ArgumentError('Unknown UserRole: $value'),
    );
  }

  static UserRole? tryFromApiValue(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final normalized = value.trim().toLowerCase();
    for (final role in UserRole.values) {
      if (role.apiValue == normalized) return role;
    }
    return null;
  }
}

class UserRoleConverter implements JsonConverter<UserRole, String> {
  const UserRoleConverter();

  @override
  UserRole fromJson(String json) => UserRole.fromApiValue(json);

  @override
  String toJson(UserRole object) => object.apiValue;
}

/// 8 trạng thái vòng đời của một phản ánh đô thị (đồng bộ backend enums.ts).
enum ReportStatus {
  pending('PENDING', 'Chờ duyệt'),
  inProgress('IN_PROGRESS', 'Đang xử lý'),
  pendingVerification('PENDING_VERIFICATION', 'Chờ nghiệm thu'),
  resolved('RESOLVED', 'Đã xử lý'),
  closed('CLOSED', 'Đã đóng'),
  reopened('REOPENED', 'Mở lại'),
  rejected('REJECTED', 'Bị từ chối'),
  cancelled('CANCELLED', 'Đã hủy');

  const ReportStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static ReportStatus fromApiValue(String value) {
    final normalized = value.trim().toUpperCase();
    if (normalized == 'PENDING') return ReportStatus.pendingApproval;
    return ReportStatus.values.firstWhere(
      (status) => status.apiValue == normalized,
      orElse: () => throw ArgumentError('Unknown ReportStatus: $value'),
    );
  }

  static ReportStatus? tryFromApiValue(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final normalized = value.trim().toUpperCase();
    if (normalized == 'PENDING') return ReportStatus.pendingApproval;
    for (final status in ReportStatus.values) {
      if (status.apiValue == normalized) return status;
    }
    return null;
  }
}

class ReportStatusConverter implements JsonConverter<ReportStatus, String> {
  const ReportStatusConverter();

  @override
  ReportStatus fromJson(String json) => ReportStatus.fromApiValue(json);

  @override
  String toJson(ReportStatus object) => object.apiValue;
}

/// Mức độ ưu tiên của phản ánh.
enum ReportPriority {
  low('LOW', 'Thấp'),
  medium('MEDIUM', 'Trung bình'),
  high('HIGH', 'Cao');

  const ReportPriority(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static ReportPriority fromApiValue(String value) {
    final normalized = value.trim().toUpperCase();
    return ReportPriority.values.firstWhere(
      (priority) => priority.apiValue == normalized,
      orElse: () => throw ArgumentError('Unknown ReportPriority: $value'),
    );
  }

  static ReportPriority? tryFromApiValue(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final normalized = value.trim().toUpperCase();
    for (final priority in ReportPriority.values) {
      if (priority.apiValue == normalized) return priority;
    }
    return null;
  }
}

class ReportPriorityConverter implements JsonConverter<ReportPriority, String> {
  const ReportPriorityConverter();

  @override
  ReportPriority fromJson(String json) => ReportPriority.fromApiValue(json);

  @override
  String toJson(ReportPriority object) => object.apiValue;
}

/// 7 đơn vị xử lý sự cố đô thị & cứu hộ tại Quy Nhơn (đồng bộ backend enums.ts).
enum AgencyCode {
  env('ENV', 'Môi trường đô thị'),
  traffic('TRAFFIC', 'Giao thông và hạ tầng đường bộ'),
  lighting('LIGHTING', 'Chiếu sáng công cộng'),
  water('WATER', 'Cấp thoát nước đô thị'),
  greenery('GREENERY', 'Cây xanh công viên'),
  urbanOrder('URBAN_ORDER', 'Trật tự đô thị'),
  rescue('RESCUE', 'Đội cứu hộ phường/xã');

  const AgencyCode(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static AgencyCode fromApiValue(String value) {
    final normalized = value.trim().toUpperCase();
    return AgencyCode.values.firstWhere(
      (code) => code.apiValue == normalized,
      orElse: () => throw ArgumentError('Unknown AgencyCode: $value'),
    );
  }

  static AgencyCode? tryFromApiValue(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final normalized = value.trim().toUpperCase();
    for (final code in AgencyCode.values) {
      if (code.apiValue == normalized) return code;
    }
    return null;
  }
}

class AgencyCodeConverter implements JsonConverter<AgencyCode, String> {
  const AgencyCodeConverter();

  @override
  AgencyCode fromJson(String json) => AgencyCode.fromApiValue(json);

  @override
  String toJson(AgencyCode object) => object.apiValue;
}

/// Phân loại phản ánh thường / khẩn cấp.
enum ReportType {
  normal('NORMAL', 'Thường'),
  urgent('URGENT', 'Khẩn cấp');

  const ReportType(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static ReportType fromApiValue(String value) {
    final normalized = value.trim().toUpperCase();
    return ReportType.values.firstWhere(
      (type) => type.apiValue == normalized,
      orElse: () => throw ArgumentError('Unknown ReportType: $value'),
    );
  }

  static ReportType? tryFromApiValue(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final normalized = value.trim().toUpperCase();
    for (final type in ReportType.values) {
      if (type.apiValue == normalized) return type;
    }
    return null;
  }
}
