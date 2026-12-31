import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/domain_enums.dart';
import '../../../extensions/build_context_extension.dart';
import '../../../routing/routes.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/utils.dart';
import '../../common/ui/widgets/quy_nhon_map_view.dart';
import '../model/citizen_report_models.dart';
import '../provider/citizen_report_providers.dart';
import '../provider/feed_providers.dart';
import '../repository/citizen_report_repository.dart';
import 'create_report_screen.dart';
import 'widgets/quy_nhon_hero_header.dart';

const List<({ReportStatus? status, String label})> _kMyReportFilters = [
  (status: null, label: 'Tất cả'),
  (status: ReportStatus.pending, label: 'Chờ duyệt'),
  (status: ReportStatus.inProgress, label: 'Đang xử lý'),
  (status: ReportStatus.pendingVerification, label: 'Chờ nghiệm thu'),
  (status: ReportStatus.resolved, label: 'Đã xử lý'),
  (status: ReportStatus.closed, label: 'Đã đóng'),
  (status: ReportStatus.reopened, label: 'Mở lại'),
  (status: ReportStatus.rejected, label: 'Bị từ chối'),
  (status: ReportStatus.cancelled, label: 'Đã hủy'),
];

class MyReportsScreen extends ConsumerStatefulWidget {
  const MyReportsScreen({super.key});

  @override
  ConsumerState<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends ConsumerState<MyReportsScreen> {
  ReportStatus? _selectedStatus;

  Future<void> _refresh() async {
    ref.invalidate(myReportsProvider);
    final query = myReportsQuery(status: _selectedStatus);
    try {
      await ref.read(myReportsProvider(query).future);
    } catch (_) {
      // Error state is rendered by the provider watcher.
    }
  }

  Future<void> _openCreateReport({ReportDetail? initialReport}) async {
    await Navigator.of(context).push<ReportDetail>(
      MaterialPageRoute<ReportDetail>(
        builder: (_) => CreateReportScreen(initialReport: initialReport),
      ),
    );
  }

  Future<void> _confirmCancelReport(ReportDetail report) async {
    final noteController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hủy phản ánh?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bạn có chắc chắn muốn hủy phản ánh "${report.title}"? Thao tác này không thể hoàn tác.',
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
              key: const ValueKey('confirm-cancel-report-button'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.rambutan100,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Xác nhận hủy'),
            ),
          ],
        );
      },
    );

    final note = noteController.text.trim();
    noteController.dispose();

    if (confirmed != true || !mounted) return;

    try {
      await ref.read(citizenReportRepositoryProvider).cancelReport(
            report.id,
            note: note.isEmpty ? null : note,
          );
      ref.invalidate(myReportsProvider);
      ref.invalidate(feedReportsProvider);
      ref.invalidate(reportDetailProvider(report.id));
      if (!mounted) return;
      context.showSuccessSnackBar('Đã hủy phản ánh thành công.');
    } catch (error) {
      if (!mounted) return;
      context.showErrorSnackBar(Utils.getErrorMessage(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = myReportsQuery(status: _selectedStatus);
    final reportsAsync = ref.watch(myReportsProvider(query));

    return Scaffold(
      backgroundColor: CitizenPalette.canvas(context),
      appBar: AppBar(
        title: const Text(
          'Phản ánh của tôi',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: CitizenPalette.card(context),
        surfaceTintColor: Colors.transparent,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: () => _openCreateReport(),
              style: FilledButton.styleFrom(
                backgroundColor: CitizenPalette.primaryEmerald,
                foregroundColor: Colors.white,
                visualDensity: VisualDensity.compact,
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Gửi mới'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: CitizenPalette.card(context),
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: SizedBox(
              height: 40,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: _kMyReportFilters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final filter = _kMyReportFilters[index];
                  final selected = filter.status == _selectedStatus;
                  return ChoiceChip(
                    key: ValueKey(
                      'my-report-filter-${filter.status?.apiValue ?? 'ALL'}',
                    ),
                    label: Text(
                      filter.label,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? CitizenPalette.resolvedFg
                            : context.primaryTextColor,
                      ),
                    ),
                    selected: selected,
                    selectedColor: CitizenPalette.resolvedBg,
                    backgroundColor: CitizenPalette.canvas(context),
                    side: BorderSide(
                      color: selected
                          ? CitizenPalette.primaryEmerald
                          : CitizenPalette.border(context),
                    ),
                    showCheckmark: false,
                    onSelected: (_) {
                      setState(() => _selectedStatus = filter.status);
                    },
                  );
                },
              ),
            ),
          ),
          Divider(height: 1, color: CitizenPalette.border(context)),
          Expanded(
            child: RefreshIndicator(
              color: CitizenPalette.primaryEmerald,
              onRefresh: _refresh,
              child: reportsAsync.when(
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
                      size: 48,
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
                        onPressed: () => ref.invalidate(myReportsProvider(query)),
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
                data: (page) {
                  if (page.items.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(24),
                      children: [
                        const SizedBox(height: 64),
                        Icon(
                          Icons.assignment_outlined,
                          size: 64,
                          color: context.secondaryTextColor.withValues(alpha: 0.6),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _selectedStatus == null
                              ? 'Bạn chưa gửi phản ánh nào'
                              : 'Không có phản ánh ở trạng thái "${_selectedStatus!.label}"',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Hãy chung tay phản ánh sự cố để xây dựng Quy Nhơn xanh - sạch - đẹp.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: context.secondaryTextColor,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Center(
                          child: FilledButton.icon(
                            onPressed: () => _openCreateReport(),
                            style: FilledButton.styleFrom(
                              backgroundColor: CitizenPalette.primaryEmerald,
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.add_a_photo_outlined),
                            label: const Text('Gửi phản ánh đầu tiên'),
                          ),
                        ),
                      ],
                    );
                  }

                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 960),
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                        itemCount: page.items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final report = page.items[index];
                          return _MyReportCard(
                            report: report,
                            onTap: () => context.push(
                              Routes.reportDetailPath(report.id.toString()),
                            ),
                            onEdit: () =>
                                _openCreateReport(initialReport: report),
                            onCancel: () => _confirmCancelReport(report),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MyReportCard extends StatelessWidget {
  const _MyReportCard({
    required this.report,
    required this.onTap,
    required this.onEdit,
    required this.onCancel,
  });

  final ReportDetail report;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final badgeColors = _statusColors(report.status);
    final isPending = report.status == ReportStatus.pending;

    return Material(
      color: CitizenPalette.card(context),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: ValueKey('my-report-card-${report.id}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: CitizenPalette.border(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 76,
                      height: 76,
                      color: CitizenPalette.canvas(context),
                      child: ReportThumbnail(
                        url: report.displayThumbnail,
                        fallbackIcon: report.isUrgent
                            ? Icons.warning_amber_rounded
                            : Icons.report_problem_outlined,
                        fallbackColor: badgeColors.fg,
                        iconSize: 30,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: badgeColors.bg,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                report.status.label,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: badgeColors.fg,
                                ),
                              ),
                            ),
                            if (report.isUrgent) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.rambutan10,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'Khẩn cấp',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.rambutan100,
                                  ),
                                ),
                              ),
                            ],
                            const Spacer(),
                            Text(
                              '#${report.id}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: context.secondaryTextColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          report.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 14,
                              color: context.secondaryTextColor,
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                report.wardName != null
                                    ? '${report.wardName} · ${report.address}'
                                    : report.address,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.secondaryTextColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 14,
                    color: context.secondaryTextColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    report.timeAgoLabel,
                    style: TextStyle(
                      fontSize: 12,
                      color: context.secondaryTextColor,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Icon(
                    Icons.thumb_up_outlined,
                    size: 14,
                    color: context.secondaryTextColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${report.upvoteCount}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.secondaryTextColor,
                    ),
                  ),
                  const Spacer(),
                  if (isPending) ...[
                    OutlinedButton.icon(
                      key: ValueKey('edit-report-${report.id}'),
                      onPressed: onEdit,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: CitizenPalette.primaryEmerald,
                        side: const BorderSide(
                          color: CitizenPalette.primaryEmerald,
                        ),
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 15),
                      label: const Text('Sửa', style: TextStyle(fontSize: 12.5)),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      key: ValueKey('cancel-report-${report.id}'),
                      onPressed: onCancel,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.rambutan100,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      icon: const Icon(Icons.cancel_outlined, size: 15),
                      label: const Text('Hủy', style: TextStyle(fontSize: 12.5)),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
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
}
