import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/injection.dart';
import '../bloc/eos_bloc.dart';
import '../../domain/entities/termination_entity.dart';
import '../../domain/entities/eos_enums.dart';

/// EOS Terminations List Page (HR/Admin)
class EosTerminationsPage extends StatelessWidget {
  const EosTerminationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<EosBloc>()..add(const LoadTerminations()),
      child: const _EosTerminationsView(),
    );
  }
}

class _EosTerminationsView extends StatefulWidget {
  const _EosTerminationsView();

  @override
  State<_EosTerminationsView> createState() => _EosTerminationsViewState();
}

class _EosTerminationsViewState extends State<_EosTerminationsView> {
  String? _selectedStatus;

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('طلبات إنهاء الخدمات'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'طلب إنهاء جديد',
            onPressed: () => context.push('/eos/calculate'),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<EosBloc>().add(RefreshTerminations(status: _selectedStatus));
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Status Filter
          Padding(
            padding: const EdgeInsets.all(16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('الكل', null),
                  const SizedBox(width: 8),
                  _buildFilterChip('قيد الانتظار', 'PENDING'),
                  const SizedBox(width: 8),
                  _buildFilterChip('معتمد HR', 'HR_APPROVED'),
                  const SizedBox(width: 8),
                  _buildFilterChip('معتمد', 'APPROVED'),
                  const SizedBox(width: 8),
                  _buildFilterChip('مدفوع', 'PAID'),
                  const SizedBox(width: 8),
                  _buildFilterChip('ملغي', 'CANCELLED'),
                ],
              ),
            ),
          ),
          
          // List
          Expanded(
            child: BlocBuilder<EosBloc, EosState>(
              builder: (context, state) {
                if (state is EosLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state is EosError) {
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
                            context.read<EosBloc>().add(const LoadTerminations());
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('إعادة المحاولة'),
                        ),
                      ],
                    ),
                  );
                }

                if (state is TerminationsLoaded) {
                  if (state.terminations.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.logout, size: 64, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          const Text('لا توجد طلبات إنهاء خدمات'),
                        ],
                      ),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () async {
                      context.read<EosBloc>().add(RefreshTerminations(status: _selectedStatus));
                    },
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: state.terminations.length,
                      itemBuilder: (context, index) {
                        final termination = state.terminations[index];
                        return _buildTerminationCard(termination);
                      },
                    ),
                  );
                }

                return const SizedBox();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String? status) {
    final isSelected = _selectedStatus == status;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedStatus = selected ? status : null;
        });
        context.read<EosBloc>().add(LoadTerminations(status: _selectedStatus));
      },
    );
  }

  Widget _buildTerminationCard(TerminationEntity termination) {
    final dateFormat = DateFormat('yyyy/MM/dd', 'ar');
    final currencyFormat = NumberFormat.currency(locale: 'ar_SA', symbol: 'ر.س ');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => context.push('/eos/details/${termination.id}'),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: _getStatusColor(termination.status).withOpacity(0.2),
                    child: Icon(Icons.person, color: _getStatusColor(termination.status)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          termination.employee?.fullName ?? 'موظف',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        if (termination.employee?.employeeCode != null)
                          Text(
                            'كود: ${termination.employee!.employeeCode}',
                            style: TextStyle(color: Colors.grey[600], fontSize: 12),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _getStatusColor(termination.status).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      termination.status.arabicName,
                      style: TextStyle(
                        color: _getStatusColor(termination.status),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              
              // Details
              Row(
                children: [
                  Expanded(
                    child: _buildInfoItem(
                      Icons.logout,
                      'السبب',
                      termination.reason.arabicName,
                    ),
                  ),
                  Expanded(
                    child: _buildInfoItem(
                      Icons.calendar_today,
                      'آخر يوم',
                      dateFormat.format(termination.lastWorkingDay),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildInfoItem(
                Icons.attach_money,
                'صافي التسوية',
                currencyFormat.format(termination.netSettlement),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(width: 6),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }
}
