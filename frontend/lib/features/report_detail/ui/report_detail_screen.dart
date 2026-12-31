import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../constants/domain_enums.dart';
import '../../../extensions/build_context_extension.dart';
import '../../../extensions/date_time_extension.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/utils.dart';
import '../../authentication/ui/view_model/authentication_view_model.dart';
import '../../citizen/model/citizen_report_models.dart';
import '../../citizen/provider/citizen_report_providers.dart';
import '../../citizen/provider/feed_providers.dart';
import '../../citizen/repository/citizen_report_repository.dart';
import '../../citizen/ui/create_report_screen.dart';
import '../../citizen/ui/widgets/quy_nhon_hero_header.dart';
import '../../common/ui/widgets/quy_nhon_map_view.dart';

class ReportDetailScreen extends ConsumerStatefulWidget {
  const ReportDetailScreen({
    super.key,
    required this.reportId,
    this.enableMapTiles = true,
  });

  final String reportId;
  final bool enableMapTiles;

  @override
  ConsumerState<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends ConsumerState<ReportDetailScreen> {
  bool _isUpvoting = false;
  UpvoteResult? _upvoteOverride;
  int? _overrideReportId;

  int? get _parsedId {
    final id = int.tryParse(widget.reportId.trim());
    if (id == null || id <= 0) return null;
    return id;
  }

  Future<void> _toggleUpvote(ReportDetail report) async {
    if (_isUpvoting) return;
    final hasUpvoted = _overrideReportId == report.id && _upvoteOverride != null
        ? _upvoteOverride!.hasUpvoted
        : report.hasUpvoted;

    setState(() => _isUpvoting = true);
    try {
      final repo = ref.read(citizenReportRepositoryProvider);
      final result = hasUpvoted
          ? await repo.removeUpvote(report.id)
          : await repo.upvoteReport(report.id);
      if (!mounted) return;
      setState(() {
        _overrideReportId = report.id;
        _upvoteOverride = result;
      });
      ref.invalidate(reportDetailProvider(report.id));
    } catch (error) {
      if (!mounted) return;
      context.showErrorSnackBar(Utils.getErrorMessage(error));
    } finally {
      if (mounted) {
        setState(() => _isUpvoting = false);
      }
    }
  }

  Future<void> _confirmCancel(ReportDetail report) async {
    final noteController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hủy phản ánh?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bạn có chắc muốn hủy phản ánh "${report.title}"?',
              style: const TextStyle(fontSize: 13.5),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Lý do hủy (không bắt buộc)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Đóng'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.rambutan100,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Xác nhận hủy'),
          ),
        ],
      ),
    );
    final note = noteController.text.trim();
    noteController.dispose();
    if (confirmed != true || !mounted) return;

    try {
      await ref.read(citizenReportRepositoryProvider).cancelReport(
            report.id,
            note: note.isEmpty ? null : note,
          );
      ref.invalidate(reportDetailProvider(report.id));
      ref.invalidate(myReportsProvider);
      ref.invalidate(feedReportsProvider);
      if (!mounted) return;
      context.showSuccessSnackBar('Đã hủy phản ánh thành công.');
    } catch (error) {
      if (!mounted) return;
      context.showErrorSnackBar(Utils.getErrorMessage(error));
    }
  }

  Future<void> _openEdit(ReportDetail report) async {
    final updated = await Navigator.of(context).push<ReportDetail>(
      MaterialPageRoute<ReportDetail>(
        builder: (_) => CreateReportScreen(
          initialReport: report,
          enableMapTiles: widget.enableMapTiles,
        ),
      ),
    );
    if (updated != null && mounted) {
      ref.invalidate(reportDetailProvider(report.id));
    }
  }

  Future<void> _openRateSheet(ReportDetail report) async {
    final rated = await showModalBottomSheet<ReportDetail>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: CitizenPalette.card(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _RateReportBottomSheet(reportId: report.id),
    );
    if (rated != null && mounted) {
      ref.invalidate(reportDetailProvider(report.id));
      ref.invalidate(myReportsProvider);
      ref.invalidate(feedReportsProvider);
    }
  }

  Future<void> _openReopenSheet(ReportDetail report) async {
    final reopened = await showModalBottomSheet<ReportDetail>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: CitizenPalette.card(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ReopenReportBottomSheet(reportId: report.id),
    );
    if (reopened != null && mounted) {
      ref.invalidate(reportDetailProvider(report.id));
      ref.invalidate(myReportsProvider);
      ref.invalidate(feedReportsProvider);
    }
  }

  void _openImageZoom(String url) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            InteractiveViewer(
              child: Center(
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Padding(
                    padding: EdgeInsets.all(40),
                    child: Icon(
                      Icons.broken_image_outlined,
                      size: 56,
                      color: Colors.white70,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final intId = _parsedId;
    if (intId == null) {
      return Scaffold(
        backgroundColor: CitizenPalette.canvas(context),
        appBar: AppBar(title: const Text('Chi tiết phản ánh')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.link_off_rounded,
                  size: 56,
                  color: AppColors.mono60,
                ),
                const SizedBox(height: 12),
                Text(
                  'Mã phản ánh không hợp lệ: "${widget.reportId}"',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: CitizenPalette.primaryEmerald,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Quay lại'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final detailAsync = ref.watch(reportDetailProvider(intId));
    final currentUser = ref.watch(authStateProvider).user;

    return Scaffold(
      backgroundColor: CitizenPalette.canvas(context),
      appBar: AppBar(
        title: Text(
          'Chi tiết phản ánh #$intId',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: CitizenPalette.card(context),
        surfaceTintColor: Colors.transparent,
      ),
      body: RefreshIndicator(
        color: CitizenPalette.primaryEmerald,
        onRefresh: () async {
          _upvoteOverride = null;
          ref.invalidate(reportDetailProvider(intId));
          try {
            await ref.read(reportDetailProvider(intId).future);
          } catch (_) {}
        },
        child: detailAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(
              color: CitizenPalette.primaryEmerald,
            ),
          ),
          error: (error, _) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 60),
              const Icon(
                Icons.error_outline_rounded,
                size: 52,
                color: AppColors.rambutan100,
              ),
              const SizedBox(height: 12),
              Text(
                Utils.getErrorMessage(error),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: context.secondaryTextColor,
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: FilledButton.icon(
                  onPressed: () => ref.invalidate(reportDetailProvider(intId)),
                  style: FilledButton.styleFrom(
                    backgroundColor: CitizenPalette.primaryEmerald,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Thử lại'),
                ),
              ),
            ],
          ),
          data: (report) {
            final isOwner = currentUser != null &&
                report.citizenId != null &&
                currentUser.id == report.citizenId.toString();
            final effectiveUpvoted =
                _overrideReportId == report.id && _upvoteOverride != null
                    ? _upvoteOverride!.hasUpvoted
                    : report.hasUpvoted;
            final effectiveUpvoteCount =
                _overrideReportId == report.id && _upvoteOverride != null
                    ? _upvoteOverride!.upvoteCount
                    : report.upvoteCount;

            final isWide = MediaQuery.sizeOf(context).width >= 840;
            final mainColumn = _buildMainColumn(
              context,
              report,
              hasUpvoted: effectiveUpvoted,
              upvoteCount: effectiveUpvoteCount,
            );
            final sideColumn = _buildSideColumn(
              context,
              report,
              isOwner: isOwner,
            );

            if (isWide) {
              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1180),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 7, child: mainColumn),
                        const SizedBox(width: 20),
                        Expanded(flex: 5, child: sideColumn),
                      ],
                    ),
                  ),
                ),
              );
            }

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                mainColumn,
                const SizedBox(height: 16),
                sideColumn,
                const SizedBox(height: 24),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildMainColumn(
    BuildContext context,
    ReportDetail report, {
    required bool hasUpvoted,
    required int upvoteCount,
  }) {
    final statusStyle = _statusColors(report.status);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: CitizenPalette.card(context),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: CitizenPalette.border(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _BadgePill(
                    label: report.status.label,
                    bg: statusStyle.bg,
                    fg: statusStyle.fg,
                  ),
                  if (report.priority != null)
                    _BadgePill(
                      label: 'Ưu tiên: ${report.priority!.label}',
                      bg: _priorityColors(report.priority!).bg,
                      fg: _priorityColors(report.priority!).fg,
                    ),
                  if (report.isUrgent)
                    const _BadgePill(
                      label: 'Khẩn cấp',
                      bg: AppColors.rambutan10,
                      fg: AppColors.rambutan100,
                      icon: Icons.warning_amber_rounded,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                report.title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                report.description,
                style: TextStyle(
                  fontSize: 14.5,
                  height: 1.5,
                  color: context.primaryTextColor,
                ),
              ),
              const SizedBox(height: 16),
              _InfoRow(
                icon: Icons.category_outlined,
                label: 'Danh mục',
                value: report.categoryName ?? 'Chưa phân loại',
              ),
              _InfoRow(
                icon: Icons.location_city_outlined,
                label: 'Phường/Xã',
                value: report.wardName ?? 'Khu vực Quy Nhơn',
              ),
              _InfoRow(
                icon: Icons.place_outlined,
                label: 'Địa chỉ',
                value: report.address,
              ),
              _InfoRow(
                icon: Icons.person_outline_rounded,
                label: 'Người phản ánh',
                value: report.displayReporterName,
              ),
              _InfoRow(
                icon: Icons.schedule_rounded,
                label: 'Thời gian gửi',
                value: report.createdAt.toEEEddMMYYYYHHmm(),
              ),
              if (report.assignedAgencyName != null)
                _InfoRow(
                  icon: Icons.apartment_rounded,
                  label: 'Đơn vị xử lý',
                  value: report.assignedAgencyName!,
                ),
              if (report.handledByName != null)
                _InfoRow(
                  icon: Icons.engineering_outlined,
                  label: 'Cán bộ phụ trách',
                  value: report.handledByName!,
                ),
              if (report.dueDate != null)
                _InfoRow(
                  icon: Icons.event_outlined,
                  label: 'Hạn xử lý',
                  value: report.dueDate!.toddMMYYYY(),
                ),
              if (report.progressPercent > 0 ||
                  report.status == ReportStatus.inProgress) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Tiến độ xử lý',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${report.progressPercent}%',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: CitizenPalette.primaryEmerald,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: (report.progressPercent / 100).clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: CitizenPalette.resolvedBg,
                    color: CitizenPalette.primaryEmerald,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  key: const ValueKey('upvote-toggle-button'),
                  onPressed: _isUpvoting ? null : () => _toggleUpvote(report),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: hasUpvoted
                        ? CitizenPalette.resolvedBg
                        : Colors.transparent,
                    foregroundColor: hasUpvoted
                        ? CitizenPalette.primaryEmerald
                        : context.primaryTextColor,
                    side: BorderSide(
                      color: hasUpvoted
                          ? CitizenPalette.primaryEmerald
                          : CitizenPalette.border(context),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: Icon(
                    hasUpvoted
                        ? Icons.thumb_up_rounded
                        : Icons.thumb_up_outlined,
                    size: 18,
                  ),
                  label: Text(
                    hasUpvoted
                        ? 'Đã ủng hộ ($upvoteCount)'
                        : 'Ủng hộ phản ánh ($upvoteCount)',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (report.status == ReportStatus.rejected &&
            report.rejectReason != null) ...[
          const SizedBox(height: 14),
          _NoticeBanner(
            title: 'Lý do từ chối',
            body: report.rejectReason!,
            bg: AppColors.rambutan10,
            fg: AppColors.rambutan100,
            icon: Icons.block_rounded,
          ),
        ],
        if (report.reopenReason != null) ...[
          const SizedBox(height: 14),
          _NoticeBanner(
            title: 'Lý do yêu cầu xử lý lại',
            body: report.reopenReason!,
            bg: CitizenPalette.pendingBg,
            fg: CitizenPalette.pendingFg,
            icon: Icons.replay_rounded,
          ),
          if (report.reopenImages.isNotEmpty) ...[
            const SizedBox(height: 10),
            _ImageGalleryCard(
              title: 'Ảnh minh chứng mở lại',
              images: report.reopenImages,
              onTapImage: _openImageZoom,
            ),
          ],
        ],
        if (report.rating != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: CitizenPalette.card(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: CitizenPalette.border(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Đánh giá của người phản ánh',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (var i = 1; i <= 5; i++)
                      Icon(
                        i <= report.rating!
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: AppColors.cempedak100,
                        size: 22,
                      ),
                    const SizedBox(width: 8),
                    Text(
                      '${report.rating}/5 sao',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                if (report.feedbackNote != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    report.feedbackNote!,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: context.secondaryTextColor,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (report.beforeImages.isNotEmpty) ...[
          const SizedBox(height: 14),
          _ImageGalleryCard(
            title: 'Ảnh trước xử lý (${report.beforeImages.length})',
            images: report.beforeImages,
            onTapImage: _openImageZoom,
          ),
        ],
        if (report.afterImages.isNotEmpty) ...[
          const SizedBox(height: 14),
          _ImageGalleryCard(
            title: 'Ảnh sau xử lý (${report.afterImages.length})',
            images: report.afterImages,
            onTapImage: _openImageZoom,
          ),
        ],
      ],
    );
  }

  Widget _buildSideColumn(
    BuildContext context,
    ReportDetail report, {
    required bool isOwner,
  }) {
    final sortedLogs = [...report.logs]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isOwner &&
            (report.status == ReportStatus.pending ||
                report.status == ReportStatus.resolved)) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: CitizenPalette.card(context),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: CitizenPalette.border(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Thao tác của bạn',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                if (report.status == ReportStatus.pending)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const ValueKey('detail-edit-button'),
                          onPressed: () => _openEdit(report),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: CitizenPalette.primaryEmerald,
                            side: const BorderSide(
                              color: CitizenPalette.primaryEmerald,
                            ),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Sửa'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          key: const ValueKey('detail-cancel-button'),
                          onPressed: () => _confirmCancel(report),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.rambutan100,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.cancel_outlined, size: 18),
                          label: const Text('Hủy'),
                        ),
                      ),
                    ],
                  ),
                if (report.status == ReportStatus.resolved)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton.icon(
                        key: const ValueKey('detail-rate-button'),
                        onPressed: () => _openRateSheet(report),
                        style: FilledButton.styleFrom(
                          backgroundColor: CitizenPalette.primaryEmerald,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.star_outline_rounded, size: 18),
                        label: const Text('Đánh giá'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        key: const ValueKey('detail-reopen-button'),
                        onPressed: () => _openReopenSheet(report),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: CitizenPalette.pendingFg,
                          side: const BorderSide(
                            color: CitizenPalette.pendingFg,
                          ),
                        ),
                        icon: const Icon(Icons.replay_rounded, size: 18),
                        label: const Text('Yêu cầu xử lý lại'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: CitizenPalette.card(context),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: CitizenPalette.border(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Vị trí sự cố',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 200,
                  width: double.infinity,
                  child: QuyNhonMapView(
                    initialTarget: report.position,
                    initialZoom: 15.5,
                    interactive: false,
                    enableTiles: widget.enableMapTiles,
                    enableClustering: false,
                    pins: [report.toMapPin()],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: CitizenPalette.card(context),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: CitizenPalette.border(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Lịch sử xử lý',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              if (sortedLogs.isEmpty)
                Text(
                  'Chưa có cập nhật xử lý nào.',
                  style: TextStyle(
                    fontSize: 13,
                    color: context.secondaryTextColor,
                  ),
                )
              else
                for (var i = 0; i < sortedLogs.length; i++)
                  _TimelineEntry(
                    log: sortedLogs[i],
                    isLast: i == sortedLogs.length - 1,
                    statusColors: _statusColors(sortedLogs[i].status),
                    onTapImage: _openImageZoom,
                  ),
            ],
          ),
        ),
      ],
    );
  }

  ({Color bg, Color fg}) _statusColors(ReportStatus status) {
    return switch (status) {
      ReportStatus.pending => (
          bg: CitizenPalette.pendingBg,
          fg: CitizenPalette.pendingFg,
        ),
      ReportStatus.inProgress => (
          bg: CitizenPalette.progressBg,
          fg: CitizenPalette.progressFg,
        ),
      ReportStatus.pendingVerification => (
          bg: AppColors.blueberry10,
          fg: AppColors.blueberry100,
        ),
      ReportStatus.resolved => (
          bg: CitizenPalette.resolvedBg,
          fg: CitizenPalette.resolvedFg,
        ),
      ReportStatus.closed => (
          bg: AppColors.mono20,
          fg: AppColors.mono80,
        ),
      ReportStatus.reopened => (
          bg: AppColors.rambutan10,
          fg: AppColors.rambutan100,
        ),
      ReportStatus.rejected => (
          bg: AppColors.rambutan10,
          fg: AppColors.rambutan100,
        ),
      ReportStatus.cancelled => (
          bg: AppColors.mono20,
          fg: AppColors.mono60,
        ),
    };
  }

  ({Color bg, Color fg}) _priorityColors(ReportPriority priority) {
    return switch (priority) {
      ReportPriority.low => (
          bg: AppColors.mono20,
          fg: AppColors.mono80,
        ),
      ReportPriority.medium => (
          bg: CitizenPalette.pendingBg,
          fg: CitizenPalette.pendingFg,
        ),
      ReportPriority.high => (
          bg: AppColors.rambutan10,
          fg: AppColors.rambutan100,
        ),
    };
  }
}

class _BadgePill extends StatelessWidget {
  const _BadgePill({
    required this.label,
    required this.bg,
    required this.fg,
    this.icon,
  });

  final String label;
  final Color bg;
  final Color fg;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: context.secondaryTextColor),
          const SizedBox(width: 8),
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: context.secondaryTextColor,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({
    required this.title,
    required this.body,
    required this.bg,
    required this.fg,
    required this.icon,
  });

  final String title;
  final String body;
  final Color bg;
  final Color fg;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: TextStyle(fontSize: 13, color: fg),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ImageGalleryCard extends StatelessWidget {
  const _ImageGalleryCard({
    required this.title,
    required this.images,
    required this.onTapImage,
  });

  final String title;
  final List<String> images;
  final ValueChanged<String> onTapImage;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CitizenPalette.card(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CitizenPalette.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: images
                .map(
                  (url) => InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => onTapImage(url),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 104,
                        height: 104,
                        child: Image.network(
                          url,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: CitizenPalette.canvas(context),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.broken_image_outlined,
                              color: AppColors.mono60,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _TimelineEntry extends StatelessWidget {
  const _TimelineEntry({
    required this.log,
    required this.isLast,
    required this.statusColors,
    required this.onTapImage,
  });

  final ReportLogItem log;
  final bool isLast;
  final ({Color bg, Color fg}) statusColors;
  final ValueChanged<String> onTapImage;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.only(top: 3),
                  decoration: BoxDecoration(
                    color: isLast ? statusColors.fg : statusColors.bg,
                    shape: BoxShape.circle,
                    border: Border.all(color: statusColors.fg, width: 2),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: CitizenPalette.border(context),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _BadgePill(
                        label: log.status.label,
                        bg: statusColors.bg,
                        fg: statusColors.fg,
                      ),
                      if (log.progressPercent > 0)
                        Text(
                          '${log.progressPercent}%',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: statusColors.fg,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    log.createdAt.toEEEddMMYYYYHHmm(),
                    style: TextStyle(
                      fontSize: 11.5,
                      color: context.secondaryTextColor,
                    ),
                  ),
                  if (log.updatedByName != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Cập nhật bởi: ${log.updatedByName}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: context.secondaryTextColor,
                      ),
                    ),
                  ],
                  if (log.note != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      log.note!,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                  if (log.imageUrl != null) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => onTapImage(log.imageUrl!),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 90,
                          height: 68,
                          child: Image.network(
                            log.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              color: CitizenPalette.canvas(context),
                              child: const Icon(
                                Icons.image_outlined,
                                color: AppColors.mono60,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RateReportBottomSheet extends ConsumerStatefulWidget {
  const _RateReportBottomSheet({required this.reportId});

  final int reportId;

  @override
  ConsumerState<_RateReportBottomSheet> createState() =>
      _RateReportBottomSheetState();
}

class _RateReportBottomSheetState
    extends ConsumerState<_RateReportBottomSheet> {
  int _rating = 5;
  final _noteController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _isSubmitting = true);
    try {
      final result = await ref.read(citizenReportRepositoryProvider).rateReport(
            widget.reportId,
            rating: _rating,
            feedbackNote: _noteController.text,
          );
      if (!mounted) return;
      Navigator.of(context).pop(result);
      context.showSuccessSnackBar(
        _rating <= 2
            ? 'Đã gửi đánh giá. Phản ánh được mở lại để kiểm tra.'
            : 'Cảm ơn bạn đã đánh giá kết quả xử lý!',
      );
    } catch (error) {
      if (!mounted) return;
      context.showErrorSnackBar(Utils.getErrorMessage(error));
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Đánh giá kết quả xử lý',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var star = 1; star <= 5; star++)
                  IconButton(
                    key: ValueKey('rate-star-$star'),
                    iconSize: 38,
                    onPressed: _isSubmitting
                        ? null
                        : () => setState(() => _rating = star),
                    icon: Icon(
                      star <= _rating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: AppColors.cempedak100,
                    ),
                  ),
              ],
            ),
            if (_rating <= 2) ...[
              const SizedBox(height: 8),
              Container(
                key: const ValueKey('low-rating-reopen-warning'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: CitizenPalette.pendingBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: CitizenPalette.pendingFg.withValues(alpha: 0.3),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: CitizenPalette.pendingFg,
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Đánh giá 1–2 sao sẽ tự động mở lại phản ánh để đơn vị xử lý kiểm tra lại.',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: CitizenPalette.pendingFg,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              key: const ValueKey('rate-feedback-field'),
              controller: _noteController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Nhận xét của bạn (không bắt buộc)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const ValueKey('submit-rate-button'),
              onPressed: _isSubmitting ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: CitizenPalette.primaryEmerald,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text(
                _isSubmitting ? 'Đang gửi...' : 'Gửi đánh giá',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReopenReportBottomSheet extends ConsumerStatefulWidget {
  const _ReopenReportBottomSheet({required this.reportId});

  final int reportId;

  @override
  ConsumerState<_ReopenReportBottomSheet> createState() =>
      _ReopenReportBottomSheetState();
}

class _ReopenReportBottomSheetState
    extends ConsumerState<_ReopenReportBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();
  final _picker = ImagePicker();
  final List<({String url, Uint8List bytes})> _photos = [];
  bool _isUploading = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (picked == null || !mounted) return;
      setState(() => _isUploading = true);
      final bytes = await picked.readAsBytes();
      final uploaded =
          await ref.read(citizenReportRepositoryProvider).uploadMedia(
                bytes: bytes,
                filename: picked.name.isEmpty ? 'reopen.jpg' : picked.name,
                mimeType: picked.mimeType,
              );
      if (!mounted) return;
      setState(() {
        _photos.add((url: uploaded.url, bytes: bytes));
      });
    } catch (error) {
      if (!mounted) return;
      context.showErrorSnackBar(Utils.getErrorMessage(error));
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isUploading) return;

    setState(() => _isSubmitting = true);
    try {
      final result =
          await ref.read(citizenReportRepositoryProvider).reopenReport(
                widget.reportId,
                reopenReason: _reasonController.text,
                reopenImages: _photos.map((p) => p.url).toList(),
              );
      if (!mounted) return;
      Navigator.of(context).pop(result);
      context.showSuccessSnackBar('Đã gửi yêu cầu xử lý lại thành công.');
    } catch (error) {
      if (!mounted) return;
      context.showErrorSnackBar(Utils.getErrorMessage(error));
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Yêu cầu xử lý lại',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Vui lòng mô tả rõ lý do sự cố chưa được xử lý triệt để.',
                style: TextStyle(
                  fontSize: 13,
                  color: context.secondaryTextColor,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const ValueKey('reopen-reason-field'),
                controller: _reasonController,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Lý do yêu cầu xử lý lại *',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) {
                    return 'Vui lòng nhập lý do yêu cầu xử lý lại';
                  }
                  if (trimmed.length < 5) {
                    return 'Lý do cần ít nhất 5 ký tự';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: _isUploading || _isSubmitting ? null : _pickPhoto,
                    icon: _isUploading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add_a_photo_outlined, size: 18),
                    label: Text(
                      _isUploading ? 'Đang tải...' : 'Thêm ảnh (tùy chọn)',
                    ),
                  ),
                  for (var i = 0; i < _photos.length; i++)
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.memory(
                            _photos[i].bytes,
                            width: 56,
                            height: 56,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: -6,
                          right: -6,
                          child: Material(
                            color: Colors.black87,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => setState(() => _photos.removeAt(i)),
                              child: const Padding(
                                padding: EdgeInsets.all(2),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const ValueKey('submit-reopen-button'),
                onPressed: _isSubmitting || _isUploading ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: CitizenPalette.pendingFg,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(
                  _isSubmitting ? 'Đang gửi...' : 'Gửi yêu cầu xử lý lại',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
