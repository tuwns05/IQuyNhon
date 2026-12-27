import 'package:dio/dio.dart';
import 'package:flutter_mvvm_riverpod/constants/domain_enums.dart';
import 'package:flutter_mvvm_riverpod/features/authentication/model/auth_user.dart';
import 'package:flutter_mvvm_riverpod/features/authentication/repository/authentication_repository.dart';
import 'package:flutter_mvvm_riverpod/features/common/local/token_storage.dart';
import 'package:flutter_mvvm_riverpod/features/common/remote/api_client.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeTokenStorage extends TokenStorage {
  _FakeTokenStorage() : super(const FlutterSecureStorage());

  String? accessToken;
  String? refreshToken;
  int clearedCount = 0;

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<void> saveAccessToken(String token) async {
    accessToken = token;
  }

  @override
  Future<void> saveRefreshToken(String token) async {
    refreshToken = token;
  }

  @override
  Future<void> clearTokens() async {
    accessToken = null;
    refreshToken = null;
    clearedCount += 1;
  }
}

class _FakeApiClient extends ApiClient {
  _FakeApiClient(TokenStorage tokenStorage)
      : super(baseUrl: 'http://localhost:3000/api', tokenStorage: tokenStorage);

  String? lastPath;
  dynamic lastData;
  Map<String, dynamic> nextResponse = const {};

  @override
  Future<T> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    lastPath = path;
    lastData = data;
    return nextResponse as T;
  }
}

void main() {
  group('AuthUser.fromApiJson', () {
    test('parses NestJS camelCase response with integer ids', () {
      final user = AuthUser.fromApiJson({
        'id': 7,
        'fullName': 'Cán bộ Môi trường',
        'phone': '0900000002',
        'email': 'env.staff@iquynhon.vn',
        'role': 'agency',
        'agencyId': 2,
        'managedWard': 'Quy Nhơn',
      });

      expect(user.id, '7');
      expect(user.fullName, 'Cán bộ Môi trường');
      expect(user.role, UserRole.agency);
      expect(user.agencyId, '2');
      expect(user.managedWard, 'Quy Nhơn');
    });

    test('parses legacy snake_case JSON', () {
      final user = AuthUser.fromApiJson({
        'id': 'u-1',
        'full_name': 'Người dân mẫu',
        'role': 'citizen',
        'agency_id': null,
        'managed_ward': null,
      });

      expect(user.id, 'u-1');
      expect(user.fullName, 'Người dân mẫu');
      expect(user.role, UserRole.citizen);
      expect(user.agencyId, isNull);
    });
  });

  group('AuthenticationRepository', () {
    late _FakeTokenStorage tokenStorage;
    late _FakeApiClient apiClient;
    late AuthenticationRepository repository;

    setUp(() {
      tokenStorage = _FakeTokenStorage();
      apiClient = _FakeApiClient(tokenStorage);
      repository = AuthenticationRepository(
        apiClient: apiClient,
        tokenStorage: tokenStorage,
      );
    });

    test('login sends identifier + password and stores tokens', () async {
      apiClient.nextResponse = {
        'success': true,
        'data': {
          'accessToken': 'acc-123',
          'refreshToken': 'ref-456',
          'user': {
            'id': 1,
            'fullName': 'Điều phối viên Quy Nhơn',
            'email': 'dispatcher@iquynhon.vn',
            'role': 'dispatcher',
          },
        },
      };

      final user = await repository.login(
        identifier: ' dispatcher@iquynhon.vn ',
        password: 'QuyNhon@123',
      );

      expect(apiClient.lastPath, '/auth/login');
      expect(apiClient.lastData, {
        'identifier': 'dispatcher@iquynhon.vn',
        'password': 'QuyNhon@123',
      });
      expect(tokenStorage.accessToken, 'acc-123');
      expect(tokenStorage.refreshToken, 'ref-456');
      expect(user.role, UserRole.dispatcher);
    });

    test('register sends NestJS camelCase RegisterDto without role field',
        () async {
      apiClient.nextResponse = {
        'success': true,
        'data': {
          'accessToken': 'acc-new',
          'refreshToken': 'ref-new',
          'user': {
            'id': 10,
            'fullName': 'Nguyễn Văn A',
            'phone': '0901234567',
            'role': 'citizen',
          },
        },
      };

      final user = await repository.register(
        fullName: 'Nguyễn Văn A',
        phone: '0901234567',
        password: 'Password@123',
        homeWard: 'Quy Nhơn Bắc',
      );

      expect(apiClient.lastPath, '/auth/register');
      expect(apiClient.lastData, {
        'fullName': 'Nguyễn Văn A',
        'phone': '0901234567',
        'password': 'Password@123',
        'homeWard': 'Quy Nhơn Bắc',
      });
      expect((apiClient.lastData as Map).containsKey('role'), isFalse);
      expect(user?.id, '10');
    });

    test('logout sends stored refreshToken and always clears local tokens',
        () async {
      tokenStorage.accessToken = 'acc-1';
      tokenStorage.refreshToken = 'ref-1';

      await repository.logout();

      expect(apiClient.lastPath, '/auth/logout');
      expect(apiClient.lastData, {'refreshToken': 'ref-1'});
      expect(tokenStorage.clearedCount, 1);
      expect(tokenStorage.accessToken, isNull);
    });
  });
}
