import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../constants/app_strings.dart';
import '../../../../constants/domain_enums.dart';
import '../../../../theme/app_theme.dart';
import '../../model/dispatcher_models.dart';
import '../../repository/dispatcher_repository.dart';
import 'dispatcher_theme.dart';

Future<bool> showApproveReportSheet(
  BuildContext context, {
  required DispatcherReportItem report,
  required List<AgencyItem> agencies,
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
    builder: (_) => _ApproveReportSheet(report: report, agencies: agencies),
  );
  return result ?? false;
}

class _ApproveReportSheet extends ConsumerStatefulWidget {
  const _ApproveReportSheet({
    required this.report,
    required this.agencies,
  });

  final DispatcherReportItem report;
  final List<AgencyItem> agencies;

  @override
  ConsumerState<_ApproveReportSheet> createState() =>
      _ApproveReportSheetState();
}

class _ApproveReportSheetState extends ConsumerState<_ApproveReportSheet> {
  late int? _selectedAgencyId;
  late ReportPriority _selectedPriority;
  late DateTime _dueDate;
  final _noteController = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final activeAgencies = widget.agencies.where((a) => a.isActive).toList();
    final defaultId = widget.report.defaultAgencyId;
    if (defaultId != null && activeAgencies.any((a) => a.id == defaultId)) {
      _selectedAgencyId = defaultId;
    } else if (activeAgencies.isNotEmpty) {
      _selectedAgencyId = activeAgencies.first.id;
    } else {
      _selectedAgencyId = null;
    }
    _selectedPriority = widget.report.isUrgent
        ? ReportPriority.high
        : widget.report.priorityEnum;
    _dueDate =
        DateTime.now().add(Duration(days: widget.report.isUrgent ? 1 : 3));
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate.isBefore(now) ? now : _dueDate,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() {
        _dueDate = DateTime(picked.year, picked.month, picked.day, 17, 0);
      });
    }
  }

  Future<void> _submit() async {
    if (_selectedAgencyId == null) {
      setState(() => _error = AppStrings.validatorRequiredField);
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await ref.read(dispatcherRepositoryProvider).approveReport(
            reportId: widget.report.id,
            assignedAgencyId: _selectedAgencyId!,
            priority: _selectedPriority.apiValue,
            dueDate: _dueDate,
            note: _noteController.text,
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
    final activeAgencies = widget.agencies.where((a) => a.isActive).toList();
    final dateText =
        '${_dueDate.day.toString().padLeft(2, '0')}/${_dueDate.month.toString().padLeft(2, '0')}/${_dueDate.year}';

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
              title: AppStrings.approveReportTitle,
              subtitle: '#${widget.report.id} · ${widget.report.title}',
              icon: Icons.assignment_turned_in_outlined,
              iconColor: DispatcherPalette.primaryBlue,
            ),
            const SizedBox(height: 16),
            Divider(height: 1, color: DispatcherPalette.border(context)),
            const SizedBox(height: 16),
            Text(
              AppStrings.selectAgencyLabel,
              style: AppTheme.title14.copyWith(
                color: DispatcherPalette.textPrimary(context),
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              initialValue: _selectedAgencyId,
              isExpanded: true,
              items: activeAgencies
                  .map(
                    (a) => DropdownMenuItem<int>(
                      value: a.id,
                      child: Text('${a.name} (${a.code})'),
                    ),
                  )
                  .toList(),
              onChanged: (val) => setState(() => _selectedAgencyId = val),
            ),
            const SizedBox(height: 16),
            Text(
              AppStrings.selectPriorityLabel,
              style: AppTheme.title14.copyWith(
                color: DispatcherPalette.textPrimary(context),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: ReportPriority.values.map((p) {
                final selected = p == _selectedPriority;
                final color = p == ReportPriority.high
                    ? DispatcherPalette.danger
                    : p == ReportPriority.medium
                        ? DispatcherPalette.warning
                        : DispatcherPalette.success;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: p == ReportPriority.high ? 0 : 8,
                    ),
                    child: InkWell(
                      onTap: () => setState(() => _selectedPriority = p),
                      borderRadius: BorderRadius.circular(10),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected
                              ? DispatcherPalette.tint(context, color)
                              : DispatcherPalette.surfaceAlt(context),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected
                                ? color
                                : DispatcherPalette.border(context),
                            width: selected ? 1.5 : 1,
                          ),
                        ),
                        child: Text(
                          p.label,
                          style: AppTheme.title12.copyWith(
                            color: selected
                                ? color
                                : DispatcherPalette.textSecondary(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Text(
              AppStrings.selectDueDateLabel,
              style: AppTheme.title14.copyWith(
                color: DispatcherPalette.textPrimary(context),
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickDueDate,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                decoration: BoxDecoration(
                  color: DispatcherPalette.surfaceAlt(context),
                  border: Border.all(color: DispatcherPalette.border(context)),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      size: 18,
                      color: DispatcherPalette.primaryBlue,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '$dateText (17:00)',
                      style: AppTheme.subtitle14.copyWith(
                        color: DispatcherPalette.textPrimary(context),
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.edit_calendar_rounded,
                      size: 18,
                      color: DispatcherPalette.textSecondary(context),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _noteController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: AppStrings.noteOptionalLabel,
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
                        : const Text(AppStrings.confirm),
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
