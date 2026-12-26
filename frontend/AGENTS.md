# AGENTS.md

Ứng dụng Flutter **"Phản ánh vấn đề đô thị – Khu vực Quy Nhơn"** (Flutter 3.50+, Material 3) sử dụng kiến trúc **MVVM + Riverpod 3** kết nối **Backend REST API tự viết** (`Dio` + JWT).

## Stack

- **State management & DI:** Riverpod 3 (`flutter_riverpod`, `riverpod_annotation` + `riverpod_generator`)
- **Routing:** GoRouter (`lib/routing/router.dart`, `lib/routing/routes.dart`), tự động điều hướng theo `authStateProvider` & `UserRole`
- **Networking:** `dio` + `AuthInterceptor` (`Authorization: Bearer <access_token>`) + hook xử lý `401`
- **Secure Storage:** `flutter_secure_storage` (`lib/features/common/local/token_storage.dart`)
- **Local Cache / Prefs:** `sqflite`, `shared_preferences`
- **Models & Serialization:** `freezed` + `json_serializable`
- **Environment:** `envied` (`API_BASE_URL`, `APP_ENV` trong `.env` / `.env.example`)
- **Ngôn ngữ giao diện:** Chỉ tiếng Việt (gom tại `lib/constants/app_strings.dart`, không dùng `easy_localization`)

## Domain Constants (`lib/constants/domain_enums.dart`)

- **`UserRole` (3 vai trò):**
  - `citizen` (`'citizen'` — Công dân) → `/citizen`
  - `dispatcher` (`'dispatcher'` — Điều phối viên) → `/dispatcher`
  - `agency` (`'agency'` — Đơn vị xử lý) → `/officer`
- **`ReportStatus` (9 trạng thái):**
  - `PENDING_APPROVAL`, `CANCELLED`, `REJECTED`, `IN_PROGRESS`, `RETURNED`, `PENDING_VERIFICATION`, `RESOLVED`, `REOPENED`, `CLOSED`
- **`ReportPriority` (3 mức):**
  - `LOW`, `MEDIUM`, `HIGH`
- **`AgencyCode` (6 đơn vị Quy Nhơn):**
  - `ENV`, `TRAFFIC`, `LIGHTING`, `WATER`, `GREENERY`, `URBAN_ORDER`

## Commands

```sh
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # sau khi sửa freezed / riverpod / envied
flutter analyze
flutter test
```

## Project structure

```text
lib/
  constants/        # app_strings.dart, assets.dart, constants.dart, database_constants.dart, domain_enums.dart
  environment/      # env.dart (envied: API_BASE_URL, APP_ENV)
  extensions/       # build_context_extension.dart, date_time_extension.dart, iterable_extension.dart, string_extension.dart
  features/
    authentication/ # AuthUser, AuthenticationRepository (/auth/*), AuthViewModel, SignInScreen, RegisterScreen
    citizen/        # Bảng tin cộng đồng, Phản ánh của tôi, Tạo phản ánh
    common/         # local (token_storage, database_provider), remote (api_client, auth_interceptor), ui (shared widgets/providers)
    dispatcher/     # Dashboard KPI, Hàng đợi kiểm duyệt, Quản trị
    field_officer/  # Nhiệm vụ được giao, Tác nghiệp hiện trường
    profile/        # Thông tin tài khoản, đổi Dark/Light theme, Đăng xuất
    report_detail/  # Chi tiết phản ánh & Timeline report_logs (/reports/:id)
  routing/          # routes.dart, router.dart (role-based redirect)
  theme/            # app_colors.dart, app_theme.dart
  utils/            # database_helper.dart, global_loading.dart, provider_observer.dart, utils.dart, validator.dart
  main.dart         # Khởi chạy ProviderScope & MaterialApp.router
```

## Conventions

- Theo sát mô hình MVVM + feature-first: `model/`, `repository/`, `ui/state/`, `ui/view_model/`, `ui/widgets/`.
- Mọi gọi API đi qua `apiClientProvider` (`Dio` + `AuthInterceptor`); không tự khởi tạo `Dio` rời rạc trong màn hình hoặc repository.
- Không lưu JWT token trong `SharedPreferences`; luôn dùng `tokenStorageProvider` (`FlutterSecureStorage`).
- Mọi chuỗi hiển thị cho người dùng viết tiếng Việt, gom tại `lib/constants/app_strings.dart`.
- Text styles lấy từ `lib/theme/app_theme.dart` (ví dụ `AppTheme.title16`, `AppTheme.body14`).
- Màu nền và màu chữ lấy từ `lib/extensions/build_context_extension.dart` và `lib/theme/app_colors.dart`.
- Padding, margin và spacing là bội số của 8 (`8`, `16`, `24`, `32`).
- Giữ widget nhỏ gọn, ưu tiên `const` constructor.
- Không dùng hoặc tái tích hợp Supabase, Google/Apple Sign-In, RevenueCat/IAP hoặc `easy_localization`.
