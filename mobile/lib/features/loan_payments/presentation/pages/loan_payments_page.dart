import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/loan_payments_bloc.dart';

class LoanPaymentsPage extends StatefulWidget {
  const LoanPaymentsPage({super.key});

  @override
  State<LoanPaymentsPage> createState() => _LoanPaymentsPageState();
}

class _LoanPaymentsPageState extends State<LoanPaymentsPage> {
  @override
  void initState() {
    super.initState();
    context.read<LoanPaymentsBloc>().add(LoadActiveLoans());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('أقساط السلف'),
        centerTitle: true,
      ),
      body: BlocBuilder<LoanPaymentsBloc, LoanPaymentsState>(
        builder: (context, state) {
          if (state is LoanPaymentsLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is LoanPaymentsError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 48, color: Colors.red.shade300),
                  const SizedBox(height: 16),
                  Text(state.message, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.read<LoanPaymentsBloc>().add(LoadActiveLoans()),
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            );
          }
          if (state is ActiveLoansLoaded) {
            if (state.loans.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.money_off, size: 64, color: Colors.grey.shade400),
                    const SizedBox(height: 16),
                    Text('لا توجد سلف نشطة', style: TextStyle(fontSize: 18, color: Colors.grey.shade600)),
                  ],
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: () async => context.read<LoanPaymentsBloc>().add(LoadActiveLoans()),
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: state.loans.length,
                itemBuilder: (context, index) => _LoanCard(loan: state.loans[index]),
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

class _LoanCard extends StatelessWidget {
  final dynamic loan;
  const _LoanCard({required this.loan});

  @override
  Widget build(BuildContext context) {
    final amount = (loan['amount'] ?? 0).toDouble();
    final totalPaid = (loan['totalPaid'] ?? 0).toDouble();
    final remaining = (loan['remaining'] ?? 0).toDouble();
    final status = loan['status'] ?? '';
    final user = loan['user'];
    final name = user != null ? '${user['firstName'] ?? ''} ${user['lastName'] ?? ''}' : '';
    final progress = amount > 0 ? totalPaid / amount : 0.0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('سلفة بقيمة ${amount.toStringAsFixed(0)} ر.س', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: status == 'ACTIVE' ? Colors.green.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(status == 'ACTIVE' ? 'نشطة' : status, style: TextStyle(fontSize: 12, color: status == 'ACTIVE' ? Colors.green : Colors.grey)),
                ),
              ],
            ),
            if (name.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(name, style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
            ],
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation(AppTheme.primaryColor),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('مدفوع: ${totalPaid.toStringAsFixed(0)} ر.س', style: TextStyle(fontSize: 13, color: Colors.green.shade700)),
                Text('متبقي: ${remaining.toStringAsFixed(0)} ر.س', style: TextStyle(fontSize: 13, color: Colors.red.shade700)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
