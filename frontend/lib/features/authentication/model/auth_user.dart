import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../constants/domain_enums.dart';

part 'auth_user.freezed.dart';
part 'auth_user.g.dart';

@freezed
abstract class AuthUser with _$AuthUser {
  const factory AuthUser({
    required String id,
    @JsonKey(name: 'full_name') required String fullName,
    String? phone,
    String? email,
    @UserRoleConverter() required UserRole role,
    @JsonKey(name: 'agency_id') String? agencyId,
    @JsonKey(name: 'managed_ward') String? managedWard,
  }) = _AuthUser;

  factory AuthUser.fromJson(Map<String, Object?> json) =>
      _$AuthUserFromJson(json);

  /// Parses both NestJS camelCase/integer-id responses and legacy snake_case JSON.
  static AuthUser fromApiJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final rawFullName = json['fullName'] ?? json['full_name'] ?? '';
    final rawAgencyId = json['agencyId'] ?? json['agency_id'];
    final rawManagedWard = json['managedWard'] ?? json['managed_ward'];

    return AuthUser(
      id: rawId == null ? '' : rawId.toString(),
      fullName: rawFullName.toString(),
      phone: json['phone']?.toString(),
      email: json['email']?.toString(),
      role: UserRole.fromApiValue((json['role'] ?? 'citizen').toString()),
      agencyId: rawAgencyId?.toString(),
      managedWard: rawManagedWard?.toString(),
    );
  }
}
