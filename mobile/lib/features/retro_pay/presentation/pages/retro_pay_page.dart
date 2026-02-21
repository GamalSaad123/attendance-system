import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/retro_pay_bloc.dart';

class RetroPayPage extends StatefulWidget {
  const RetroPayPage({super.key});

  @override
  State<RetroPayPage> createState() => _RetroPayPageState();
}

class _RetroPayPageState extends State<RetroPayPage> {
  @override
  void initState() {
    super.initState();
    context.read<RetroPayBloc>().add(LoadMyRetroPay());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تعديلات بأثر رجعي'),
        centerTitle: true,
      ),
      body: BlocBuilder<RetroPayBloc, RetroPayState>(
        builder: (context, state) {
          if (state is RetroPayLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is RetroPayError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 48, color: Colors.red.shade300),
                  const SizedBox(height: 16),
                  Text(state.message, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.read<RetroPayBloc>().add(LoadMyRetroPay()),
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            );
          }
          if (state is RetroPayLoaded) {
            if (state.items.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.history, size: 64, color: Colors.grey.shade400),
                    const SizedBox(height: 16),
                    Text('لا توجد تعديلات بأثر رجعي', style: TextStyle(fontSize: 18, color: Colors.grey.shade600)),
                  ],
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: () async => context.read<RetroPayBloc>().add(LoadMyRetroPay()),
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: state.items.length,
                itemBuilder: (context, index) => _RetroPayCard(item: state.items[index]),
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

class _RetroPayCard extends StatelessWidget {
  final dynamic item;
  const _RetroPayCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final type = item['type'] ?? item['adjustmentType'] ?? '';
    final amount = (item['amount'] ?? 0).toDouble();
    final reason = item['reason'] ?? item['description'] ?? '';
    final status = item['status'] ?? 'PENDING';
    final createdAt = item['createdAt'] ?? '';
    final isPositive = amount >= 0;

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
                Expanded(child: Text(type.isNotEmpty ? type : 'تعديل', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                Text(
                  '${isPositive ? '+' : ''}${amount.toStringAsFixed(2)} ر.س',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: isPositive ? Colors.green : Colors.red,
                  ),
                ),
              ],
            ),
            if (reason.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(reason, style: TextStyle(color: Colors.grey.shade700)),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: _statusColor(status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(_statusLabel(status), style: TextStyle(color: _statusColor(status), fontSize: 12)),
                ),
                const Spacer(),
                if (createdAt.isNotEmpty)
                  Text(_formatDate(createdAt), style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'APPROVED': return Colors.green;
      case 'APPLIED': return Colors.green;
      case 'REJECTED': return Colors.red;
      case 'CANCELLED': return Colors.grey;
      default: return Colors.orange;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'APPROVED': return 'مقبول';
      case 'APPLIED': return 'مطبق';
      case 'REJECTED': return 'مرفوض';
      case 'CANCELLED': return 'ملغي';
      case 'PENDING': return 'معلق';
      default: return status;
    }
  }

  String _formatDate(String dateStr) {
    try {
      return DateFormat('yyyy/MM/dd').format(DateTime.parse(dateStr));
    } catch (_) {
      return dateStr;
    }
  }
}
