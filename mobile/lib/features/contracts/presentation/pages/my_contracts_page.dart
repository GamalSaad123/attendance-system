import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/widgets/premium_widgets.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/contracts_bloc.dart';
import '../../domain/entities/contract_entity.dart';

class MyContractsPage extends StatelessWidget {
  const MyContractsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ContractsBloc>()..add(const LoadContracts()),
      child: const _MyContractsView(),
    );
  }
}

class _MyContractsView extends StatelessWidget {
  const _MyContractsView();

  Color _getStatusColor(String status) {
    switch (status) {
      case 'DRAFT': return Colors.grey;
      case 'PENDING_EMPLOYEE': return Colors.orange;
      case 'PENDING_EMPLOYER': return Colors.blue;
      case 'ACTIVE': return Colors.green;
      case 'EXPIRED': return Colors.red;
      case 'TERMINATED': return Colors.red;
      case 'REJECTED': return Colors.red;
      case 'SIGNED': return Colors.green;
      default: return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryColor,
      appBar: AppBar(
        title: const Text('عقودي'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<ContractsBloc>().add(const RefreshContracts());
            },
          ),
        ],
      ),
      body: PremiumFadeView(
        child: BlocConsumer<ContractsBloc, ContractsState>(
        listener: (context, state) {
          if (state is ContractActionSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.green,
              ),
            );
          } else if (state is ContractsError && state.message.contains('فشل في')) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is ContractsLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is ContractsError && state.message.contains('تحميل')) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                  const SizedBox(height: 16),
                  Text(state.message, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      context.read<ContractsBloc>().add(const LoadContracts());
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            );
          }

          List<ContractEntity> contracts = [];
          bool isActionInProgress = false;
          
          if (state is ContractsLoaded) {
            contracts = state.contracts;
          } else if (state is ContractActionInProgress) {
            contracts = state.contracts;
            isActionInProgress = true;
          } else if (state is ContractActionSuccess) {
            contracts = state.contracts;
          }

          if (contracts.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.description_outlined, size: 80, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'لا توجد عقود مسجلة',
                    style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                  ),
                ],
              ),
            );
          }

          return Stack(
            children: [
              RefreshIndicator(
                onRefresh: () async {
                  context.read<ContractsBloc>().add(const RefreshContracts());
                },
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: contracts.length,
                  itemBuilder: (context, index) {
                    return _buildContractCard(context, contracts[index]);
                  },
                ),
              ),
              if (isActionInProgress)
                Container(
                  color: Colors.black26,
                  child: const Center(child: CircularProgressIndicator()),
                ),
            ],
          );
        },
      ),
    ),
  );
}

  Widget _buildContractCard(BuildContext context, ContractEntity contract) {
    final statusColor = _getStatusColor(contract.status);

    return OfficialCard(
      showChampagneAccent: contract.isPendingEmployeeSignature,
      padding: EdgeInsets.zero,
      backgroundColor: Colors.white,
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: const BorderRadiusDirectional.only(
                topStart: Radius.circular(16),
                topEnd: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.description, color: statusColor, size: 28),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'عقد ${contract.contractTypeLabel}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        contract.contractNumber ?? 'بدون رقم',
                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    contract.statusLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Details
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Dates
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoItem(
                        'تاريخ البدء',
                        DateFormat('d/M/yyyy').format(contract.startDate),
                        Icons.play_arrow,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 40,
                      color: Colors.grey[300],
                    ),
                    Expanded(
                      child: _buildInfoItem(
                        'تاريخ الانتهاء',
                        contract.endDate != null
                            ? DateFormat('d/M/yyyy').format(contract.endDate!)
                            : 'غير محدد',
                        Icons.stop,
                      ),
                    ),
                  ],
                ),
                
                if (contract.salary != null) ...[
                  const Divider(height: 24),
                  Row(
                    children: [
                      const Icon(Icons.payments, color: Colors.green, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'الراتب الأساسي',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      const Spacer(),
                      Text(
                        '${NumberFormat('#,##0').format(contract.salary)} ريال',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ],
                
                // Qiwa Status (only show if submitted)
                if (contract.qiwaStatus != 'NOT_SUBMITTED') ...[
                  const Divider(height: 24),
                  Row(
                    children: [
                      const Icon(Icons.verified_user, color: Colors.blue, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'حالة قوى',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          contract.qiwaStatusLabel,
                          style: TextStyle(
                            color: Colors.blue.shade700,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                
                // Action button for pending contracts
                if (contract.isPendingEmployeeSignature) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _showSignDialog(context, contract),
                      icon: const Icon(Icons.edit),
                      label: const Text('مراجعة وتوقيع'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          Icon(icon, size: 18, color: Colors.grey[600]),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(color: Colors.grey[600], fontSize: 11),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
          ),
        ],
      ),
    );
  }

  void _showSignDialog(BuildContext context, ContractEntity contract) {
    bool hasAgreed = false;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          return AlertDialog(
            title: Row(
              children: [
                Icon(Icons.description, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                const Text('مراجعة العقد'),
              ],
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Contract summary
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildContractTerm('نوع العقد', contract.contractTypeLabel),
                          const Divider(height: 12),
                          _buildContractTerm('رقم العقد', contract.contractNumber ?? 'غير محدد'),
                          const Divider(height: 12),
                          _buildContractTerm('تاريخ البدء', DateFormat('d/M/yyyy').format(contract.startDate)),
                          const Divider(height: 12),
                          _buildContractTerm('تاريخ الانتهاء', contract.endDate != null 
                              ? DateFormat('d/M/yyyy').format(contract.endDate!) 
                              : 'غير محدد المدة'),
                          if (contract.salary != null) ...[
                            const Divider(height: 12),
                            _buildContractTerm('الراتب الأساسي', '${NumberFormat('#,##0').format(contract.salary)} ريال'),
                          ],
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Terms and conditions
                    const Text(
                      'الشروط والأحكام:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 150,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: SingleChildScrollView(
                        child: Text(
                          contract.terms ?? 
                          'يتعهد الطرفان بالالتزام بجميع البنود المذكورة في هذا العقد.\n\n'
                          '• يلتزم الموظف بأداء مهامه الوظيفية بإتقان وأمانة.\n'
                          '• يلتزم صاحب العمل بدفع الراتب المتفق عليه في موعده.\n'
                          '• يخضع هذا العقد لأنظمة وقوانين العمل السعودية.\n'
                          '• أي خلاف ينشأ يتم حله وفقاً للأنظمة المعمول بها.\n\n'
                          'للاطلاع على النسخة الكاملة من العقد، يرجى التواصل مع قسم الموارد البشرية.',
                          style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Agreement checkbox
                    CheckboxListTile(
                      value: hasAgreed,
                      onChanged: (value) {
                        setDialogState(() {
                          hasAgreed = value ?? false;
                        });
                      },
                      title: const Text(
                        'قرأت جميع البنود والشروط وأوافق عليها',
                        style: TextStyle(fontSize: 13),
                      ),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      activeColor: AppTheme.primaryColor,
                    ),
                    
                    const SizedBox(height: 8),
                    
                    // Warning
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.amber.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.warning_amber, color: Colors.amber.shade700, size: 20),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'التوقيع الإلكتروني ملزم قانونياً',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إلغاء'),
              ),
              TextButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  _showRejectDialog(context, contract.id);
                },
                child: const Text('رفض', style: TextStyle(color: Colors.red)),
              ),
              ElevatedButton(
                onPressed: hasAgreed ? () {
                  Navigator.pop(ctx);
                  _signContract(context, contract.id);
                } : null,
                child: const Text('توقيع'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildContractTerm(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
      ],
    );
  }

  void _signContract(BuildContext context, String contractId) {
    final timestamp = DateTime.now().toIso8601String();
    final signatureData = {
      'signedAt': timestamp,
      'signatureMethod': 'ELECTRONIC_MOBILE_APP',
      'devicePlatform': Theme.of(context).platform.toString(),
      'appVersion': '1.0.0',
      'agreementConfirmed': true,
      'signatureId': 'SIG-${DateTime.now().millisecondsSinceEpoch}-${contractId.substring(0, 8)}',
    };
    
    context.read<ContractsBloc>().add(SignContract(
      contractId: contractId,
      signatureData: signatureData,
    ));
  }

  void _showRejectDialog(BuildContext context, String contractId) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('سبب الرفض'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'أدخل سبب رفض العقد (10 أحرف على الأقل)',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              final reason = controller.text.trim();
              if (reason.length >= 10) {
                Navigator.pop(ctx);
                context.read<ContractsBloc>().add(RejectContract(
                  contractId: contractId,
                  reason: reason,
                ));
              } else {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    content: Text('السبب يجب أن يكون 10 أحرف على الأقل'),
                    backgroundColor: Colors.orange,
                  ),
                );
              }
            },
            child: const Text('تأكيد الرفض'),
          ),
        ],
      ),
    );
  }
}
