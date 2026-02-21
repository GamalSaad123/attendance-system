import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/custody_audit_bloc.dart';

class CustodyAuditPage extends StatefulWidget {
  const CustodyAuditPage({super.key});
  @override
  State<CustodyAuditPage> createState() => _CustodyAuditPageState();
}

class _CustodyAuditPageState extends State<CustodyAuditPage> {
  @override
  void initState() { super.initState(); context.read<CustodyAuditBloc>().add(LoadMyCustodies()); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تدقيق العهد'), centerTitle: true),
      body: BlocBuilder<CustodyAuditBloc, CustodyAuditState>(
        builder: (context, state) {
          if (state is CustodyAuditLoading) return const Center(child: CircularProgressIndicator());
          if (state is CustodyAuditError) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red.shade300), const SizedBox(height: 16),
            Text(state.message, textAlign: TextAlign.center), const SizedBox(height: 16),
            ElevatedButton(onPressed: () => context.read<CustodyAuditBloc>().add(LoadMyCustodies()), child: const Text('إعادة المحاولة')),
          ]));
          if (state is CustodyAuditLoaded) {
            if (state.custodies.isEmpty) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey.shade400), const SizedBox(height: 16),
              Text('لا توجد عهد', style: TextStyle(fontSize: 18, color: Colors.grey.shade600)),
            ]));
            return RefreshIndicator(
              onRefresh: () async => context.read<CustodyAuditBloc>().add(LoadMyCustodies()),
              child: ListView.builder(padding: const EdgeInsets.all(16), itemCount: state.custodies.length, itemBuilder: (context, i) {
                final c = state.custodies[i];
                final itemName = c['custodyItem']?['name'] ?? c['name'] ?? c['itemName'] ?? 'عهدة';
                final status = c['status'] ?? 'ACTIVE';
                final serialNumber = c['custodyItem']?['serialNumber'] ?? c['serialNumber'] ?? '';
                final assignedDate = c['assignedAt'] ?? c['createdAt'] ?? '';
                return Card(margin: const EdgeInsets.only(bottom: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
                    Container(width: 48, height: 48,
                      decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(12)),
                      child: Icon(Icons.inventory, color: Colors.blue.shade700)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(itemName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      if (serialNumber.isNotEmpty) Text('الرقم التسلسلي: $serialNumber', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                      if (assignedDate.isNotEmpty) Text('تاريخ الاستلام: ${assignedDate.substring(0, 10)}', style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                    ])),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: status == 'ACTIVE' ? Colors.green.withOpacity(0.1) : Colors.grey.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                      child: Text(status == 'ACTIVE' ? 'نشطة' : 'مسترجعة', style: TextStyle(fontSize: 12, color: status == 'ACTIVE' ? Colors.green : Colors.grey))),
                  ])),
                );
              }),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
