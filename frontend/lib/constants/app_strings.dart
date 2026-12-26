class AppStrings {
  AppStrings._();

  // App
  static const String appTitle = 'Phản ánh đô thị Quy Nhơn';
  static const String appSubtitle =
      'Kết nối người dân và chính quyền trong xử lý sự cố đô thị';

  // Common
  static const String confirm = 'Xác nhận';
  static const String cancel = 'Hủy';
  static const String noData = 'Chưa có dữ liệu';
  static const String offline = 'Không có kết nối mạng';
  static const String unexpectedErrorOccurred =
      'Đã xảy ra lỗi không mong muốn. Vui lòng thử lại.';
  static const String cannotOpenUrl = 'Không thể mở liên kết';
  static const String timeoutError = 'Kết nối quá thời gian. Vui lòng thử lại.';
  static const String noInternetError =
      'Không có kết nối internet. Vui lòng kiểm tra mạng.';
  static const String requestCancelledError = 'Yêu cầu đã bị hủy.';
  static const String unauthorizedError =
      'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';
  static const String forbiddenError =
      'Bạn không có quyền thực hiện thao tác này.';
  static const String notFoundError = 'Không tìm thấy dữ liệu yêu cầu.';
  static const String serverError = 'Lỗi máy chủ. Vui lòng thử lại sau.';
  static const String unknownError = 'Có lỗi xảy ra. Vui lòng thử lại.';
  static const String invalidRequestError = 'Dữ liệu gửi lên không hợp lệ.';

  // Validators
  static const String validatorRequiredField = 'Trường này không được để trống';
  static const String validatorInvalidEmailOrPhone =
      'Email hoặc số điện thoại không hợp lệ';
  static const String validatorInvalidEmail = 'Email không hợp lệ';
  static const String validatorInvalidPhone =
      'Số điện thoại không hợp lệ (10 số, bắt đầu bằng 0)';
  static const String validatorPasswordMinLength =
      'Mật khẩu phải có ít nhất 6 ký tự';
  static const String validatorPasswordNotMatch =
      'Mật khẩu xác nhận không khớp';
  static const String validatorRequirePhoneOrEmail =
      'Vui lòng nhập ít nhất số điện thoại hoặc email';

  // Authentication
  static const String signIn = 'Đăng nhập';
  static const String register = 'Đăng ký';
  static const String signInSubtitle =
      'Đăng nhập bằng số điện thoại hoặc email để tiếp tục';
  static const String registerSubtitle =
      'Tạo tài khoản công dân để gửi và theo dõi phản ánh';
  static const String identifierLabel = 'Số điện thoại hoặc Email';
  static const String fullNameLabel = 'Họ và tên';
  static const String phoneLabel = 'Số điện thoại';
  static const String emailOptionalLabel = 'Email (tùy chọn)';
  static const String passwordLabel = 'Mật khẩu';
  static const String confirmPasswordLabel = 'Xác nhận mật khẩu';
  static const String noAccountYet = 'Chưa có tài khoản?';
  static const String alreadyHaveAccount = 'Đã có tài khoản?';
  static const String citizenDefaultRoleNote =
      'Tài khoản đăng ký mới sẽ mặc định có vai trò Công dân.';
  static const String registerSuccess = 'Đăng ký tài khoản thành công.';
  static const String sessionExpired =
      'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';

  // Profile & Appearances
  static const String profile = 'Tài khoản';
  static const String general = 'Cài đặt chung';
  static const String appearances = 'Giao diện';
  static const String themeAuto = 'Tự động theo hệ thống';
  static const String themeLight = 'Chế độ sáng';
  static const String themeDark = 'Chế độ tối';
  static const String logOut = 'Đăng xuất';
  static const String logOutTitle = 'Đăng xuất tài khoản';
  static const String logOutMessage =
      'Bạn có chắc chắn muốn đăng xuất khỏi ứng dụng không?';
  static const String managedWardLabel = 'Địa bàn phụ trách';
  static const String agencyLabel = 'Đơn vị';
  static const String versionPrefix = 'Phiên bản';
  static const String defaultUserName = 'Người dùng';

  // Citizen Navigation & Screens
  static const String navCommunityFeed = 'Bảng tin';
  static const String navMyReports = 'Của tôi';
  static const String navCreateReport = 'Gửi mới';
  static const String communityFeedTitle = 'Bảng tin cộng đồng';
  static const String communityFeedDesc =
      'Danh sách phản ánh đô thị công khai tại khu vực Quy Nhơn sẽ hiển thị tại đây.';
  static const String myReportsTitle = 'Phản ánh của tôi';
  static const String myReportsDesc =
      'Theo dõi tiến độ xử lý các phản ánh bạn đã gửi.';
  static const String createReportTitle = 'Tạo phản ánh mới';
  static const String createReportDesc =
      'Biểu mẫu chụp ảnh, gắn vị trí GPS và gửi phản ánh sẽ được tích hợp ở bước tiếp theo.';
  static const String viewSampleReport = 'Xem phản ánh mẫu (#demo-001)';

  // Dispatcher Navigation & Screens
  static const String navDashboard = 'Dashboard';
  static const String navModeration = 'Kiểm duyệt';
  static const String navManagement = 'Quản trị';
  static const String dispatcherDashboardTitle = 'Dashboard KPI';
  static const String dispatcherDashboardDesc =
      'Tổng quan số lượng phản ánh, tỷ lệ xử lý đúng hạn và thống kê theo đơn vị.';
  static const String moderationQueueTitle = 'Hàng đợi kiểm duyệt';
  static const String moderationQueueDesc =
      'Tiếp nhận, phê duyệt, từ chối và phân công phản ánh cho 6 đơn vị xử lý Quy Nhơn.';
  static const String adminManagementTitle = 'Quản trị hệ thống';
  static const String adminManagementDesc =
      'Quản lý đơn vị xử lý, danh mục sự cố và phân công địa bàn phường/xã.';

  // Field Officer Navigation & Screens
  static const String navAssignedTasks = 'Nhiệm vụ';
  static const String navFieldOperation = 'Tác nghiệp';
  static const String assignedTasksTitle = 'Nhiệm vụ được giao';
  static const String assignedTasksDesc =
      'Danh sách phản ánh được điều phối tới đơn vị xử lý của bạn.';
  static const String fieldOperationTitle = 'Tác nghiệp hiện trường';
  static const String fieldOperationDesc =
      'Cập nhật tiến độ, tải ảnh trước/sau khi khắc phục và gửi yêu cầu nghiệm thu.';

  // Report Detail
  static const String reportDetailTitle = 'Chi tiết phản ánh';
  static const String reportTimelineTitle = 'Lịch sử xử lý (report_logs)';
  static const String reportDetailPlaceholderDesc =
      'Nội dung chi tiết, hình ảnh, bản đồ vị trí và luồng cập nhật trạng thái sẽ hiển thị tại đây.';
}
