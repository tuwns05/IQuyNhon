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
      'Mật khẩu phải có ít nhất 8 ký tự';
  static const String validatorPasswordNotMatch =
      'Mật khẩu xác nhận không khớp';
  static const String validatorRequirePhoneOrEmail =
      'Vui lòng nhập ít nhất số điện thoại hoặc email';
  static const String conflictError = 'Dữ liệu đã tồn tại trên hệ thống.';

  // Authentication
  static const String signIn = 'Đăng nhập';
  static const String signInChecking = 'Đang kiểm tra';
  static const String signInSuccess = 'Đã đăng nhập';
  static const String register = 'Đăng ký';
  static const String registerChecking = 'Đang tạo tài khoản';
  static const String registerWelcomeTitle = 'Đăng ký thành công';
  static const String signInWelcomeHeading = 'Chào mừng trở lại';
  static const String signInSubtitle =
      'Đăng nhập tài khoản Phản ánh đô thị Quy Nhơn';
  static const String registerSubtitle =
      'Tạo tài khoản công dân để gửi và theo dõi phản ánh';
  static const String identifierLabel = 'Số điện thoại hoặc Email';
  static const String identifierHint = '0901234567 hoặc email@iquynhon.vn';
  static const String fullNameLabel = 'Họ và tên';
  static const String fullNameHint = 'Nguyễn Văn A';
  static const String phoneLabel = 'Số điện thoại';
  static const String phoneOptionalLabel = 'Số điện thoại (tùy chọn)';
  static const String phoneHint = '0901234567';
  static const String emailOptionalLabel = 'Email (tùy chọn)';
  static const String emailHint = 'email@example.com';
  static const String homeWardLabel = 'Phường / Xã (tùy chọn)';
  static const String homeWardPlaceholder = 'Chọn phường / xã đang sinh sống';
  static const String passwordLabel = 'Mật khẩu';
  static const String passwordHint = 'Nhập mật khẩu';
  static const String confirmPasswordLabel = 'Xác nhận mật khẩu';
  static const String confirmPasswordHint = 'Nhập lại mật khẩu';
  static const String showPassword = 'Hiện mật khẩu';
  static const String hidePassword = 'Ẩn mật khẩu';
  static const String capsLockOn = 'Đang bật Caps Lock';
  static const String forgotPassword = 'Quên mật khẩu?';
  static const String forgotPasswordComingSoon =
      'Chức năng khôi phục mật khẩu qua OTP sẽ được mở ở Giai đoạn 3.';
  static const String welcomeGreetingPrefix = 'Chào mừng';
  static const String continueToApp = 'Tiếp tục vào ứng dụng';
  static const String useAnotherAccount = 'Dùng tài khoản khác';
  static const String triesLeftPrefix = 'còn';
  static const String triesLeftSuffix = 'lần thử';
  static const String triesExhausted =
      'Đã hết lượt thử. Vui lòng thử lại sau hoặc đặt lại mật khẩu.';
  static const String noAccountYet = 'Chưa có tài khoản?';
  static const String alreadyHaveAccount = 'Đã có tài khoản?';
  static const String citizenDefaultRoleNote =
      'Tài khoản mới mặc định có vai trò Công dân.';
  static const String registerSuccess = 'Đăng ký tài khoản thành công.';
  static const String sessionExpired =
      'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';
  static const String toggleThemeTooltip = 'Đổi giao diện sáng / tối';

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
  static const String brandHeaderTitle = 'iQuyNhơn';
  static const String brandHeaderSubtitle = 'Ý kiến & Phản ánh của người dân';
  static const String navHome = 'Trang chủ';
  static const String navCommunityFeed = 'Phản ánh';
  static const String navMyReports = 'Của tôi';
  static const String navCreateReport = 'Gửi mới';
  static const String navEmergencyCenter = 'Gọi khẩn cấp';
  static const String searchHomeHint = 'Tìm kiếm tin tức, dịch vụ...';
  static const String searchReportsHint = 'Tìm kiếm phản ánh, kiến nghị...';
  static const String mapCardTitle = 'Bản đồ tiện ích & dịch vụ';
  static const String mapExpandHint = 'Chạm để mở rộng';
  static const String mapFullscreenTitle = 'Bản đồ sự cố Quy Nhơn';
  static const String mapFilterAll = 'Tất cả';
  static const String mapFilterUrgent = 'Khẩn cấp';
  static const String mapFilterInProgress = 'Đang xử lý';
  static const String mapFilterResolved = 'Đã giải quyết';
  static const String quickHealth = 'Y tế';
  static const String quickTraffic = 'Giao thông';
  static const String quickAdmin = 'Hành chính';
  static const String quickReport = 'Phản ánh';
  static const String newsSectionTitle = 'Bản tin';
  static const String seeAll = 'Xem tất cả';
  static const String reportsSectionHeader = 'CÁC VẤN ĐỀ PHẢN ÁNH';
  static const String statusAll = 'Tất cả';
  static const String statusPending = 'Chờ duyệt';
  static const String statusInProgress = 'Đang xử lý';
  static const String statusResolved = 'Đã giải quyết';
  static const String viewDetail = 'Xem chi tiết';
  static const String emptyReportsFiltered =
      'Không có phản ánh phù hợp với bộ lọc hiện tại.';
  static const String emergencySheetTitle = 'Hỗ trợ nhanh & Gửi phản ánh';
  static const String emergencySheetSubtitle =
      'Ứng dụng không thay thế tổng đài quốc gia. Gọi ngay khi cần cứu hộ khẩn cấp.';
  static const String createNewReportAction = 'Gửi phản ánh đô thị mới';
  static const String createNewReportSub =
      'Chụp ảnh hiện trường, gắn vị trí GPS tại Quy Nhơn';
  static const String hotline112 = '112 · Cứu nạn';
  static const String hotline113 = '113 · Công an';
  static const String hotline114 = '114 · Cứu hỏa';
  static const String hotline115 = '115 · Cấp cứu';
  static const String notificationsComingSoon =
      'Tính năng thông báo đẩy (FCM) sẽ được kết nối ở Giai đoạn 2.';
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
  static const String mapViewLabel = 'Bản đồ';
  static const String listViewLabel = 'Danh sách';
  static const String mapSampleReportTitle = 'Hố ga mất nắp';
  static const String mapSampleReportSnippet =
      'Đang xử lý · Phường Quy Nhơn';
  static const String mapSampleUrgentTitle = 'Rò điện đèn chiếu sáng';
  static const String mapSampleUrgentSnippet =
      'Khẩn cấp · Đường Nguyễn Huệ';
  static const String mapOsmAttribution = '© OpenStreetMap contributors';

  // Dispatcher Navigation & Screens
  static const String navDashboard = 'Dashboard';
  static const String navModeration = 'Kiểm duyệt';
  static const String navManagement = 'Quản trị';
  static const String dispatcherDashboardTitle = 'Tổng quan Điều phối';
  static const String dispatcherDashboardDesc =
      'Tổng quan số lượng phản ánh, tỷ lệ xử lý đúng hạn và thống kê theo đơn vị.';
  static const String agencyPerformanceTitle = 'Hiệu suất 6 đơn vị xử lý';
  static const String kpiTotalReports = 'Tổng phản ánh';
  static const String kpiPendingApproval = 'Chờ duyệt';
  static const String kpiInProgress = 'Đang xử lý';
  static const String kpiPendingVerification = 'Chờ nghiệm thu';
  static const String kpiResolved = 'Đã hoàn thành';
  static const String kpiOverdue = 'Quá hạn';
  static const String kpiUrgentPending = 'Khẩn cấp chờ duyệt';
  static const String kpiDuplicateFlagged = 'Cảnh báo trùng';
  static const String kpiRejected = 'Từ chối';
  static const String onTimeRateLabel = 'Đúng hạn';
  static const String assignedLabel = 'Đã giao';
  static const String resolvedShortLabel = 'Hoàn thành';
  static const String overdueShortLabel = 'Quá hạn';
  static const String inProgressShortLabel = 'Đang làm';
  static const String verificationShortLabel = 'Chờ duyệt KQ';

  // Moderation & Verification
  static const String moderationQueueTitle = 'Kiểm duyệt & Nghiệm thu';
  static const String moderationQueueDesc =
      'Tiếp nhận, phê duyệt, từ chối và phân công phản ánh cho 6 đơn vị xử lý Quy Nhơn.';
  static const String tabPendingReports = 'Chờ duyệt';
  static const String tabVerificationReports = 'Chờ nghiệm thu';
  static const String searchModerationHint = 'Tìm tiêu đề, địa chỉ...';
  static const String duplicateWarningTitle = 'Cảnh báo trùng vị trí';
  static const String duplicateWarningSuffix =
      'phản ánh khác trong bán kính 50m';
  static const String approveReport = 'Duyệt & phân công';
  static const String approveReportTitle = 'Duyệt phản ánh';
  static const String approveReportSuccess =
      'Đã duyệt và phân công đơn vị xử lý.';
  static const String rejectReport = 'Từ chối';
  static const String rejectReportTitle = 'Từ chối phản ánh';
  static const String rejectReportSuccess = 'Đã từ chối phản ánh.';
  static const String selectAgencyLabel = 'Đơn vị phụ trách';
  static const String selectPriorityLabel = 'Mức độ ưu tiên';
  static const String selectDueDateLabel = 'Hạn chót xử lý';
  static const String noteOptionalLabel = 'Ghi chú (tùy chọn)';
  static const String rejectReasonLabel = 'Lý do từ chối';
  static const String rejectDetailHint = 'Nhập chi tiết lý do (nếu có)...';
  static const String verifyPass = 'Chốt đạt';
  static const String verifyRework = 'Yêu cầu làm lại';
  static const String verifySheetTitle = 'Nghiệm thu kết quả';
  static const String verifyPassSuccess =
      'Đã nghiệm thu đạt và chuyển sang Đã xử lý.';
  static const String verifyReworkSuccess =
      'Đã yêu cầu đơn vị xử lý làm lại.';
  static const String reworkNoteLabel = 'Nội dung cần làm lại';
  static const String reworkNoteHint =
      'Ví dụ: Ảnh chụp chưa rõ hiện trường, rác chưa dọn sạch...';
  static const String reworkNoteRequired =
      'Vui lòng nhập lý do yêu cầu làm lại.';
  static const String beforePhotosLabel = 'Ảnh hiện trạng (Trước)';
  static const String afterPhotosLabel = 'Ảnh cán bộ nộp (Sau)';
  static const String noPhotosYet = 'Chưa có hình ảnh đính kèm.';
  static const String emptyPendingQueue =
      'Không có phản ánh nào đang chờ duyệt.';
  static const String emptyVerificationQueue =
      'Không có phản ánh nào đang chờ nghiệm thu.';
  static const String reportUrgentBadge = 'KHẨN CẤP';
  static const String retry = 'Thử lại';
  static const String refresh = 'Làm mới';
  static const String save = 'Lưu';
  static const String close = 'Đóng';

  // Admin Management
  static const String adminManagementTitle = 'Quản trị hệ thống';
  static const String adminManagementDesc =
      'Quản lý đơn vị xử lý, danh mục sự cố và phân công địa bàn phường/xã.';
  static const String tabCategories = 'Danh mục';
  static const String tabAgencies = 'Đơn vị';
  static const String tabStaffAccounts = 'Tài khoản';
  static const String addCategory = 'Thêm danh mục';
  static const String editCategory = 'Sửa danh mục';
  static const String categoryNameLabel = 'Tên danh mục sự cố';
  static const String defaultAgencyLabel = 'Đơn vị mặc định';
  static const String noDefaultAgency = 'Không gán mặc định';
  static const String editAgency = 'Cập nhật đơn vị';
  static const String agencyNameLabel = 'Tên đơn vị';
  static const String agencyHotlineLabel = 'Đường dây nóng (Hotline)';
  static const String agencyActiveLabel = 'Đang hoạt động';
  static const String agencyInactiveLabel = 'Tạm ngưng';
  static const String addStaffAccount = 'Tạo tài khoản cán bộ';
  static const String staffRoleLabel = 'Vai trò';
  static const String staffRoleAgency = 'Cán bộ đơn vị';
  static const String staffRoleDispatcher = 'Điều phối viên';
  static const String filterAll = 'Tất cả';
  static const String filterActive = 'Hoạt động';
  static const String filterInactive = 'Đã khóa';
  static const String accountActive = 'Hoạt động';
  static const String accountLocked = 'Đã khóa';
  static const String createStaffSuccess = 'Đã tạo tài khoản cán bộ thành công.';
  static const String updateSuccess = 'Cập nhật thành công.';
  static const String createCategorySuccess = 'Đã thêm danh mục mới.';
  static const String emptyCategories = 'Chưa có danh mục sự cố nào.';
  static const String emptyAgencies = 'Chưa có đơn vị xử lý nào.';
  static const String emptyUsers = 'Không tìm thấy tài khoản nào.';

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
