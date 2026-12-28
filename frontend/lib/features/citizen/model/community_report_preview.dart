import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

enum PreviewReportStatus {
  pending('Chờ duyệt'),
  inProgress('Đang xử lý'),
  resolved('Đã giải quyết');

  const PreviewReportStatus(this.label);
  final String label;
}

/// Sample UI preview model matching the Quy Nhon domain until Step 5 / Phase 2
/// connects live `/api/feed` data from the NestJS backend.
class CommunityReportPreview {
  const CommunityReportPreview({
    required this.id,
    required this.title,
    required this.address,
    required this.wardName,
    required this.categoryName,
    required this.timeAgo,
    required this.status,
    required this.position,
    required this.icon,
    required this.thumbnailBg,
    this.isUrgent = false,
  });

  final String id;
  final String title;
  final String address;
  final String wardName;
  final String categoryName;
  final String timeAgo;
  final PreviewReportStatus status;
  final LatLng position;
  final IconData icon;
  final Color thumbnailBg;
  final bool isUrgent;
}

class CommunityNewsItem {
  const CommunityNewsItem({
    required this.id,
    required this.title,
    required this.timeAgo,
    required this.tag,
    required this.tagColor,
    required this.tagBg,
    required this.icon,
    required this.iconBg,
  });

  final String id;
  final String title;
  final String timeAgo;
  final String tag;
  final Color tagColor;
  final Color tagBg;
  final IconData icon;
  final Color iconBg;
}

const List<CommunityReportPreview> kSampleQuyNhonReports = [
  CommunityReportPreview(
    id: 'demo-001',
    title: 'Hố ga mất nắp nguy hiểm trên vỉa hè đường Lê Duẩn',
    address: 'Đường Lê Duẩn, Phường Quy Nhơn',
    wardName: 'Quy Nhơn',
    categoryName: 'Hạ tầng đô thị',
    timeAgo: '15 phút trước',
    status: PreviewReportStatus.pending,
    position: LatLng(13.7820, 109.2197),
    icon: Icons.warning_amber_rounded,
    thumbnailBg: Color(0xFFFFF3E0),
    isUrgent: true,
  ),
  CommunityReportPreview(
    id: 'demo-002',
    title: 'Rác thải sinh hoạt ùn ứ gần khu vực chợ Đầm',
    address: 'Đường Phan Bội Châu, Phường Quy Nhơn',
    wardName: 'Quy Nhơn',
    categoryName: 'Vệ sinh môi trường',
    timeAgo: '42 phút trước',
    status: PreviewReportStatus.inProgress,
    position: LatLng(13.7768, 109.2275),
    icon: Icons.delete_outline_rounded,
    thumbnailBg: Color(0xFFE8F5E9),
  ),
  CommunityReportPreview(
    id: 'demo-003',
    title: 'Rò điện, dây cáp sà xuống đường Nguyễn Huệ',
    address: 'Đường Nguyễn Huệ, Phường Quy Nhơn Nam',
    wardName: 'Quy Nhơn Nam',
    categoryName: 'Chiếu sáng công cộng',
    timeAgo: '2 giờ trước',
    status: PreviewReportStatus.inProgress,
    position: LatLng(13.7675, 109.2242),
    icon: Icons.bolt_rounded,
    thumbnailBg: Color(0xFFFDE7EC),
    isUrgent: true,
  ),
  CommunityReportPreview(
    id: 'demo-004',
    title: 'Ổ gà lớn ngập nước tại ngã tư An Dương Vương',
    address: 'Đường An Dương Vương, Phường Quy Nhơn Nam',
    wardName: 'Quy Nhơn Nam',
    categoryName: 'Giao thông',
    timeAgo: '4 giờ trước',
    status: PreviewReportStatus.resolved,
    position: LatLng(13.7582, 109.2156),
    icon: Icons.directions_car_outlined,
    thumbnailBg: Color(0xFFE5F4FF),
  ),
  CommunityReportPreview(
    id: 'demo-005',
    title: 'Đèn đường không sáng suốt nhiều đêm tuyến Xuân Diệu',
    address: 'Đường Xuân Diệu, Phường Quy Nhơn Đông',
    wardName: 'Quy Nhơn Đông',
    categoryName: 'Chiếu sáng công cộng',
    timeAgo: 'Hôm qua',
    status: PreviewReportStatus.resolved,
    position: LatLng(13.7712, 109.2368),
    icon: Icons.lightbulb_outline_rounded,
    thumbnailBg: Color(0xFFFFF8E1),
  ),
];

const List<CommunityNewsItem> kSampleQuyNhonNews = [
  CommunityNewsItem(
    id: 'news-1',
    title: 'Lễ hội du lịch biển Quy Nhơn khai mạc cuối tuần này',
    timeAgo: '2 giờ trước',
    tag: 'Lễ hội',
    tagColor: Color(0xFF9A6700),
    tagBg: Color(0xFFFFF4D6),
    icon: Icons.celebration_rounded,
    iconBg: Color(0xFFFFF8E1),
  ),
  CommunityNewsItem(
    id: 'news-2',
    title: 'Nâng cao chất lượng dịch vụ công trực tuyến khu vực Quy Nhơn',
    timeAgo: '4 giờ trước',
    tag: 'Chính quyền',
    tagColor: Color(0xFF0E7C5B),
    tagBg: Color(0xFFE6F4EE),
    icon: Icons.account_balance_rounded,
    iconBg: Color(0xFFE8F5E9),
  ),
  CommunityNewsItem(
    id: 'news-3',
    title: 'Thông báo lịch bảo trì hệ thống điện chiếu sáng ven biển',
    timeAgo: 'Hôm nay',
    tag: 'Thông báo',
    tagColor: Color(0xFFB45309),
    tagBg: Color(0xFFFFEFE6),
    icon: Icons.campaign_rounded,
    iconBg: Color(0xFFFFEFE6),
  ),
  CommunityNewsItem(
    id: 'news-4',
    title: 'Bệnh viện Đa khoa tỉnh tổ chức khám sàng lọc miễn phí',
    timeAgo: 'Hôm qua',
    tag: 'Y tế',
    tagColor: Color(0xFFBE185D),
    tagBg: Color(0xFFFCE7F3),
    icon: Icons.local_hospital_rounded,
    iconBg: Color(0xFFFCE7F3),
  ),
];
