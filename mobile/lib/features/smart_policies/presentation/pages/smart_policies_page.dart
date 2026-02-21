import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/smart_policies_bloc.dart';

class SmartPoliciesPage extends StatefulWidget {
  const SmartPoliciesPage({super.key});
  @override
  State<SmartPoliciesPage> createState() => _SmartPoliciesPageState();
}

class _SmartPoliciesPageState extends State<SmartPoliciesPage> {
  @override
  void initState() { super.initState(); context.read<SmartPoliciesBloc>().add(LoadMyPolicies()); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('السياسات الذكية'), centerTitle: true),
      body: BlocBuilder<SmartPoliciesBloc, SmartPoliciesState>(
        builder: (context, state) {
          if (state is SmartPoliciesLoading) return const Center(child: CircularProgressIndicator());
          if (state is SmartPoliciesError) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red.shade300), const SizedBox(height: 16),
            Text(state.message, textAlign: TextAlign.center), const SizedBox(height: 16),
            ElevatedButton(onPressed: () => context.read<SmartPoliciesBloc>().add(LoadMyPolicies()), child: const Text('إعادة المحاولة')),
          ]));
          if (state is SmartPoliciesLoaded) {
            if (state.policies.isEmpty) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.policy, size: 64, color: Colors.grey.shade400), const SizedBox(height: 16),
              Text('لا توجد سياسات مطبقة', style: TextStyle(fontSize: 18, color: Colors.grey.shade600)),
            ]));
            return RefreshIndicator(
              onRefresh: () async => context.read<SmartPoliciesBloc>().add(LoadMyPolicies()),
              child: ListView.builder(padding: const EdgeInsets.all(16), itemCount: state.policies.length, itemBuilder: (context, i) {
                final policy = state.policies[i];
                final name = policy['name'] ?? policy['title'] ?? 'سياسة';
                final nameAr = policy['nameAr'] ?? name;
                final description = policy['description'] ?? '';
                final category = policy['category'] ?? policy['type'] ?? '';
                final isActive = policy['isActive'] ?? true;
                final effectiveDate = policy['effectiveDate'] ?? policy['startDate'] ?? '';
                return Card(margin: const EdgeInsets.only(bottom: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: Container(width: 40, height: 40,
                      decoration: BoxDecoration(color: isActive ? Colors.green.withOpacity(0.1) : Colors.grey.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                      child: Icon(Icons.policy, color: isActive ? Colors.green : Colors.grey, size: 20)),
                    title: Text(nameAr, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    subtitle: Row(children: [
                      if (category.isNotEmpty) Container(margin: const EdgeInsets.only(top: 4), padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(6)),
                        child: Text(category, style: TextStyle(fontSize: 10, color: Colors.blue.shade700))),
                    ]),
                    children: [
                      Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (description.isNotEmpty) Text(description, style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
                        if (effectiveDate.isNotEmpty) ...[const SizedBox(height: 8),
                          Text('سارية من: ${effectiveDate.length >= 10 ? effectiveDate.substring(0, 10) : effectiveDate}', style: TextStyle(fontSize: 12, color: Colors.grey.shade500))],
                      ])),
                    ],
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
}
