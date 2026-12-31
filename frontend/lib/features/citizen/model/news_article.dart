import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../../constants/assets.dart';

/// Represents a local news article displayed in the Citizen home carousel and
/// its full reading view.
@immutable
class NewsArticle {
  const NewsArticle({
    required this.id,
    required this.title,
    required this.publishedDate,
    required this.imageAsset,
    required this.content,
    this.sourceLabel = 'Tin tức Gia Lai - Quy Nhơn',
    this.imageAlignment = Alignment.center,
  });

  final String id;
  final String title;

  /// Formatted as `dd/MM/yyyy`.
  final String publishedDate;
  final String imageAsset;

  /// Full multi-paragraph article text separated by `\n\n`.
  final String content;
  final String sourceLabel;
  final Alignment imageAlignment;
}

const List<NewsArticle> kQuyNhonNewsArticles = [
  NewsArticle(
    id: 'news-expressway-2026',
    title: 'Gia Lai: Đã mở cửa 3/4 cửa hầm trên dự án Cao tốc Quy Nhơn - Pleiku',
    publishedDate: '31/12/2026',
    imageAsset: 'assets/images/news_expressway.jpg',
    content:
        'Ban Quản lý dự án giao thông cho biết, đến cuối tháng 12/2026, các đơn vị thi công đã hoàn tất công tác mở cửa và gia cố 3 trong tổng số 4 cửa hầm chính thuộc tuyến cao tốc Quy Nhơn - Pleiku đoạn qua đèo An Khê.\n\n'
        'Tại hiện trường, hệ thống vòm thép, bê tông phun chống đỡ và đường công vụ tiếp cận cửa hầm đã được triển khai đồng bộ. Hàng trăm kỹ sư, công nhân cùng thiết bị khoan hầm chuyên dụng đang tổ chức thi công 3 ca liên tục nhằm đảm bảo tiến độ thông tuyến theo kế hoạch đề ra.\n\n'
        'Khi hoàn thành, tuyến cao tốc Quy Nhơn - Pleiku sẽ rút ngắn đáng kể thời gian di chuyển giữa vùng duyên hải Nam Trung Bộ và khu vực Tây Nguyên, tạo động lực thúc đẩy vận tải hàng hóa, phát triển du lịch và liên kết kinh tế vùng.\n\n'
        'Đại diện chủ đầu tư cũng lưu ý các nhà thầu tiếp tục siết chặt công tác an toàn lao động, kiểm soát chất lượng vật liệu và phối hợp địa phương đảm bảo an toàn giao thông trên các tuyến kết nối dân sinh.',
  ),
  NewsArticle(
    id: 'news-coastal-festival-2026',
    title: 'Khai mạc chuỗi hoạt động lễ hội du lịch biển Quy Nhơn mùa xuân',
    publishedDate: '29/12/2026',
    imageAsset: 'assets/images/news_coastal_festival.jpg',
    content:
        'Sáng 29/12, chuỗi hoạt động lễ hội du lịch biển Quy Nhơn mùa xuân đã chính thức khởi động tại khu vực Quảng trường Chiến Thắng và tuyến công viên ven biển Xuân Diệu, thu hút đông đảo người dân và du khách tham quan.\n\n'
        'Điểm nhấn của mùa lễ hội năm nay gồm không gian ẩm thực đặc sản địa phương, trình diễn nghệ thuật đường phố, giải đua thuyền SUP trên vịnh Quy Nhơn và các hoạt động trải nghiệm văn hóa truyền thống phục vụ khách du lịch trong dịp đầu năm mới.\n\n'
        'Các lực lượng chức năng và đơn vị quản lý đô thị đã tăng cường phương án phân luồng giao thông, bố trí bãi đỗ xe miễn phí, trực cứu hộ bờ biển và đảm bảo vệ sinh môi trường để mang lại hình ảnh điểm đến văn minh, an toàn và thân thiện.',
  ),
  NewsArticle(
    id: 'news-urban-lighting-2026',
    title: 'Hoàn thiện nâng cấp hệ thống chiếu sáng thông minh tuyến Xuân Diệu',
    publishedDate: '27/12/2026',
    imageAsset: 'assets/images/news_urban_lighting.jpg',
    content:
        'Công trình nâng cấp, thay thế hệ thống chiếu sáng đô thị sang công nghệ đèn LED thông minh dọc tuyến đường ven biển Xuân Diệu đã chính thức hoàn thiện và đưa vào vận hành đồng bộ.\n\n'
        'Hệ thống mới cho phép điều chỉnh độ sáng tự động theo từng khung giờ và điều kiện thời tiết, giúp tiết kiệm khoảng 35% điện năng tiêu thụ so với bóng đèn truyền thống, đồng thời cải thiện rõ rệt tầm nhìn cho người tham gia giao thông vào ban đêm.\n\n'
        'Trung tâm điều hành có thể theo dõi trạng thái từng cụm đèn theo thời gian thực để kịp thời phát hiện và xử lý sự cố mất điện cục bộ, góp phần nâng cao mỹ quan đô thị và chất lượng phục vụ người dân khu vực trung tâm Quy Nhơn.',
  ),
  NewsArticle(
    id: 'news-online-reporting-2026',
    title: 'Nâng cao chất lượng tiếp nhận và xử lý phản ánh đô thị trực tuyến',
    publishedDate: '24/12/2026',
    imageAsset: Assets.quyNhonHeroBg,
    imageAlignment: Alignment(0, 0.15),
    content:
        'Nhằm rút ngắn thời gian giải quyết các kiến nghị dân sinh, hệ thống tiếp nhận và xử lý phản ánh đô thị trực tuyến tại Quy Nhơn đang được đồng bộ quy trình liên thông giữa bộ phận điều phối và các đơn vị chuyên môn ngoài hiện trường.\n\n'
        'Mỗi phản ánh do người dân gửi kèm hình ảnh và vị trí bản đồ sẽ được phân loại tự động theo lĩnh vực như hạ tầng giao thông, chiếu sáng công cộng, vệ sinh môi trường hay cấp thoát nước, giúp theo dõi minh bạch tiến độ xử lý từng bước.\n\n'
        'Sau khi đơn vị phụ trách cập nhật hình ảnh hoàn thành, người dân có thể trực tiếp kiểm tra kết quả và đánh giá mức độ hài lòng ngay trên ứng dụng để bảo đảm mọi phản ánh được xử lý dứt điểm, đúng thực tế.',
  ),
];
