import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/workflows_bloc.dart';

class WorkflowsPage extends StatefulWidget {
  const WorkflowsPage({super.key});
  @override
  State<WorkflowsPage> createState() => _WorkflowsPageState();
}

class _WorkflowsPageState extends State<WorkflowsPage> {
  @override
  void initState() { super.initState(); context.read<WorkflowsBloc>().add(LoadMyWorkflowTasks()); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سير العمل'), centerTitle: true),
      body: BlocConsumer<WorkflowsBloc, WorkflowsState>(
        listener: (context, state) {
          if (state is WorkflowStepCompleted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إكمال الخطوة بنجاح'), backgroundColor: Colors.green));
            context.read<WorkflowsBloc>().add(LoadMyWorkflowTasks());
          }
          if (state is WorkflowsError) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message), backgroundColor: Colors.red));
        },
        builder: (context, state) {
          if (state is WorkflowsLoading) return const Center(child: CircularProgressIndicator());
          if (state is WorkflowTasksLoaded) {
            if (state.tasks.isEmpty) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.account_tree_outlined, size: 64, color: Colors.grey.shade400), const SizedBox(height: 16),
              Text('لا توجد مهام سير عمل', style: TextStyle(fontSize: 18, color: Colors.grey.shade600)),
            ]));
            return RefreshIndicator(
              onRefresh: () async => context.read<WorkflowsBloc>().add(LoadMyWorkflowTasks()),
              child: ListView.builder(padding: const EdgeInsets.all(16), itemCount: state.tasks.length, itemBuilder: (context, i) {
                final task = state.tasks[i];
                final templateName = task['template']?['name'] ?? task['workflowName'] ?? 'مهمة';
                final status = task['status'] ?? 'RUNNING';
                final currentStep = task['currentStep'] ?? task['stepName'] ?? '';
                final createdAt = task['createdAt'] ?? '';
                final icon = task['template']?['icon'] ?? '📋';
                return Card(margin: const EdgeInsets.only(bottom: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(width: 40, height: 40,
                        decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                        child: Center(child: Text(icon, style: const TextStyle(fontSize: 20))),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(templateName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        if (currentStep.isNotEmpty) Text('الخطوة: $currentStep', style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
                      ])),
                      Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: _statusColor(status).withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                        child: Text(_statusLabel(status), style: TextStyle(color: _statusColor(status), fontSize: 12))),
                    ]),
                    if (createdAt.isNotEmpty) ...[const SizedBox(height: 8),
                      Text(_fmtDate(createdAt), style: TextStyle(fontSize: 12, color: Colors.grey.shade500))],
                    if (status == 'WAITING_INPUT' || status == 'RUNNING') ...[const SizedBox(height: 12),
                      SizedBox(width: double.infinity, child: ElevatedButton.icon(
                        onPressed: () => _showActionSheet(context, task),
                        icon: const Icon(Icons.check_circle_outline, size: 18), label: const Text('إكمال الخطوة'),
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

  void _showActionSheet(BuildContext ctx, dynamic task) {
    final notesCtrl = TextEditingController();
    showModalBottomSheet(context: ctx, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('إكمال الخطوة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)), const SizedBox(height: 16),
          TextField(controller: notesCtrl, maxLines: 3, decoration: InputDecoration(hintText: 'ملاحظات (اختياري)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء'))),
            const SizedBox(width: 12),
            Expanded(child: ElevatedButton(onPressed: () {
              final instanceId = task['id'] ?? '';
              final stepId = task['currentStepId'] ?? task['steps']?[0]?['id'] ?? '';
              context.read<WorkflowsBloc>().add(CompleteWorkflowStep(instanceId, stepId, {
                'decision': 'APPROVED', 'notes': notesCtrl.text.trim(),
              }));
              Navigator.pop(ctx);
            }, child: const Text('تأكيد'))),
          ]),
        ]),
      ),
    );
  }

  Color _statusColor(String s) => switch(s) { 'COMPLETED' => Colors.green, 'CANCELLED' => Colors.grey, 'FAILED' => Colors.red, _ => Colors.orange };
  String _statusLabel(String s) => switch(s) { 'RUNNING' => 'قيد التنفيذ', 'WAITING_INPUT' => 'بانتظار إجراء', 'COMPLETED' => 'مكتمل', 'CANCELLED' => 'ملغي', 'FAILED' => 'فشل', _ => s };
  String _fmtDate(String d) { try { return DateFormat('yyyy/MM/dd HH:mm').format(DateTime.parse(d)); } catch (_) { return d; } }
}
