import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../../extensions/build_context_extension.dart';
import '../../../routing/routes.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/utils.dart';
import '../../common/location/device_location_service.dart';
import '../../common/ui/widgets/quy_nhon_map_view.dart';
import '../model/citizen_report_models.dart';
import '../provider/citizen_report_providers.dart';
import '../provider/feed_providers.dart';
import '../repository/citizen_report_repository.dart';
import 'widgets/quy_nhon_hero_header.dart';

class _UploadedPhotoEntry {
  const _UploadedPhotoEntry({
    required this.url,
    this.thumbnailUrl,
    this.localBytes,
  });

  final String url;
  final String? thumbnailUrl;
  final Uint8List? localBytes;
}

class CreateReportScreen extends ConsumerStatefulWidget {
  const CreateReportScreen({
    super.key,
    this.initialReport,
    this.enableMapTiles = true,
  });

  final ReportDetail? initialReport;
  final bool enableMapTiles;

  @override
  ConsumerState<CreateReportScreen> createState() => _CreateReportScreenState();
}

class _CreateReportScreenState extends ConsumerState<CreateReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  final _mapController = MapController();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _addressController;

  int? _selectedCategoryId;
  bool _isAnonymous = false;

  LatLng? _selectedPoint;
  String? _wardName;
  String? _formattedArea;
  String? _locationError;
  List<NearbyDuplicate> _nearbyDuplicates = const [];
  bool _isResolvingGeo = false;
  bool _isLocating = false;
  bool _hasPromptedAddressLocation = false;
  int _geoRequestId = 0;

  final List<_UploadedPhotoEntry> _photos = [];
  int _uploadingCount = 0;
  bool _isSubmitting = false;

  bool get _isEditMode => widget.initialReport != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialReport;
    _titleController = TextEditingController(text: initial?.title ?? '');
    _descriptionController =
        TextEditingController(text: initial?.description ?? '');
    _addressController = TextEditingController(text: initial?.address ?? '');
    _selectedCategoryId = initial?.categoryId;
    _isAnonymous = initial?.isAnonymous ?? false;
    if (initial != null) {
      _selectedPoint = LatLng(initial.lat, initial.lng);
      _wardName = initial.wardName;
      for (var i = 0; i < initial.beforeImages.length; i++) {
        _photos.add(
          _UploadedPhotoEntry(
            url: initial.beforeImages[i],
            thumbnailUrl: i == 0 ? initial.thumbnailUrl : null,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _fetchCurrentLocation({bool silentIfUnavailable = false}) async {
    if (_isLocating) return;
    setState(() => _isLocating = true);

    try {
      final result = await ref
          .read(deviceLocationServiceProvider)
          .requestAndFetchCurrentLocation();
      if (!mounted) return;

      if (!result.isSuccess || result.position == null) {
        switch (result.failure) {
          case LocationFailureReason.permissionDenied:
            context.showWarningSnackBar(
              'Bạn cần cho phép (Allow) quyền truy cập vị trí để tự động lấy địa chỉ hiện tại.',
            );
            break;
          case LocationFailureReason.permissionDeniedForever:
            context.showErrorSnackBar(
              'Quyền vị trí đang bị chặn. Vui lòng bật lại quyền Vị trí trong cài đặt trình duyệt/thiết bị.',
            );
            break;
          case LocationFailureReason.serviceDisabled:
            context.showWarningSnackBar(
              'Dịch vụ định vị (GPS) đang tắt. Vui lòng bật GPS để lấy vị trí hiện tại.',
            );
            break;
          case LocationFailureReason.unavailable:
          case null:
            if (!silentIfUnavailable) {
              context.showErrorSnackBar(
                'Không thể lấy vị trí hiện tại. Bạn có thể chạm trực tiếp trên bản đồ để chọn.',
              );
            }
            break;
        }
        return;
      }

      final position = result.position!;
      await _onMapTap(position);
      if (!mounted) return;

      if (isWithinQuyNhonBounds(position.latitude, position.longitude)) {
        try {
          _mapController.move(position, 16.0);
        } catch (_) {
          // Safe fallback if map controller is not yet attached.
        }
      }

      final resolvedAddress = result.streetAddress?.trim().isNotEmpty == true
          ? result.streetAddress!.trim()
          : (_locationError == null ? (_formattedArea ?? _wardName) : null);

      if (resolvedAddress != null && resolvedAddress.isNotEmpty) {
        _addressController.text = resolvedAddress;
        _addressController.selection = TextSelection.collapsed(
          offset: resolvedAddress.length,
        );
      }

      if (_locationError == null &&
          isWithinQuyNhonBounds(position.latitude, position.longitude)) {
        context.showSuccessSnackBar('Đã lấy vị trí và địa chỉ hiện tại.');
      }
    } finally {
      if (mounted) {
        setState(() => _isLocating = false);
      }
    }
  }

  Future<void> _onMapTap(LatLng point) async {
    final reqId = ++_geoRequestId;
    setState(() {
      _selectedPoint = point;
      _locationError = null;
      _nearbyDuplicates = const [];
      _wardName = null;
      _formattedArea = null;
    });

    if (!isWithinQuyNhonBounds(point.latitude, point.longitude)) {
      setState(() {
        _isResolvingGeo = false;
        _locationError =
            'Vị trí nằm ngoài khu vực TP. Quy Nhơn. Vui lòng chọn lại trên bản đồ.';
      });
      return;
    }

    setState(() => _isResolvingGeo = true);
    try {
      final result = await ref
          .read(citizenReportRepositoryProvider)
          .reverseGeocode(
            lat: point.latitude,
            lng: point.longitude,
            checkDuplicate: true,
            radiusMeters: 50,
          );
      if (!mounted || reqId != _geoRequestId) return;
      if (!result.isWithinQuyNhon) {
        setState(() {
          _isResolvingGeo = false;
          _locationError =
              'Tọa độ nằm ngoài khu vực Quy Nhơn. Hệ thống chỉ tiếp nhận phản ánh trong địa bàn Quy Nhơn.';
        });
        return;
      }
      setState(() {
        _isResolvingGeo = false;
        _wardName = result.wardName;
        _formattedArea = result.formattedArea;
        _nearbyDuplicates = result.nearbyDuplicates
            .where((d) => d.id != widget.initialReport?.id)
            .toList();
        _locationError = null;
      });
    } catch (error) {
      if (!mounted || reqId != _geoRequestId) return;
      setState(() {
        _isResolvingGeo = false;
        _locationError = Utils.getErrorMessage(error);
      });
    }
  }

  Future<void> _pickAndUploadImages({required bool fromCamera}) async {
    try {
      final List<XFile> picked;
      if (fromCamera) {
        final single = await _picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 85,
          maxWidth: 1600,
        );
        picked = single == null ? const [] : [single];
      } else {
        picked = await _picker.pickMultiImage(
          imageQuality: 85,
          maxWidth: 1600,
        );
      }

      if (picked.isEmpty || !mounted) return;

      final remaining = (5 - _photos.length - _uploadingCount).clamp(0, 5);
      if (remaining == 0) {
        context.showWarningSnackBar('Chỉ có thể đính kèm tối đa 5 ảnh.');
        return;
      }

      final toUpload = picked.take(remaining).toList();
      if (picked.length > remaining) {
        context.showWarningSnackBar(
          'Chỉ thêm $remaining ảnh để không vượt quá giới hạn 5 ảnh.',
        );
      }

      final repository = ref.read(citizenReportRepositoryProvider);
      for (final file in toUpload) {
        if (!mounted) return;
        setState(() => _uploadingCount += 1);
        try {
          final bytes = await file.readAsBytes();
          final uploaded = await repository.uploadMedia(
            bytes: bytes,
            filename: file.name.isEmpty ? 'report_image.jpg' : file.name,
            mimeType: file.mimeType,
          );
          if (!mounted) return;
          setState(() {
            _photos.add(
              _UploadedPhotoEntry(
                url: uploaded.url,
                thumbnailUrl: uploaded.thumbnailUrl,
                localBytes: bytes,
              ),
            );
          });
        } catch (error) {
          if (!mounted) return;
          context.showErrorSnackBar(
            'Tải ảnh thất bại: ${Utils.getErrorMessage(error)}',
          );
        } finally {
          if (mounted) {
            setState(() => _uploadingCount -= 1);
          }
        }
      }
    } catch (error) {
      if (!mounted) return;
      context.showErrorSnackBar(
        'Không thể chọn ảnh: ${Utils.getErrorMessage(error)}',
      );
    }
  }

  Future<void> _submit() async {
    context.hideKeyboard();
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategoryId == null) {
      context.showWarningSnackBar('Vui lòng chọn danh mục phản ánh.');
      return;
    }

    if (_selectedPoint == null) {
      setState(() {
        _locationError = 'Vui lòng chạm vào bản đồ để chọn vị trí sự cố.';
      });
      context.showWarningSnackBar('Vui lòng chọn vị trí trên bản đồ.');
      return;
    }

    if (_locationError != null ||
        !isWithinQuyNhonBounds(
          _selectedPoint!.latitude,
          _selectedPoint!.longitude,
        )) {
      context.showErrorSnackBar(
        _locationError ?? 'Vị trí nằm ngoài địa bàn TP. Quy Nhơn.',
      );
      return;
    }

    if (_uploadingCount > 0) {
      context.showWarningSnackBar('Vui lòng chờ ảnh tải lên hoàn tất.');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final repository = ref.read(citizenReportRepositoryProvider);
      final beforeImages = _photos.map((p) => p.url).toList();
      final thumbnailUrl = _photos.isNotEmpty
          ? (_photos.first.thumbnailUrl ?? _photos.first.url)
          : null;

      final ReportDetail saved;
      if (_isEditMode) {
        saved = await repository.updateReport(
          widget.initialReport!.id,
          UpdateReportRequest(
            title: _titleController.text,
            description: _descriptionController.text,
            lat: _selectedPoint!.latitude,
            lng: _selectedPoint!.longitude,
            address: _addressController.text,
            categoryId: _selectedCategoryId,
            beforeImages: beforeImages,
            thumbnailUrl: thumbnailUrl,
            clearThumbnailUrl: beforeImages.isEmpty,
            isAnonymous: _isAnonymous,
          ),
        );
        ref.invalidate(reportDetailProvider(saved.id));
      } else {
        saved = await repository.createReport(
          CreateReportRequest(
            title: _titleController.text,
            description: _descriptionController.text,
            lat: _selectedPoint!.latitude,
            lng: _selectedPoint!.longitude,
            address: _addressController.text,
            categoryId: _selectedCategoryId!,
            beforeImages: beforeImages,
            thumbnailUrl: thumbnailUrl,
            isAnonymous: _isAnonymous,
          ),
        );
      }

      ref.invalidate(myReportsProvider);
      ref.invalidate(feedReportsProvider);

      if (!mounted) return;
      context.showSuccessSnackBar(
        _isEditMode
            ? 'Đã cập nhật phản ánh thành công.'
            : 'Đã gửi phản ánh thành công. Cảm ơn bạn!',
      );
      Navigator.of(context).pop(saved);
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
    final isWide = MediaQuery.sizeOf(context).width >= 840;
    final categoriesAsync = ref.watch(reportCategoriesProvider);

    final mapSection = _buildMapSection(context);
    final formSection = _buildFormSection(context, categoriesAsync);

    return Scaffold(
      backgroundColor: CitizenPalette.canvas(context),
      appBar: AppBar(
        title: Text(
          _isEditMode ? 'Chỉnh sửa phản ánh' : 'Gửi phản ánh mới',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: CitizenPalette.card(context),
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: isWide
              ? Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1120),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 5,
                            child: SingleChildScrollView(child: mapSection),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            flex: 6,
                            child: SingleChildScrollView(child: formSection),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    mapSection,
                    const SizedBox(height: 16),
                    formSection,
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildMapSection(BuildContext context) {
    final pins = _selectedPoint == null
        ? const <ReportMapPin>[]
        : [
            ReportMapPin(
              id: 'selected',
              position: _selectedPoint!,
              title: 'Vị trí phản ánh',
              subtitle: _wardName,
              isUrgent: _locationError != null,
            ),
          ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CitizenPalette.card(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: CitizenPalette.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.pin_drop_rounded,
                color: CitizenPalette.primaryEmerald,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Chọn vị trí sự cố trên bản đồ',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
              if (_isResolvingGeo)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: CitizenPalette.primaryEmerald,
                  ),
                )
              else
                TextButton.icon(
                  onPressed: _isLocating ? null : _fetchCurrentLocation,
                  style: TextButton.styleFrom(
                    foregroundColor: CitizenPalette.primaryEmerald,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 32),
                  ),
                  icon: _isLocating
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: CitizenPalette.primaryEmerald,
                          ),
                        )
                      : const Icon(Icons.my_location_rounded, size: 16),
                  label: const Text(
                    'Vị trí của tôi',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Chạm vào bản đồ để ghim chính xác nơi xảy ra sự cố (trong địa bàn Quy Nhơn).',
            style: TextStyle(
              fontSize: 12.5,
              color: context.secondaryTextColor,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: 250,
              width: double.infinity,
              child: QuyNhonMapView(
                key: const ValueKey('create-report-map'),
                mapController: _mapController,
                initialTarget: _selectedPoint ?? kQuyNhonCenter,
                initialZoom: _selectedPoint != null ? 15.5 : 13.5,
                enableTiles: widget.enableMapTiles,
                enableClustering: false,
                pins: pins,
                onTap: (_, point) => _onMapTap(point),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_selectedPoint != null && _locationError == null)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (_wardName != null)
                  Chip(
                    key: const ValueKey('resolved-ward-chip'),
                    avatar: const Icon(
                      Icons.location_city_rounded,
                      size: 16,
                      color: CitizenPalette.primaryEmerald,
                    ),
                    label: Text(
                      _formattedArea ?? _wardName!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: CitizenPalette.resolvedFg,
                      ),
                    ),
                    backgroundColor: CitizenPalette.resolvedBg,
                    side: BorderSide.none,
                    visualDensity: VisualDensity.compact,
                  ),
                Chip(
                  avatar: const Icon(Icons.my_location_rounded, size: 15),
                  label: Text(
                    '${_selectedPoint!.latitude.toStringAsFixed(5)}, ${_selectedPoint!.longitude.toStringAsFixed(5)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          if (_locationError != null) ...[
            Container(
              key: const ValueKey('location-error-banner'),
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.rambutan10,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.rambutan100.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: AppColors.rambutan100,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _locationError!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.rambutan100,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_nearbyDuplicates.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              key: const ValueKey('nearby-duplicates-banner'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: CitizenPalette.pendingBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: CitizenPalette.pendingFg.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: CitizenPalette.pendingFg,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Phát hiện ${_nearbyDuplicates.length} phản ánh tương tự trong bán kính 50m',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: CitizenPalette.pendingFg,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ..._nearbyDuplicates.take(3).map(
                        (dup) => InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => context
                              .push(Routes.reportDetailPath(dup.id.toString())),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        dup.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF5C3D00),
                                        ),
                                      ),
                                      Text(
                                        '${dup.status.label} · Cách ${dup.distanceMeters.round()}m · ${dup.address}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: Color(0xFF7C5300),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                  color: CitizenPalette.pendingFg,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFormSection(
    BuildContext context,
    AsyncValue<List<ReportCategory>> categoriesAsync,
  ) {
    return Container(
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
            'Thông tin phản ánh',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          categoriesAsync.when(
            loading: () => const LinearProgressIndicator(
              color: CitizenPalette.primaryEmerald,
            ),
            error: (err, _) => Row(
              children: [
                Expanded(
                  child: Text(
                    'Không tải được danh mục: ${Utils.getErrorMessage(err)}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.rambutan100,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(reportCategoriesProvider),
                  child: const Text('Thử lại'),
                ),
              ],
            ),
            data: (categories) {
              final hasSelected = _selectedCategoryId != null &&
                  categories.any((c) => c.id == _selectedCategoryId);
              return DropdownButtonFormField<int>(
                key: ValueKey('category-dropdown-${categories.length}'),
                initialValue: hasSelected ? _selectedCategoryId : null,
                decoration: const InputDecoration(
                  labelText: 'Danh mục sự cố *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: categories
                    .map(
                      (c) => DropdownMenuItem<int>(
                        value: c.id,
                        child: Text(c.name, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (value) =>
                    setState(() => _selectedCategoryId = value),
                validator: (value) =>
                    value == null ? 'Vui lòng chọn danh mục' : null,
              );
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const ValueKey('report-title-field'),
            controller: _titleController,
            textInputAction: TextInputAction.next,
            maxLength: 150,
            decoration: const InputDecoration(
              labelText: 'Tiêu đề phản ánh *',
              hintText: 'Ví dụ: Hố ga mất nắp đường Nguyễn Tất Thành',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.title_rounded),
            ),
            validator: (value) {
              final trimmed = value?.trim() ?? '';
              if (trimmed.isEmpty) return 'Vui lòng nhập tiêu đề phản ánh';
              if (trimmed.length < 5) {
                return 'Tiêu đề cần ít nhất 5 ký tự';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const ValueKey('report-address-field'),
            controller: _addressController,
            textInputAction: TextInputAction.next,
            onTap: () {
              if (!_isEditMode &&
                  !_hasPromptedAddressLocation &&
                  _addressController.text.trim().isEmpty &&
                  !_isLocating) {
                _hasPromptedAddressLocation = true;
                _fetchCurrentLocation(silentIfUnavailable: true);
              }
            },
            decoration: InputDecoration(
              labelText: 'Địa chỉ cụ thể *',
              hintText: 'Chạm để lấy vị trí hiện tại hoặc nhập địa chỉ...',
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.place_outlined),
              suffixIcon: IconButton(
                key: const ValueKey('use-current-location-button'),
                tooltip: 'Lấy địa chỉ hiện tại',
                onPressed: _isLocating ? null : _fetchCurrentLocation,
                icon: _isLocating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: CitizenPalette.primaryEmerald,
                        ),
                      )
                    : const Icon(
                        Icons.my_location_rounded,
                        color: CitizenPalette.primaryEmerald,
                      ),
              ),
            ),
            validator: (value) {
              if ((value?.trim() ?? '').isEmpty) {
                return 'Vui lòng nhập địa chỉ cụ thể';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const ValueKey('report-description-field'),
            controller: _descriptionController,
            minLines: 3,
            maxLines: 5,
            maxLength: 1000,
            decoration: const InputDecoration(
              labelText: 'Mô tả chi tiết *',
              hintText: 'Mô tả tình trạng sự cố, mức độ nguy hiểm...',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
            validator: (value) {
              final trimmed = value?.trim() ?? '';
              if (trimmed.isEmpty) return 'Vui lòng nhập mô tả chi tiết';
              if (trimmed.length < 10) {
                return 'Mô tả cần ít nhất 10 ký tự';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          const Text(
            'Hình ảnh hiện trường (tối đa 5 ảnh)',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _isSubmitting
                    ? null
                    : () => _pickAndUploadImages(fromCamera: false),
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('Chọn ảnh'),
              ),
              OutlinedButton.icon(
                onPressed: _isSubmitting
                    ? null
                    : () => _pickAndUploadImages(fromCamera: true),
                icon: const Icon(Icons.camera_alt_outlined, size: 18),
                label: const Text('Chụp ảnh'),
              ),
            ],
          ),
          if (_photos.isNotEmpty || _uploadingCount > 0) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (var i = 0; i < _photos.length; i++)
                  _PhotoPreviewChip(
                    entry: _photos[i],
                    onRemove: _isSubmitting
                        ? null
                        : () => setState(() => _photos.removeAt(i)),
                  ),
                for (var i = 0; i < _uploadingCount; i++)
                  Container(
                    width: 82,
                    height: 82,
                    decoration: BoxDecoration(
                      color: CitizenPalette.canvas(context),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: CitizenPalette.border(context)),
                    ),
                    child: const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: CitizenPalette.primaryEmerald,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Material(
            color: CitizenPalette.canvas(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: CitizenPalette.border(context)),
            ),
            clipBehavior: Clip.antiAlias,
            child: SwitchListTile(
              key: const ValueKey('anonymous-switch'),
              value: _isAnonymous,
              activeThumbColor: CitizenPalette.primaryEmerald,
              onChanged: _isSubmitting
                  ? null
                  : (value) => setState(() => _isAnonymous = value),
              title: const Text(
                'Gửi ẩn danh',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                'Tên của bạn sẽ hiển thị là "Ẩn danh" với cộng đồng.',
                style: TextStyle(
                  fontSize: 12,
                  color: context.secondaryTextColor,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            key: const ValueKey('submit-report-button'),
            onPressed: _isSubmitting || _uploadingCount > 0 ? null : _submit,
            style: FilledButton.styleFrom(
              backgroundColor: CitizenPalette.primaryEmerald,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(_isEditMode ? Icons.save_outlined : Icons.send_rounded),
            label: Text(
              _isSubmitting
                  ? 'Đang gửi...'
                  : (_isEditMode ? 'Lưu thay đổi' : 'Gửi phản ánh'),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoPreviewChip extends StatelessWidget {
  const _PhotoPreviewChip({
    required this.entry,
    this.onRemove,
  });

  final _UploadedPhotoEntry entry;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 82,
            height: 82,
            child: entry.localBytes != null
                ? Image.memory(
                    entry.localBytes!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _fallback(),
                  )
                : Image.network(
                    entry.thumbnailUrl ?? entry.url,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _fallback(),
                  ),
          ),
        ),
        if (onRemove != null)
          Positioned(
            top: -6,
            right: -6,
            child: Material(
              color: Colors.black87,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onRemove,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close_rounded, size: 14, color: Colors.white),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _fallback() => Container(
        color: AppColors.mono20,
        alignment: Alignment.center,
        child: const Icon(Icons.image_outlined, color: AppColors.mono60),
      );
}
