# Backend — NestJS Modular Architecture
https://github.com/namanh11611/flutter_mvvm_riverpod.git
Backend được xây dựng trên **NestJS (TypeScript, ESM)** theo kiến trúc **Modular Monolith**, tách biệt rõ giữa tầng hạ tầng dùng chung (`common/`, `config/`, `database/`) và các module nghiệp vụ độc lập (`modules/`).

---

## 1. Tổng quan kiến trúc

- **Lớp hạ tầng dùng chung:**
  - `common/`: guards, decorators, filters, interceptors tái sử dụng toàn ứng dụng.
  - `config/`: đọc và validate biến môi trường tập trung.
  - `database/`: cấu hình kết nối DB, migrations và dữ liệu mẫu (`seeds/`).
- **Lớp nghiệp vụ (`modules/`):** Mỗi miền nghiệp vụ (domain) nằm trong một NestJS Module độc lập. Giao tiếp giữa các module thông qua `exports` rõ ràng hoặc sự kiện (`events/`) để giảm phụ thuộc chéo.
- **Module trung tâm (`reports/`):** Minh họa cấu trúc phân lớp đầy đủ gồm `controller`, `service`, `repository`, `policy` (quy tắc chuyển trạng thái), `dto/`, `entities/` và `events/`.

---

## 2. Cây thư mục dự án

### Thư mục gốc (`backend/`)

```text
backend/
├── src/                    # Mã nguồn chính của ứng dụng
├── test/                   # Kiểm thử e2e (vitest)
├── .gitignore              # Các file/thư mục bỏ qua khi commit Git
├── .oxlintrc.json          # Cấu hình linter (oxlint)
├── .prettierrc             # Cấu hình format code
├── nest-cli.json           # Cấu hình NestJS CLI
├── package.json            # Dependencies và scripts
├── tsconfig.json           # Cấu hình TypeScript (module: nodenext)
├── tsconfig.build.json     # Cấu hình build TypeScript
├── vitest.config.ts        # Cấu hình unit test
├── vitest.config.e2e.ts    # Cấu hình e2e test
└── README.md               # Tài liệu dự án
```

### Chi tiết bên trong `src/`

```text
src/
├── main.ts                         # Điểm khởi chạy ứng dụng NestJS
├── app.module.ts                   # Root module tổng hợp toàn bộ module
├── app.controller.ts               # Endpoint health/hello mặc định
├── app.service.ts                  # Service mặc định cho AppController
├── app.controller.spec.ts          # Unit test mặc định
├── common/                         # Thành phần dùng chung toàn app
│   ├── decorators/                 # Custom decorators (CurrentUser, Roles...)
│   ├── filters/                    # Global exception filters
│   ├── guards/                     # Auth & authorization guards
│   └── interceptors/               # Transform response, logging interceptors
├── config/
│   └── app.config.ts               # Đọc biến môi trường (sẵn sàng tích hợp @nestjs/config)
├── database/
│   ├── database.module.ts          # Cấu hình kết nối DB
│   ├── migrations/                 # Script migration cơ sở dữ liệu
│   └── seeds/                      # Dữ liệu khởi tạo mẫu (seed)
└── modules/
    ├── auth/
    │   └── auth.module.ts          # Đăng nhập, JWT, refresh token
    ├── users/
    │   └── users.module.ts         # Tài khoản, vai trò, địa bàn phụ trách
    ├── categories/
    │   └── categories.module.ts    # Danh mục sự cố
    ├── reports/                    # Nghiệp vụ chính (module tham chiếu đầy đủ)
    │   ├── dto/                    # Request/Response DTOs & validation
    │   ├── entities/
    │   │   └── report.entity.ts    # Entity & enum ReportStatus
    │   ├── events/                 # Domain events phát ra khi báo cáo thay đổi
    │   ├── reports.controller.ts   # Định nghĩa REST endpoints
    │   ├── reports.service.ts      # Điều phối logic nghiệp vụ
    │   ├── reports.repository.ts   # Truy xuất dữ liệu (stub sẵn sàng gắn ORM)
    │   ├── report-status.policy.ts # Quy tắc chuyển đổi trạng thái hợp lệ
    │   └── reports.module.ts       # Khai báo và export các thành phần của module
    ├── feed/
    │   └── feed.module.ts          # Bảng tin, upvote, bản đồ
    ├── media/
    │   └── media.module.ts         # Upload ảnh/video
    ├── geo/
    │   └── geo.module.ts           # Chuyển đổi tọa độ → phường/xã
    ├── notifications/
    │   └── notifications.module.ts # Thông báo đẩy
    └── jobs/
        └── jobs.module.ts          # Tác vụ nền (nhắc hạn, tự đóng hồ sơ)
```

---

## 3. Giải thích chi tiết từng thư mục & module

### Hạ tầng & Khởi chạy

| Đường dẫn | Vai trò & Trách nhiệm |
| --- | --- |
| `src/main.ts` | Đọc config từ `loadAppConfig()`, tạo Nest app và lắng nghe cổng (`PORT`). Vị trí gắn global prefix, `ValidationPipe`, CORS, filters, interceptors và Swagger. |
| `src/app.module.ts` | Module gốc import `DatabaseModule` và toàn bộ 9 module nghiệp vụ. |
| `src/common/decorators/` | Custom decorators như `@CurrentUser()`, `@Roles()`, `@Public()`. |
| `src/common/filters/` | Exception filter chuẩn hóa cấu trúc JSON khi có lỗi. |
| `src/common/guards/` | Guard xác thực JWT và phân quyền theo vai trò/địa bàn. |
| `src/common/interceptors/` | Interceptor ghi log, đo thời gian xử lý hoặc format response thống nhất. |
| `src/config/` | Khai báo và validate biến môi trường (sẵn sàng nâng cấp với `@nestjs/config` + Joi/Zod). |
| `src/database/` | Module kết nối DB cùng thư mục `migrations/` và `seeds/`. |

### Các module nghiệp vụ (`src/modules/`)

| Module | Vai trò |
| --- | --- |
| `auth/` | Xác thực người dùng: đăng nhập, cấp/xác minh JWT, refresh token, đăng xuất. |
| `users/` | Quản lý tài khoản, vai trò (người dân, cán bộ, admin) và địa bàn phụ trách. |
| `categories/` | Quản lý danh mục sự cố, cấu hình mức độ ưu tiên/SLA. |
| `reports/` | Nghiệp vụ trung tâm: tiếp nhận, tra cứu, phân công và xử lý vòng đời báo cáo sự cố. |
| `feed/` | Bảng tin cộng đồng, thao tác upvote và truy vấn dữ liệu hiển thị bản đồ. |
| `media/` | Upload, kiểm tra định dạng/kích thước và lưu trữ ảnh/video (S3/MinIO/Cloudinary). |
| `geo/` | Reverse geocoding: ánh xạ tọa độ (`lat`, `lng`) sang đơn vị hành chính (phường/xã). |
| `notifications/` | Gửi thông báo đẩy (FCM/APNs) và lắng nghe sự kiện thay đổi trạng thái. |
| `jobs/` | Tác vụ định kỳ/nền: nhắc hạn xử lý SLA, tự động đóng hồ sơ quá hạn xác nhận. |

### Cấu trúc bên trong `src/modules/reports/`

| Đường dẫn | Trách nhiệm |
| --- | --- |
| `dto/` | Chứa `CreateReportDto`, `UpdateReportStatusDto`, query filter DTOs. |
| `entities/report.entity.ts` | Định nghĩa mô hình dữ liệu `ReportEntity` và enum `ReportStatus`. |
| `events/` | Định nghĩa domain events (ví dụ: `ReportCreatedEvent`, `ReportStatusChangedEvent`). |
| `reports.controller.ts` | Nhận HTTP request, validate đầu vào qua DTO và gọi `ReportsService`. |
| `reports.service.ts` | Xử lý luồng nghiệp vụ, kiểm tra policy, gọi repository và phát sự kiện. |
| `reports.repository.ts` | Đóng gói toàn bộ truy vấn database/ORM, giúp service không phụ thuộc trực tiếp vào ORM. |
| `report-status.policy.ts` | Tách riêng quy tắc chuyển đổi trạng thái hợp lệ (`PENDING → IN_PROGRESS → RESOLVED → CLOSED`, v.v.). |
| `reports.module.ts` | Gom controller, providers và export các thành phần cần thiết cho module khác. |

---

## 4. Luồng dữ liệu, thêm module mới & các lệnh chạy

### Luồng xử lý request

```text
HTTP Request
    │  (Guards → Interceptors → ValidationPipe/DTO)
    ▼
ReportsController
    │
    ▼
ReportsService ──> ReportStatusPolicy (kiểm tra quy tắc nghiệp vụ)
    │
    ├──> ReportsRepository ──> Database
    └──> Domain Events (./events/) ──> Notifications / Feed / Jobs
```

### Quy tắc thêm module mới

1. Tạo thư mục `src/modules/<ten-module>/` với `<ten-module>.module.ts` (và theo mẫu `reports/` khi module có nghiệp vụ phức tạp).
2. Mọi relative import trong dự án ESM (`"module": "nodenext"`) **bắt buộc có đuôi `.js`** (ví dụ: `import { FooService } from './foo.service.js';`).
3. Không dùng `import type` cho các class được NestJS inject qua constructor.
4. Import module mới vào `imports` trong `src/app.module.ts`.
5. Tránh phụ thuộc vòng (circular dependency): ưu tiên giao tiếp qua sự kiện (`events/`) cho các tác vụ phụ như gửi thông báo hoặc cập nhật feed.

### Các lệnh cơ bản

```bash
# Chạy môi trường phát triển (watch mode)
npm run start:dev

# Build production
npm run build

# Kiểm tra lint (oxlint type-aware)
npm run lint

# Chạy unit tests
npm run test

# Chạy e2e tests
npm run test:e2e
```
