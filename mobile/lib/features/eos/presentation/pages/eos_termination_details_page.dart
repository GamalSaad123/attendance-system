import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/injection.dart';
import '../bloc/eos_bloc.dart';
import '../../domain/entities/termination_entity.dart';
import '../../domain/entities/eos_enums.dart';

/// EOS Termination Details Page
class EosTerminationDetailsPage extends StatelessWidget {
  final String terminationId;

  const EosTerminationDetailsPage({
    super.key,
    required this.terminationId,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<EosBloc>()..add(LoadTerminationDetails(terminationId)),
      child: _DetailsView(terminationId: terminationId),
    );
  }
}

class _DetailsView extends StatelessWidget {
  final String terminationId;

  const _DetailsView({required this.terminationId});

  Color _getStatusColor(TerminationStatus status) {
    switch (status) {
      case TerminationStatus.pending:
        return Colors.orange;
      case TerminationStatus.hrApproved:
        return Colors.blue;
      case TerminationStatus.approved:
        return Colors.green;
      case TerminationStatus.paid:
        return Colors.teal;
      case TerminationStatus.cancelled:
        return Colors.red;
    }
  }

  IconData _getStatusIcon(TerminationStatus status) {
    switch (status) {
      case TerminationStatus.pending:
        return Icons.hourglass_empty;
      case TerminationStatus.hrApproved:
        return Icons.check_circle_outline;
      case TerminationStatus.approved:
        return Icons.verified;
      case TerminationStatus.paid:
        return Icons.paid;
      case TerminationStatus.cancelled:
        return Icons.cancel;
    }
  }

  // Helper methods to extract deduction details from calculationJson or entity
  bool _hasAnyDeductions(TerminationEntity termination) {
    return _getTotalDeductions(termination) > 0;
  }

  double _getOutstandingLoans(TerminationEntity termination) {
    if (termination.calculationJson != null) {
      return termination.calculationJson!.outstandingLoans;
    }
    return termination.outstandingLoans;
  }

  double _getUnreturnedCustody(TerminationEntity termination) {
    return termination.calculationJson?.unreturnedCustodyValue ?? 0;
  }

  double _getOutstandingDebts(TerminationEntity termination) {
    return termination.calculationJson?.outstandingDebts ?? 0;
  }

  double _getUnpaidPenalties(TerminationEntity termination) {
    return termination.calculationJson?.unpaidPenalties ?? 0;
  }

  double _getTotalDeductions(TerminationEntity termination) {
    if (termination.calculationJson != null) {
      return termination.calculationJson!.totalDeductions;
    }
    // Fallback: use only outstandingLoans from entity
    return termination.outstandingLoans;
  }

  int _getDeductionTypesCount(TerminationEntity termination) {
    int count = 0;
    if (_getOutstandingLoans(termination) > 0) count++;
    if (_getUnreturnedCustody(termination) > 0) count++;
    if (_getOutstandingDebts(termination) > 0) count++;
    if (_getUnpaidPenalties(termination) > 0) count++;
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('تفاصيل إنهاء الخدمات'),
      ),
      body: BlocConsumer<EosBloc, EosState>(
        listener: (context, state) {
          if (state is TerminationActionCompleted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.green,
              ),
            );
            // Reload details
            context.read<EosBloc>().add(LoadTerminationDetails(terminationId));
          } else if (state is EosError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
              ),
            );
            // Note: Not auto-reloading on error to avoid potential infinite loop
            // if the error persists. User can manually retry.
          }
        },
        builder: (context, state) {
          if (state is EosLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is EosError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: theme.colorScheme.error),
                  const SizedBox(height: 16),
                  Text('خطأ في تحميل البيانات', style: TextStyle(color: theme.colorScheme.error)),
                  const SizedBox(height: 8),
                  Text(state.message, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => context.read<EosBloc>().add(LoadTerminationDetails(terminationId)),
                    icon: const Icon(Icons.refresh),
                    label: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            );
          }

          if (state is TerminationDetailsLoaded) {
            return _buildContent(context, state.termination);
          }

          return const SizedBox();
        },
      ),
    );
  }

  Widget _buildContent(BuildContext context, TerminationEntity termination) {
    final theme = Theme.of(context);
    final currencyFormat = NumberFormat.currency(locale: 'ar_SA', symbol: 'ر.س ');
    final dateFormat = DateFormat('yyyy/MM/dd HH:mm', 'ar');
    final statusColor = _getStatusColor(termination.status);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Status Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: statusColor.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Icon(_getStatusIcon(termination.status), size: 48, color: statusColor),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        termination.status.arabicName,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                      Text(
                        _getStatusDescription(termination.status),
                        style: TextStyle(color: statusColor.withOpacity(0.8)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Employee Info Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Icon(Icons.person, size: 32, color: theme.colorScheme.primary),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              termination.employee?.fullName ?? 'موظف',
                              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            if (termination.employee?.employeeCode != null)
                              Text(
                                'كود: ${termination.employee!.employeeCode}',
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                            if (termination.employee?.email != null)
                              Text(
                                termination.employee!.email!,
                                style: TextStyle(color: Colors.grey[600], fontSize: 12),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Termination Details Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'تفاصيل الإنهاء',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const Divider(),
                  _DetailRow(icon: Icons.logout, label: 'السبب', value: termination.reason.arabicName),
                  _DetailRow(icon: Icons.calendar_today, label: 'آخر يوم عمل', value: DateFormat('yyyy/MM/dd').format(termination.lastWorkingDay)),
                  _DetailRow(icon: Icons.timer, label: 'سنوات الخدمة', value: '${termination.yearsOfService.toStringAsFixed(2)} سنة'),
                  _DetailRow(icon: Icons.attach_money, label: 'الراتب الأساسي', value: currencyFormat.format(termination.baseSalary)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Financial Summary Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'الملخص المالي',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const Divider(),
                  _FinancialRow(
                    label: 'مكافأة نهاية الخدمة',
                    value: currencyFormat.format(termination.totalEos),
                    isPositive: true,
                  ),
                  _FinancialRow(
                    label: 'المكافأة بعد التعديل',
                    value: currencyFormat.format(termination.adjustedEos),
                    isPositive: true,
                    isBold: true,
                  ),
                  _FinancialRow(
                    label: 'تعويض الإجازات (${termination.remainingLeave} يوم)',
                    value: currencyFormat.format(termination.leavePayout),
                    isPositive: true,
                  ),
                  
                  // Deductions section - use calculationJson for detailed breakdown
                  if (_hasAnyDeductions(termination)) ...[
                    const SizedBox(height: 8),
                    Text(
                      'الخصومات',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.red[700],
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  
                  // Outstanding Loans (from entity or calculationJson)
                  if (_getOutstandingLoans(termination) > 0)
                    _FinancialRow(
                      label: 'السلف المستحقة',
                      value: currencyFormat.format(_getOutstandingLoans(termination)),
                      isPositive: false,
                    ),
                  
                  // Unreturned Custody (from calculationJson)
                  if (_getUnreturnedCustody(termination) > 0)
                    _FinancialRow(
                      label: 'العهد غير المرجعة',
                      value: currencyFormat.format(_getUnreturnedCustody(termination)),
                      isPositive: false,
                    ),
                  
                  // Outstanding Debts (from calculationJson)
                  if (_getOutstandingDebts(termination) > 0)
                    _FinancialRow(
                      label: 'ديون مستحقة',
                      value: currencyFormat.format(_getOutstandingDebts(termination)),
                      isPositive: false,
                    ),
                  
                  // Unpaid Penalties (from calculationJson)
                  if (_getUnpaidPenalties(termination) > 0)
                    _FinancialRow(
                      label: 'جزاءات غير مسددة',
                      value: currencyFormat.format(_getUnpaidPenalties(termination)),
                      isPositive: false,
                    ),
                  
                  // Total Deductions (if multiple types)
                  if (_getDeductionTypesCount(termination) > 1)
                    _FinancialRow(
                      label: 'إجمالي الخصومات',
                      value: currencyFormat.format(_getTotalDeductions(termination)),
                      isPositive: false,
                      isBold: true,
                    ),
                  
                  const Divider(),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: termination.netSettlement >= 0 
                          ? Colors.green.withOpacity(0.1)
                          : Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'صافي التسوية',
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          currencyFormat.format(termination.netSettlement),
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: termination.netSettlement >= 0 ? Colors.green[700] : Colors.red[700],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Approval Timeline
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'سجل الموافقات',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const Divider(),
                  _TimelineItem(
                    icon: Icons.add_circle,
                    title: 'إنشاء الطلب',
                    subtitle: termination.createdBy?.fullName ?? '',
                    date: dateFormat.format(termination.createdAt),
                    isCompleted: true,
                  ),
                  _TimelineItem(
                    icon: Icons.people,
                    title: 'موافقة HR',
                    subtitle: termination.hrApprovedBy?.fullName ?? 'في الانتظار',
                    date: termination.hrApprovedAt != null ? dateFormat.format(termination.hrApprovedAt!) : null,
                    isCompleted: termination.hrApprovedAt != null,
                  ),
                  _TimelineItem(
                    icon: Icons.admin_panel_settings,
                    title: 'موافقة المدير العام',
                    subtitle: termination.gmApprovedBy?.fullName ?? 'في الانتظار',
                    date: termination.gmApprovedAt != null ? dateFormat.format(termination.gmApprovedAt!) : null,
                    isCompleted: termination.gmApprovedAt != null,
                    isLast: termination.paidAt == null,
                  ),
                  if (termination.paidAt != null)
                    _TimelineItem(
                      icon: Icons.paid,
                      title: 'تم الصرف',
                      subtitle: '',
                      date: dateFormat.format(termination.paidAt!),
                      isCompleted: true,
                      isLast: true,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Notes
          if (termination.notes != null && termination.notes!.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ملاحظات',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(termination.notes!),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 24),

          // Action Buttons
          if (termination.status.canApprove)
            _ActionButtons(
              termination: termination,
              onApprove: () => _handleApprove(context, termination),
              onCancel: termination.status.canCancel 
                  ? () => _handleCancel(context, termination)
                  : null,
            ),
        ],
      ),
    );
  }

  String _getStatusDescription(TerminationStatus status) {
    switch (status) {
      case TerminationStatus.pending:
        return 'في انتظار موافقة HR';
      case TerminationStatus.hrApproved:
        return 'في انتظار موافقة المدير العام';
      case TerminationStatus.approved:
        return 'تمت الموافقة - في انتظار الصرف';
      case TerminationStatus.paid:
        return 'تم صرف التسوية';
      case TerminationStatus.cancelled:
        return 'تم إلغاء الطلب';
    }
  }

  Future<void> _handleApprove(BuildContext context, TerminationEntity termination) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الموافقة'),
        content: Text(
          termination.status == TerminationStatus.pending
              ? 'هل تريد الموافقة على هذا الطلب كـ HR؟'
              : 'هل تريد الموافقة النهائية كمدير عام؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('موافقة'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      context.read<EosBloc>().add(ApproveTermination(termination.id));
    }
  }

  Future<void> _handleCancel(BuildContext context, TerminationEntity termination) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الإلغاء'),
        content: const Text('هل أنت متأكد من إلغاء هذا الطلب؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('رجوع'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('إلغاء الطلب'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      context.read<EosBloc>().add(CancelTermination(termination.id));
    }
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey[600]),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(color: Colors.grey[600])),
          const Spacer(),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _FinancialRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isPositive;
  final bool isBold;

  const _FinancialRow({
    required this.label,
    required this.value,
    required this.isPositive,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: isBold ? const TextStyle(fontWeight: FontWeight.w600) : null),
          Text(
            value, // Don't add +/- since currencyFormat already includes the symbol
            style: TextStyle(
              color: isPositive ? Colors.green[700] : Colors.red[700],
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? date;
  final bool isCompleted;
  final bool isLast;

  const _TimelineItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.date,
    required this.isCompleted,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isCompleted ? Colors.green : Colors.grey;

    return IntrinsicHeight(
      child: Row(
        children: [
          Column(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: color.withOpacity(0.3),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isCompleted ? Colors.black : Colors.grey,
                    ),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(subtitle, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                  if (date != null)
                    Text(date!, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButtons extends StatelessWidget {
  final TerminationEntity termination;
  final VoidCallback onApprove;
  final VoidCallback? onCancel;

  const _ActionButtons({
    required this.termination,
    required this.onApprove,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (onCancel != null)
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onCancel,
              icon: const Icon(Icons.cancel, color: Colors.red),
              label: const Text('إلغاء الطلب', style: TextStyle(color: Colors.red)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.red),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        if (onCancel != null) const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: onApprove,
            icon: const Icon(Icons.check),
            label: Text(
              termination.status == TerminationStatus.pending 
                  ? 'موافقة HR' 
                  : 'موافقة المدير العام',
            ),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      ],
    );
  }
}
