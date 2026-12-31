import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../../constants/domain_enums.dart';
import '../../../extensions/build_context_extension.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';
import '../../citizen/ui/widgets/quy_nhon_hero_header.dart';
import '../../common/ui/widgets/quy_nhon_map_view.dart';
import '../model/agency_task_models.dart';
import '../provider/agency_task_providers.dart';
import '../repository/agency_task_repository.dart';
import 'widgets/task_badges.dart';

class _UploadedPhotoDraft {
  const _UploadedPhotoDraft({
    required this.url,
    required this.bytes,
    required this.filename,
  });

  final String url;
  final Uint8List bytes;
  final String filename;
}

class FieldOperationScreen extends ConsumerStatefulWidget {
  const FieldOperationScreen({
    super.key,
    this.selectedTask,
    this.onSelectTaskTab,
    this.enableMapTiles = true,
  });

  final AgencyTaskItem? selectedTask;
  final VoidCallback? onSelectTaskTab;
  final bool enableMapTiles;

  @override
  ConsumerState<FieldOperationScreen> createState() =>
      _FieldOperationScreenState();
}

class _FieldOperationScreenState extends ConsumerState<FieldOperationScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  final TextEditingController _progressNoteController = TextEditingController();
  final TextEditingController _resolutionNoteController =
      TextEditingController();

  AgencyTaskItem? _taskOverride;
  bool _clearedAfterReturn = false;

  double _progressValue = 0;
  bool _isAcknowledging = false;
  bool _isSavingProgress = false;
  bool _isUploadingPhoto = false;
  bool _isSubmittingResolution = false;
  bool _isReturning = false;
  final List<_UploadedPhotoDraft> _capturedPhotos = <_UploadedPhotoDraft>[];

  AgencyTaskItem? get _activeTask {
    if (_clearedAfterReturn) return null;
    final override = _taskOverride;
    final prop = widget.selectedTask;
    if (override != null && prop != null && override.id == prop.id) {
      return override;
    }
    return override ?? prop;
  }

  @override
  void initState() {
    super.initState();
    _syncFromTask(widget.selectedTask, resetDrafts: true);
  }

  @override
  void didUpdateWidget(covariant FieldOperationScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldId = oldWidget.selectedTask?.id;
    final newId = widget.selectedTask?.id;
    if (oldId != newId) {
      _clearedAfterReturn = false;
      _taskOverride = null;
      _syncFromTask(widget.selectedTask, resetDrafts: true);
    } else if (widget.selectedTask != null &&
        widget.selectedTask != oldWidget.selectedTask) {
      _taskOverride = widget.selectedTask;
      _syncFromTask(widget.selectedTask, resetDrafts: false);
    }
  }

  @override
  void dispose() {
    _progressNoteController.dispose();
    _resolutionNoteController.dispose();
    super.dispose();
  }

  void _syncFromTask(AgencyTaskItem? task, {required bool resetDrafts}) {
    if (task == null) return;
    _progressValue = ((task.progressPercent / 5).round() * 5).clamp(0, 100).toDouble();
    if (resetDrafts) {
      _progressNoteController.clear();
      _resolutionNoteController.clear();
      _capturedPhotos.clear();
    }
  }

  String _buildDirectionsUrl(AgencyTaskItem task) {
    final lat = task.lat;
    final lng = task.lng;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return 'https://maps.apple.com/?daddr=$lat,$lng';
    }
    return 'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng';
  }

  void _openDirections(AgencyTaskItem task) {
    context.tryLaunchUrl(_buildDirectionsUrl(task));
  }

  void _applyUpdatedTask(AgencyTaskItem updated) {
    setState(() {
      _taskOverride = updated;
      _progressValue =
          ((updated.progressPercent / 5).round() * 5).clamp(0, 100).toDouble();
    });
    ref.read(selectedTaskSnapshotProvider.notifier).setTask(updated);
    ref.invalidate(agencyTasksProvider);
  }

  Future<void> _acknowledgeTask(AgencyTaskItem task) async {
    if (_isAcknowledging) return;
    setState(() => _isAcknowledging = true);
    try {
      final updated =
          await ref.read(agencyTaskRepositoryProvider).acknowledgeTask(task.id);
      if (!mounted) return;
      _applyUpdatedTask(updated);
      context.showSuccessSnackBar('Đã tiếp nhận nhiệm vụ #${task.id}');
    } catch (e) {
      if (!mounted) return;
      context.showErrorSnackBar('Không thể tiếp nhận nhiệm vụ: $e');
    } finally {
      if (mounted) setState(() => _isAcknowledging = false);
    }
  }

  Future<void> _saveProgress(AgencyTaskItem task) async {
    if (_isSavingProgress) return;
    setState(() => _isSavingProgress = true);
    try {
      final updated =
          await ref.read(agencyTaskRepositoryProvider).updateProgress(
                taskId: task.id,
                progressPercent: _progressValue.round(),
                note: _progressNoteController.text,
              );
      if (!mounted) return;
      _progressNoteController.clear();
      _applyUpdatedTask(updated);
      context.showSuccessSnackBar(
        'Đã cập nhật tiến độ: ${updated.progressPercent}%',
      );
    } catch (e) {
      if (!mounted) return;
      context.showErrorSnackBar('Không thể cập nhật tiến độ: $e');
    } finally {
      if (mounted) setState(() => _isSavingProgress = false);
    }
  }

  /// Camera-only photo capture (FR-CB05). Uploads raw bytes via multipart/form-data
  /// so it works identically on Chrome Web and Mobile.
  Future<void> _captureResolutionPhoto() async {
    if (_isUploadingPhoto) return;
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 82,
      );
      if (picked == null || !mounted) return;

      setState(() => _isUploadingPhoto = true);
      final bytes = await picked.readAsBytes();
      final media =
          await ref.read(agencyTaskRepositoryProvider).uploadResolutionImage(
                bytes: bytes,
                filename: picked.name,
              );
      if (!mounted) return;
      setState(() {
        _capturedPhotos.add(
          _UploadedPhotoDraft(
            url: media.url,
            bytes: bytes,
            filename: picked.name,
          ),
        );
      });
      context.showSuccessSnackBar('Đã tải ảnh minh chứng lên hệ thống');
    } catch (e) {
      if (!mounted) return;
      context.showErrorSnackBar('Không thể chụp hoặc tải ảnh: $e');
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  Future<void> _submitResolution(AgencyTaskItem task) async {
    if (_isSubmittingResolution) return;
    if (_capturedPhotos.isEmpty) {
      context.showWarningSnackBar(
        'Vui lòng chụp ít nhất 1 ảnh kết quả xử lý trước khi nộp.',
      );
      return;
    }

    setState(() => _isSubmittingResolution = true);
    try {
      final updated =
          await ref.read(agencyTaskRepositoryProvider).submitResolution(
                taskId: task.id,
                afterImages: _capturedPhotos.map((p) => p.url).toList(),
                note: _resolutionNoteController.text,
              );
      if (!mounted) return;
      _capturedPhotos.clear();
      _resolutionNoteController.clear();
      _applyUpdatedTask(updated);
      context.showSuccessSnackBar(
        'Đã nộp kết quả xử lý nhiệm vụ #${task.id}. Chờ nghiệm thu.',
      );
    } catch (e) {
      if (!mounted) return;
      context.showErrorSnackBar('Không thể nộp kết quả xử lý: $e');
    } finally {
      if (mounted) setState(() => _isSubmittingResolution = false);
    }
  }

  Future<void> _showReturnDialog(AgencyTaskItem task) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _ReturnTaskDialog(taskId: task.id),
    );
    if (reason == null || !mounted) return;

    setState(() => _isReturning = true);
    try {
      await ref.read(agencyTaskRepositoryProvider).returnTask(
            taskId: task.id,
            reason: reason,
          );
      if (!mounted) return;
      ref.invalidate(agencyTasksProvider);
      ref.read(selectedTaskIdProvider.notifier).clear();
      ref.read(selectedTaskSnapshotProvider.notifier).clear();
      setState(() {
        _taskOverride = null;
        _clearedAfterReturn = true;
        _capturedPhotos.clear();
        _progressNoteController.clear();
        _resolutionNoteController.clear();
      });
      context.showSuccessSnackBar(
        'Đã trả nhiệm vụ #${task.id} về điều phối viên.',
      );
      widget.onSelectTaskTab?.call();
    } catch (e) {
      if (!mounted) return;
      context.showErrorSnackBar('Không thể trả nhiệm vụ: $e');
    } finally {
      if (mounted) setState(() => _isReturning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final task = _activeTask;

    return Scaffold(
      backgroundColor: CitizenPalette.canvas(context),
      appBar: AppBar(
        backgroundColor: CitizenPalette.card(context),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          task == null ? 'Tác nghiệp hiện trường' : 'Nhiệm vụ #${task.id}',
          style: AppTheme.title18.copyWith(color: context.primaryTextColor),
        ),
        actions: [
          if (task != null && widget.onSelectTaskTab != null)
            TextButton.icon(
              onPressed: widget.onSelectTaskTab,
              icon: const Icon(Icons.list_alt_rounded, size: 18),
              label: const Text('Danh sách'),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: CitizenPalette.border(context)),
        ),
      ),
      body: task == null
          ? _EmptySelectionState(onSelectTaskTab: widget.onSelectTaskTab)
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  children: [
                    _buildSummaryCard(context, task),
                    const SizedBox(height: 14),
                    _buildLocationAndNavigationCard(context, task),
                    const SizedBox(height: 14),
                    _buildPhotosCard(context, task),
                    if (task.needsAcknowledge) ...[
                      const SizedBox(height: 14),
                      _buildAcknowledgeCard(context, task),
                    ],
                    if (task.isInProgress) ...[
                      const SizedBox(height: 14),
                      _buildProgressCard(context, task),
                      const SizedBox(height: 14),
                      _buildResolutionCard(context, task),
                      const SizedBox(height: 14),
                      _buildReturnCard(context, task),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSummaryCard(BuildContext context, AgencyTaskItem task) {
    final citizenDisplay = task.isAnonymous
        ? 'Công dân ẩn danh'
        : [
            if (task.citizenName != null) task.citizenName!,
            if (task.citizenPhone != null) task.citizenPhone!,
          ].join(' • ');

    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              TaskBadge.status(task.statusEnum),
              TaskBadge.priority(task.priorityEnum),
              if (task.isUrgent) TaskBadge.urgent(),
              if (task.isOverdue) TaskBadge.overdue(),
              if (task.needsAcknowledge) TaskBadge.unacknowledged(),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            task.title,
            style: AppTheme.title20.copyWith(
              color: context.primaryTextColor,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            task.description,
            style: AppTheme.body14.copyWith(
              color: context.secondaryTextColor,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: CitizenPalette.border(context)),
          const SizedBox(height: 12),
          _InfoRow(
            icon: Icons.category_outlined,
            label: 'Danh mục',
            value: task.categoryName ?? 'Chưa phân loại',
          ),
          _InfoRow(
            icon: Icons.person_outline_rounded,
            label: 'Người phản ánh',
            value: citizenDisplay.isEmpty ? 'Không có thông tin' : citizenDisplay,
          ),
          _InfoRow(
            icon: Icons.business_outlined,
            label: 'Đơn vị xử lý',
            value: task.assignedAgencyName ?? task.assignedAgencyCode ?? '—',
          ),
          _InfoRow(
            icon: Icons.badge_outlined,
            label: 'Cán bộ tiếp nhận',
            value: task.handledByName ?? 'Chưa tiếp nhận',
          ),
          _InfoRow(
            icon: Icons.event_outlined,
            label: 'Hạn hoàn thành',
            value: formatTaskDateTime(task.dueDate),
            valueColor: task.isOverdue ? const Color(0xFFB91C1C) : null,
          ),
          _InfoRow(
            icon: Icons.schedule_outlined,
            label: 'Ngày gửi',
            value: formatTaskDateTime(task.createdAt),
          ),
          if (task.startedAt != null)
            _InfoRow(
              icon: Icons.play_circle_outline_rounded,
              label: 'Bắt đầu xử lý',
              value: formatTaskDateTime(task.startedAt),
            ),
          if (task.resolvedAt != null)
            _InfoRow(
              icon: Icons.check_circle_outline_rounded,
              label: 'Hoàn thành lúc',
              value: formatTaskDateTime(task.resolvedAt),
            ),
        ],
      ),
    );
  }

  Widget _buildLocationAndNavigationCard(
    BuildContext context,
    AgencyTaskItem task,
  ) {
    final target = clampToQuyNhonBounds(LatLng(task.lat, task.lng));

    return _SectionCard(
      title: 'Vị trí & dẫn đường',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.location_on_rounded,
                size: 18,
                color: CitizenPalette.primaryEmerald,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.address,
                      style: AppTheme.subtitle14.copyWith(
                        color: context.primaryTextColor,
                      ),
                    ),
                    if (task.wardName != null)
                      Text(
                        'Phường/Xã: ${task.wardName}',
                        style: AppTheme.body12.copyWith(
                          color: context.secondaryTextColor,
                        ),
                      ),
                    Text(
                      'Tọa độ: ${task.lat.toStringAsFixed(5)}, ${task.lng.toStringAsFixed(5)}',
                      style: AppTheme.body12.copyWith(
                        color: context.secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: 190,
              child: QuyNhonMapView(
                key: ValueKey('task-map-${task.id}'),
                initialTarget: target,
                initialZoom: 15,
                enableTiles: widget.enableMapTiles,
                enableClustering: false,
                interactive: false,
                showAttribution: false,
                pins: [
                  ReportMapPin(
                    id: task.id.toString(),
                    position: target,
                    title: task.title,
                    subtitle: task.address,
                    isUrgent: task.isUrgent,
                    isResolved: task.statusEnum == ReportStatus.resolved ||
                        task.statusEnum == ReportStatus.closed,
                    thumbnailUrl: task.displayThumbnail,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const ValueKey('navigate-maps-button'),
            onPressed: () => _openDirections(task),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0369A1),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            icon: const Icon(Icons.directions_rounded, size: 20),
            label: const Text('Dẫn đường (Google/Apple Maps)'),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotosCard(BuildContext context, AgencyTaskItem task) {
    return _SectionCard(
      title: 'Hình ảnh hiện trường',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ảnh trước xử lý (${task.beforeImages.length})',
            style: AppTheme.subtitle12.copyWith(
              color: context.secondaryTextColor,
            ),
          ),
          const SizedBox(height: 8),
          TaskPhotoGalleryStrip(
            images: task.beforeImages,
            emptyText: 'Chưa có ảnh trước xử lý.',
          ),
          if (task.afterImages.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Ảnh sau xử lý đã nộp (${task.afterImages.length})',
              style: AppTheme.subtitle12.copyWith(
                color: context.secondaryTextColor,
              ),
            ),
            const SizedBox(height: 8),
            TaskPhotoGalleryStrip(
              images: task.afterImages,
              emptyText: 'Chưa có ảnh sau xử lý.',
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAcknowledgeCard(BuildContext context, AgencyTaskItem task) {
    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.mark_email_unread_outlined,
                color: Color(0xFFD97706),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Nhiệm vụ chưa có cán bộ tiếp nhận',
                  style: AppTheme.subtitle14.copyWith(
                    color: context.primaryTextColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Nhấn tiếp nhận để xác nhận bạn phụ trách xử lý hiện trường nhiệm vụ này.',
            style: AppTheme.body12.copyWith(color: context.secondaryTextColor),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const ValueKey('operation-ack-button'),
            onPressed: _isAcknowledging ? null : () => _acknowledgeTask(task),
            style: FilledButton.styleFrom(
              backgroundColor: CitizenPalette.primaryEmerald,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            icon: _isAcknowledging
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check_circle_outline_rounded, size: 20),
            label: const Text('Tiếp nhận nhiệm vụ'),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressCard(BuildContext context, AgencyTaskItem task) {
    return _SectionCard(
      title: 'Cập nhật tiến độ',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Mức độ hoàn thành',
                style: AppTheme.body14.copyWith(
                  color: context.secondaryTextColor,
                ),
              ),
              Text(
                '${_progressValue.round()}%',
                key: const ValueKey('progress-percent-label'),
                style: AppTheme.title18.copyWith(
                  color: CitizenPalette.primaryEmerald,
                ),
              ),
            ],
          ),
          Slider(
            key: const ValueKey('progress-slider'),
            value: _progressValue,
            min: 0,
            max: 100,
            divisions: 20,
            label: '${_progressValue.round()}%',
            activeColor: CitizenPalette.primaryEmerald,
            onChanged: (value) => setState(() => _progressValue = value),
          ),
          const SizedBox(height: 6),
          TextField(
            key: const ValueKey('progress-note-field'),
            controller: _progressNoteController,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: 'Ghi chú tiến độ (tùy chọn)',
              hintText: 'Ví dụ: Đã rào chắn và đặt biển cảnh báo...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const ValueKey('save-progress-button'),
            onPressed: _isSavingProgress ? null : () => _saveProgress(task),
            style: FilledButton.styleFrom(
              backgroundColor: CitizenPalette.primaryEmerald,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            icon: _isSavingProgress
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.save_outlined, size: 20),
            label: const Text('Lưu tiến độ'),
          ),
        ],
      ),
    );
  }

  Widget _buildResolutionCard(BuildContext context, AgencyTaskItem task) {
    return _SectionCard(
      title: 'Nộp kết quả xử lý',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: CitizenPalette.primaryEmerald.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.camera_alt_outlined,
                  size: 18,
                  color: CitizenPalette.primaryEmerald,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Bắt buộc chụp ảnh trực tiếp bằng camera tại hiện trường (không hỗ trợ chọn từ thư viện).',
                    style: AppTheme.body12.copyWith(
                      color: const Color(0xFF065F46),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const ValueKey('capture-camera-button'),
            onPressed: _isUploadingPhoto ? null : _captureResolutionPhoto,
            style: OutlinedButton.styleFrom(
              foregroundColor: CitizenPalette.primaryEmerald,
              side: const BorderSide(color: CitizenPalette.primaryEmerald),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            icon: _isUploadingPhoto
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: CitizenPalette.primaryEmerald,
                    ),
                  )
                : const Icon(Icons.photo_camera_rounded, size: 20),
            label: Text(
              _isUploadingPhoto
                  ? 'Đang tải ảnh lên...'
                  : 'Chụp ảnh kết quả bằng camera',
            ),
          ),
          if (_capturedPhotos.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _capturedPhotos.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final photo = _capturedPhotos[index];
                  return Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.memory(
                          photo.bytes,
                          width: 108,
                          height: 92,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 108,
                            height: 92,
                            color: AppColors.mono20,
                            child: const Icon(Icons.broken_image_outlined),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: InkWell(
                          onTap: () =>
                              setState(() => _capturedPhotos.removeAt(index)),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('resolution-note-field'),
            controller: _resolutionNoteController,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Ghi chú kết quả xử lý (tùy chọn)',
              hintText: 'Mô tả công việc đã hoàn tất tại hiện trường...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const ValueKey('submit-resolution-button'),
            onPressed:
                _isSubmittingResolution || _isUploadingPhoto
                    ? null
                    : () => _submitResolution(task),
            style: FilledButton.styleFrom(
              backgroundColor: CitizenPalette.primaryEmeraldDark,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            icon: _isSubmittingResolution
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.cloud_upload_outlined, size: 20),
            label: Text(
              _capturedPhotos.isEmpty
                  ? 'Nộp kết quả xử lý'
                  : 'Nộp kết quả xử lý (${_capturedPhotos.length} ảnh)',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReturnCard(BuildContext context, AgencyTaskItem task) {
    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Không đúng thẩm quyền hoặc cần điều phối lại?',
            style: AppTheme.subtitle14.copyWith(
              color: context.primaryTextColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Trả nhiệm vụ kèm lý do rõ ràng để điều phối viên xem xét và chuyển đơn vị phù hợp.',
            style: AppTheme.body12.copyWith(color: context.secondaryTextColor),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const ValueKey('return-task-button'),
            onPressed: _isReturning ? null : () => _showReturnDialog(task),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.rambutan100,
              side: const BorderSide(color: AppColors.rambutan100),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            icon: _isReturning
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.rambutan100,
                    ),
                  )
                : const Icon(Icons.assignment_return_outlined, size: 20),
            label: const Text('Trả nhiệm vụ'),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    this.title,
    required this.child,
  });

  final String? title;
  final Widget child;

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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: AppTheme.title16.copyWith(color: context.primaryTextColor),
            ),
            const SizedBox(height: 12),
          ],
          child,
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
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: context.secondaryTextColor),
          const SizedBox(width: 8),
          SizedBox(
            width: 126,
            child: Text(
              label,
              style: AppTheme.body12.copyWith(
                color: context.secondaryTextColor,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTheme.subtitle12.copyWith(
                color: valueColor ?? context.primaryTextColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySelectionState extends StatelessWidget {
  const _EmptySelectionState({this.onSelectTaskTab});

  final VoidCallback? onSelectTaskTab;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: CitizenPalette.card(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: CitizenPalette.border(context)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.engineering_outlined,
                size: 60,
                color: CitizenPalette.primaryEmerald,
              ),
              const SizedBox(height: 16),
              Text(
                'Chưa chọn nhiệm vụ',
                style: AppTheme.title20.copyWith(
                  color: context.primaryTextColor,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Vui lòng chọn một nhiệm vụ từ Danh sách công việc để xem chi tiết, dẫn đường và cập nhật tiến độ xử lý.',
                style: AppTheme.body14.copyWith(
                  color: context.secondaryTextColor,
                ),
                textAlign: TextAlign.center,
              ),
              if (onSelectTaskTab != null) ...[
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: onSelectTaskTab,
                  style: FilledButton.styleFrom(
                    backgroundColor: CitizenPalette.primaryEmerald,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.task_outlined, size: 18),
                  label: const Text('Mở Danh sách công việc'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ReturnTaskDialog extends StatefulWidget {
  const _ReturnTaskDialog({required this.taskId});

  final int taskId;

  @override
  State<_ReturnTaskDialog> createState() => _ReturnTaskDialogState();
}

class _ReturnTaskDialogState extends State<_ReturnTaskDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = _controller.text.trim();
    if (reason.length < 5) {
      setState(() => _errorText = 'Vui lòng nhập lý do tối thiểu 5 ký tự');
      return;
    }
    Navigator.of(context).pop(reason);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'Trả nhiệm vụ #${widget.taskId}',
        style: AppTheme.title18,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Nhập lý do trả nhiệm vụ để điều phối viên tiếp nhận và phân công lại:',
            style: AppTheme.body14.copyWith(color: context.secondaryTextColor),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('return-reason-field'),
            controller: _controller,
            maxLines: 3,
            autofocus: true,
            onChanged: (_) {
              if (_errorText != null) setState(() => _errorText = null);
            },
            decoration: InputDecoration(
              labelText: 'Lý do trả nhiệm vụ *',
              hintText: 'Ví dụ: Sự cố thuộc phạm vi đơn vị cấp thoát nước...',
              errorText: _errorText,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        FilledButton(
          key: const ValueKey('confirm-return-button'),
          onPressed: _submit,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.rambutan100,
            foregroundColor: Colors.white,
          ),
          child: const Text('Xác nhận trả'),
        ),
      ],
    );
  }
}
