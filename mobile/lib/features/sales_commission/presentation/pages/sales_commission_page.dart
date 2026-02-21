import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/sales_commission_bloc.dart';

class SalesCommissionPage extends StatefulWidget {
  const SalesCommissionPage({super.key});
  @override
  State<SalesCommissionPage> createState() => _SalesCommissionPageState();
}

class _SalesCommissionPageState extends State<SalesCommissionPage> {
  @override
  void initState() { super.initState(); context.read<SalesCommissionBloc>().add(LoadMyCommissions()); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('عمولات المبيعات'), centerTitle: true),
      body: BlocBuilder<SalesCommissionBloc, SalesCommissionState>(
        builder: (context, state) {
          if (state is SalesCommissionLoading) return const Center(child: CircularProgressIndicator());
          if (state is SalesCommissionError) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red.shade300), const SizedBox(height: 16),
            Text(state.message, textAlign: TextAlign.center), const SizedBox(height: 16),
            ElevatedButton(onPressed: () => context.read<SalesCommissionBloc>().add(LoadMyCommissions()), child: const Text('إعادة المحاولة')),
          ]));
          if (state is CommissionsLoaded) {
            if (state.commissions.isEmpty) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.trending_up, size: 64, color: Colors.grey.shade400), const SizedBox(height: 16),
              Text('لا توجد عمولات', style: TextStyle(fontSize: 18, color: Colors.grey.shade600)),
            ]));
            return RefreshIndicator(
              onRefresh: () async => context.read<SalesCommissionBloc>().add(LoadMyCommissions()),
              child: ListView.builder(padding: const EdgeInsets.all(16), itemCount: state.commissions.length, itemBuilder: (context, i) {
                final c = state.commissions[i];
                final salesAmount = (c['salesAmount'] ?? c['transactionAmount'] ?? 0).toDouble();
                final commissionAmount = (c['commissionAmount'] ?? 0).toDouble();
                final status = c['status'] ?? 'PENDING';
                final period = c['period'] ?? '';
                final createdAt = c['createdAt'] ?? '';
                return Card(margin: const EdgeInsets.only(bottom: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('مبيعات: ${salesAmount.toStringAsFixed(0)} ر.س', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        Text('عمولة: ${commissionAmount.toStringAsFixed(2)} ر.س', style: TextStyle(fontSize: 14, color: Colors.green.shade700, fontWeight: FontWeight.w600)),
                      ]),
                      Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: _statusColor(status).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                        child: Text(_statusLabel(status), style: TextStyle(color: _statusColor(status), fontSize: 12))),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      if (period.isNotEmpty) Text('الفترة: $period', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                      const Spacer(),
                      if (createdAt.isNotEmpty) Text(_fmtDate(createdAt), style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                    ]),
                  ])));
              }),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Color _statusColor(String s) => switch(s) { 'APPROVED' => Colors.green, 'PAID' => Colors.blue, 'CANCELLED' => Colors.grey, _ => Colors.orange };
  String _statusLabel(String s) => switch(s) { 'APPROVED' => 'معتمدة', 'PAID' => 'مصروفة', 'CANCELLED' => 'ملغاة', 'PENDING' => 'معلقة', _ => s };
  String _fmtDate(String d) { try { return DateFormat('yyyy/MM/dd').format(DateTime.parse(d)); } catch (_) { return d; } }
}
