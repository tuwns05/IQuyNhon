import 'package:flutter/material.dart';

import '../../../../constants/domain_enums.dart';
import '../../../../extensions/build_context_extension.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_theme.dart';
import '../../../citizen/ui/widgets/quy_nhon_hero_header.dart';

String formatTaskDateTime(DateTime? dt) {
  if (dt == null) return '—';
  final local = dt.toLocal();
  final d = local.day.toString().padLeft(2, '0');
  final m = local.month.toString().padLeft(2, '0');
  final y = local.year.toString();
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  return '$d/$m/$y $hh:$mm';
}

class TaskBadge extends StatelessWidget {
  const TaskBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.icon,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData? icon;

  factory TaskBadge.status(ReportStatus status) {
    final (bg, fg) = switch (status) {
      ReportStatus.inProgress => (
          const Color(0xFFE0F2FE),
          const Color(0xFF0369A1),
        ),
      ReportStatus.pendingVerification => (
          const Color(0xFFEDE9FE),
          const Color(0xFF6D28D9),
        ),
      ReportStatus.reopened => (
          const Color(0xFFFFEDD5),
          const Color(0xFFC2410C),
        ),
      ReportStatus.resolved || ReportStatus.closed => (
          CitizenPalette.resolvedBg,
          CitizenPalette.resolvedFg,
        ),
      ReportStatus.rejected || ReportStatus.cancelled => (
          const Color(0xFFF3F4F6),
          const Color(0xFF4B5563),
        ),
      ReportStatus.pending => (
          CitizenPalette.pendingBg,
          CitizenPalette.pendingFg,
        ),
    };
    return TaskBadge(label: status.label, backgroundColor: bg, foregroundColor: fg);
  }

  factory TaskBadge.priority(ReportPriority priority) {
    final (bg, fg, icon) = switch (priority) {
      ReportPriority.high => (
          const Color(0xFFFEE2E2),
          const Color(0xFFB91C1C),
          Icons.priority_high_rounded,
        ),
      ReportPriority.medium => (
          const Color(0xFFFEF3C7),
          const Color(0xFFB45309),
          Icons.flag_outlined,
        ),
      ReportPriority.low => (
          const Color(0xFFECFDF5),
          const Color(0xFF047857),
          Icons.low_priority_rounded,
        ),
    };
    return TaskBadge(
      label: 'Ưu tiên: ${priority.label}',
      backgroundColor: bg,
      foregroundColor: fg,
      icon: icon,
    );
  }

  factory TaskBadge.overdue() {
    return const TaskBadge(
      label: 'Quá hạn',
      backgroundColor: Color(0xFFFEE2E2),
      foregroundColor: Color(0xFFB91C1C),
      icon: Icons.schedule_rounded,
    );
  }

  factory TaskBadge.urgent() {
    return const TaskBadge(
      label: 'Khẩn cấp',
      backgroundColor: Color(0xFFDC2626),
      foregroundColor: Colors.white,
      icon: Icons.warning_amber_rounded,
    );
  }

  factory TaskBadge.unacknowledged() {
    return const TaskBadge(
      label: 'Chưa tiếp nhận',
      backgroundColor: Color(0xFFFFF4D6),
      foregroundColor: Color(0xFF9A6700),
      icon: Icons.mark_email_unread_outlined,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foregroundColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.title10.copyWith(
                color: foregroundColor,
                fontSize: 11,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TaskPhotoGalleryStrip extends StatelessWidget {
  const TaskPhotoGalleryStrip({
    super.key,
    required this.images,
    required this.emptyText,
    this.height = 96,
  });

  final List<String> images;
  final String emptyText;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (images.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: context.isDarkMode
              ? Colors.white.withValues(alpha: 0.04)
              : const Color(0xFFF3F6F4),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: CitizenPalette.border(context)),
        ),
        child: Row(
          children: [
            Icon(
              Icons.photo_library_outlined,
              size: 18,
              color: context.secondaryTextColor,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                emptyText,
                style: AppTheme.body12.copyWith(
                  color: context.secondaryTextColor,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: images.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final url = images[index];
          return GestureDetector(
            onTap: () => _openFullScreen(context, images, index),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: height * 1.18,
                height: height,
                child: Image.network(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: AppColors.mono20,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.broken_image_outlined,
                      color: AppColors.mono60,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _openFullScreen(
    BuildContext context,
    List<String> urls,
    int initialIndex,
  ) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => _FullScreenNetworkPhotosDialog(
        images: urls,
        initialIndex: initialIndex,
      ),
    );
  }
}

class _FullScreenNetworkPhotosDialog extends StatefulWidget {
  const _FullScreenNetworkPhotosDialog({
    required this.images,
    required this.initialIndex,
  });

  final List<String> images;
  final int initialIndex;

  @override
  State<_FullScreenNetworkPhotosDialog> createState() =>
      _FullScreenNetworkPhotosDialogState();
}

class _FullScreenNetworkPhotosDialogState
    extends State<_FullScreenNetworkPhotosDialog> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: widget.images.length,
            onPageChanged: (index) => setState(() => _currentIndex = index),
            itemBuilder: (context, index) {
              return InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: Center(
                  child: Image.network(
                    widget.images[index],
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white54,
                      size: 64,
                    ),
                  ),
                ),
              );
            },
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Text(
                    '${_currentIndex + 1} / ${widget.images.length}',
                    style: AppTheme.title14.copyWith(color: Colors.white),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
