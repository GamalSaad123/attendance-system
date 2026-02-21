import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/timesheets_bloc.dart';

class TimesheetsPage extends StatefulWidget {
  const TimesheetsPage({super.key});
  @override
  State<TimesheetsPage> createState() => _TimesheetsPageState();
}

class _TimesheetsPageState extends State<TimesheetsPage> {
  @override
  void initState() { super.initState(); context.read<TimesheetsBloc>().add(LoadMyTimesheets()); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('جداول الدوام'), centerTitle: true),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateSheet(context),
        child: const Icon(Icons.add),
      ),
      body: BlocConsumer<TimesheetsBloc, TimesheetsState>(
        listener: (context, state) {
          if (state is TimesheetCreated || state is TimesheetSubmitted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم بنجاح'), backgroundColor: Colors.green));
            context.read<TimesheetsBloc>().add(LoadMyTimesheets());
          }
          if (state is TimesheetsError) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message), backgroundColor: Colors.red));
        },
        builder: (context, state) {
          if (state is TimesheetsLoading) return const Center(child: CircularProgressIndicator());
          if (state is TimesheetsLoaded) {
            if (state.timesheets.isEmpty) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.timer_outlined, size: 64, color: Colors.grey.shade400), const SizedBox(height: 16),
              Text('لا توجد جداول دوام', style: TextStyle(fontSize: 18, color: Colors.grey.shade600)),
            ]));
            return RefreshIndicator(
              onRefresh: () async => context.read<TimesheetsBloc>().add(LoadMyTimesheets()),
              child: ListView.builder(padding: const EdgeInsets.all(16), itemCount: state.timesheets.length, itemBuilder: (context, i) {
                final ts = state.timesheets[i];
                final status = ts['status'] ?? 'DRAFT';
                final totalHours = (ts['totalHours'] ?? 0).toDouble();
                final startDate = ts['startDate'] ?? '';
                final endDate = ts['endDate'] ?? '';
                final billableHours = (ts['billableHours'] ?? 0).toDouble();
                return Card(margin: const EdgeInsets.only(bottom: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text('${_fmtDate(startDate)} - ${_fmtDate(endDate)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      _StatusChip(status: status),
                    ]),
                    const SizedBox(height: 12),
                    Row(children: [
                      _StatItem(icon: Icons.access_time, label: 'إجمالي', value: '${totalHours.toStringAsFixed(1)} ساعة'),
                      const SizedBox(width: 16),
                      _StatItem(icon: Icons.attach_money, label: 'قابلة للفوترة', value: '${billableHours.toStringAsFixed(1)} ساعة'),
                    ]),
                    if (status == 'DRAFT') ...[const SizedBox(height: 12),
                      SizedBox(width: double.infinity, child: ElevatedButton.icon(
                        onPressed: () => context.read<TimesheetsBloc>().add(SubmitTimesheet(ts['id'])),
                        icon: const Icon(Icons.send, size: 18), label: const Text('تقديم للاعتماد'),
                        style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                      )),
                    ],
                  ])));
              }),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  void _showCreateSheet(BuildContext ctx) {
    showModalBottomSheet(context: ctx, isScrollControlled: true, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('إنشاء جدول دوام جديد', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)), const SizedBox(height: 16),
          const Text('سيتم إنشاء جدول دوام للأسبوع الحالي'), const SizedBox(height: 16),
          SizedBox(width: double.infinity, height: 48, child: ElevatedButton(
            onPressed: () {
              final now = DateTime.now();
              final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
              final endOfWeek = startOfWeek.add(const Duration(days: 6));
              context.read<TimesheetsBloc>().add(CreateTimesheet({
                'startDate': DateFormat('yyyy-MM-dd').format(startOfWeek),
                'endDate': DateFormat('yyyy-MM-dd').format(endOfWeek),
              }));
              Navigator.pop(ctx);
            },
            child: const Text('إنشاء'),
          )),
        ]),
      ),
    );
  }

  String _fmtDate(String d) { try { return DateFormat('MM/dd').format(DateTime.parse(d)); } catch (_) { return d; } }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});
  @override
  Widget build(BuildContext context) {
    final (color, label) = switch(status) {
      'DRAFT' => (Colors.grey, 'مسودة'),
      'SUBMITTED' => (Colors.orange, 'مقدم'),
      'APPROVED' => (Colors.green, 'معتمد'),
      'REJECTED' => (Colors.red, 'مرفوض'),
      'PAYROLLED' => (Colors.blue, 'مصروف'),
      _ => (Colors.grey, status),
    };
    return Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withOpacity(0.3))),
      child: Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)));
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon; final String label; final String value;
  const _StatItem({required this.icon, required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Row(children: [
    Icon(icon, size: 16, color: Colors.grey.shade600), const SizedBox(width: 4),
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
      Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
    ]),
  ]);
}
