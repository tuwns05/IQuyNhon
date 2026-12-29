import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../constants/app_strings.dart';
import '../../../../theme/app_theme.dart';
import '../../model/dispatcher_models.dart';
import '../../repository/dispatcher_repository.dart';
import 'dispatcher_theme.dart';
import 'report_photo_viewer.dart';

Future<bool?> showVerifyReportSheet(
  BuildContext context, {
  required DispatcherReportItem report,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: DispatcherPalette.surface(context),
    constraints: const BoxConstraints(maxWidth: 600),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _VerifyReportSheet(report: report),
  );
}

class _VerifyReportSheet extends ConsumerStatefulWidget {
  const _VerifyReportSheet({required this.report});

  final DispatcherReportItem report;

  @override
  ConsumerState<_VerifyReportSheet> createState() => _VerifyReportSheetState();
}

class _VerifyReportSheetState extends ConsumerState<_VerifyReportSheet> {
  final _noteController = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit(bool approved) async {
    if (!approved && _noteController.text.trim().isEmpty) {
      setState(() => _error = AppStrings.reworkNoteRequired);
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await ref.read(dispatcherRepositoryProvider).verifyReport(
            reportId: widget.report.id,
            approved: approved,
            note: _noteController.text,
          );
      if (mounted) {
        Navigator.of(context).pop(approved);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DispatcherModalHeader(
              title: AppStrings.verifySheetTitle,
              subtitle: '#${report.id} · ${report.title}',
              icon: Icons.verified_outlined,
              iconColor: DispatcherPalette.success,
            ),
            if (report.assignedAgencyName != null) ...[
              const SizedBox(height: 10),
              DispatcherStatusBadge(
                label: report.assignedAgencyName!,
                color: DispatcherPalette.indigo,
                icon: Icons.apartment_rounded,
              ),
            ],
            const SizedBox(height: 16),
            Divider(height: 1, color: DispatcherPalette.border(context)),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: DispatcherPalette.surfaceAlt(context),
                      borderRadius: BorderRadius.circular(12),
                      border:
                          Border.all(color: DispatcherPalette.border(context)),
                    ),
                    child: ReportPhotoStrip(
                      label: AppStrings.beforePhotosLabel,
                      images: report.beforeImages,
                      height: 108,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: DispatcherPalette.tint(
                        context,
                        DispatcherPalette.success,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color:
                            DispatcherPalette.success.withValues(alpha: 0.35),
                      ),
                    ),
                    child: ReportPhotoStrip(
                      label: AppStrings.afterPhotosLabel,
                      images: report.afterImages,
                      height: 108,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _noteController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: AppStrings.reworkNoteLabel,
                hintText: AppStrings.reworkNoteHint,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: AppTheme.body12.copyWith(color: DispatcherPalette.danger),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: DispatcherPalette.danger,
                      side: BorderSide(
                        color: DispatcherPalette.danger.withValues(alpha: 0.45),
                      ),
                    ),
                    onPressed: _submitting ? null : () => _submit(false),
                    icon: const Icon(Icons.replay_rounded, size: 18),
                    label: const Text(AppStrings.verifyRework),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: DispatcherPalette.success,
                    ),
                    onPressed: _submitting ? null : () => _submit(true),
                    icon: const Icon(Icons.verified_rounded, size: 18),
                    label: const Text(AppStrings.verifyPass),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
