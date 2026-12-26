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
}
