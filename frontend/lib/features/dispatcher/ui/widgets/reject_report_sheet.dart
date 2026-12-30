import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../constants/app_strings.dart';
import '../../../../theme/app_theme.dart';
import '../../model/dispatcher_models.dart';
import '../../repository/dispatcher_repository.dart';
import 'dispatcher_theme.dart';

Future<bool> showRejectReportSheet(
  BuildContext context, {
  required DispatcherReportItem report,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: DispatcherPalette.surface(context),
    constraints: const BoxConstraints(maxWidth: 540),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _RejectReportSheet(report: report),
  );
  return result ?? false;
}

class _RejectReportSheet extends ConsumerStatefulWidget {
  const _RejectReportSheet({required this.report});

  final DispatcherReportItem report;

  @override
  ConsumerState<_RejectReportSheet> createState() => _RejectReportSheetState();
}

class _RejectReportSheetState extends ConsumerState<_RejectReportSheet> {
  late RejectCode _selectedCode;
  final _reasonController = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedCode =
        widget.report.hasDuplicates ? RejectCode.duplicate : RejectCode.spam;
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(dispatcherRepositoryProvider).rejectReport(
            reportId: widget.report.id,
            rejectCode: _selectedCode,
            rejectReason: _reasonController.text,
          );
      if (mounted) {
        Navigator.of(context).pop(true);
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
              title: AppStrings.rejectReportTitle,
              subtitle: '#${widget.report.id} · ${widget.report.title}',
              icon: Icons.block_rounded,
              iconColor: DispatcherPalette.danger,
            ),
            const SizedBox(height: 16),
            Divider(height: 1, color: DispatcherPalette.border(context)),
            const SizedBox(height: 16),
            Text(
              AppStrings.rejectReasonLabel,
              style: AppTheme.title14.copyWith(
                color: DispatcherPalette.textPrimary(context),
              ),
            ),
            const SizedBox(height: 10),
            ...RejectCode.values.map((code) {
              final selected = code == _selectedCode;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: selected
                        ? DispatcherPalette.danger
                        : DispatcherPalette.border(context),
                    width: selected ? 1.5 : 1,
                  ),
                  color: selected
                      ? DispatcherPalette.tint(
                          context, DispatcherPalette.danger)
                      : DispatcherPalette.surfaceAlt(context),
                ),
                child: ListTile(
                  dense: true,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  leading: Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: selected
                        ? DispatcherPalette.danger
                        : DispatcherPalette.textSecondary(context),
                    size: 20,
                  ),
                  title: Text(
                    code.label,
                    style: AppTheme.subtitle14.copyWith(
                      color: DispatcherPalette.textPrimary(context),
                    ),
                  ),
                  onTap: () => setState(() => _selectedCode = code),
                ),
              );
            }),
            const SizedBox(height: 8),
            TextField(
              controller: _reasonController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: AppStrings.noteOptionalLabel,
                hintText: AppStrings.rejectDetailHint,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: AppTheme.body12.copyWith(color: DispatcherPalette.danger),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _submitting
                        ? null
                        : () => Navigator.of(context).pop(false),
                    child: const Text(AppStrings.cancel),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: DispatcherPalette.danger,
                    ),
                    onPressed: _submitting ? null : _submit,
                    child: _submitting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(AppStrings.rejectReport),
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
