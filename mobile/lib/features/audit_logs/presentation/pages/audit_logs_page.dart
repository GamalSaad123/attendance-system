import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../bloc/audit_logs_bloc.dart';

class AuditLogsPage extends StatefulWidget {
  const AuditLogsPage({super.key});
  @override
  State<AuditLogsPage> createState() => _AuditLogsPageState();
}

class _AuditLogsPageState extends State<AuditLogsPage> {
  @override
  void initState() { super.initState(); context.read<AuditLogsBloc>().add(LoadMyAuditLogs()); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سجل التدقيق'), centerTitle: true),
      body: BlocBuilder<AuditLogsBloc, AuditLogsState>(
        builder: (context, state) {
          if (state is AuditLogsLoading) return const Center(child: CircularProgressIndicator());
          if (state is AuditLogsError) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red.shade300), const SizedBox(height: 16),
            Text(state.message, textAlign: TextAlign.center), const SizedBox(height: 16),
            ElevatedButton(onPressed: () => context.read<AuditLogsBloc>().add(LoadMyAuditLogs()), child: const Text('إعادة المحاولة')),
          ]));
          if (state is AuditLogsLoaded) {
            if (state.logs.isEmpty) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.history, size: 64, color: Colors.grey.shade400), const SizedBox(height: 16),
              Text('لا توجد سجلات', style: TextStyle(fontSize: 18, color: Colors.grey.shade600)),
            ]));
            return RefreshIndicator(
              onRefresh: () async => context.read<AuditLogsBloc>().add(LoadMyAuditLogs()),
              child: ListView.builder(padding: const EdgeInsets.all(16), itemCount: state.logs.length, itemBuilder: (context, i) {
                final log = state.logs[i];
                final action = log['action'] ?? log['type'] ?? '';
                final entity = log['entityType'] ?? log['module'] ?? '';
                final description = log['description'] ?? log['details'] ?? '';
                final createdAt = log['createdAt'] ?? '';
                return Card(margin: const EdgeInsets.only(bottom: 8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    leading: CircleAvatar(backgroundColor: _actionColor(action).withOpacity(0.1),
                      child: Icon(_actionIcon(action), color: _actionColor(action), size: 20)),
                    title: Text('$action ${entity.isNotEmpty ? "- $entity" : ""}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (description.isNotEmpty) Text(description, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                      if (createdAt.isNotEmpty) Text(_fmtDate(createdAt), style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                    ]),
                  ),
                );
              }),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Color _actionColor(String a) => switch(a.toUpperCase()) { 'CREATE' => Colors.green, 'UPDATE' => Colors.blue, 'DELETE' => Colors.red, _ => Colors.grey };
  IconData _actionIcon(String a) => switch(a.toUpperCase()) { 'CREATE' => Icons.add_circle_outline, 'UPDATE' => Icons.edit, 'DELETE' => Icons.delete_outline, _ => Icons.history };
  String _fmtDate(String d) { try { return DateFormat('yyyy/MM/dd HH:mm').format(DateTime.parse(d)); } catch (_) { return d; } }
}
