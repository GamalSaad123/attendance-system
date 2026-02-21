import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/reports_bloc.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});
  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  @override
  void initState() { super.initState(); context.read<ReportsBloc>().add(LoadAvailableReports()); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('التقارير'), centerTitle: true),
      body: BlocBuilder<ReportsBloc, ReportsState>(
        builder: (context, state) {
          if (state is ReportsLoading) return const Center(child: CircularProgressIndicator());
          if (state is ReportsError) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red.shade300), const SizedBox(height: 16),
            Text(state.message, textAlign: TextAlign.center), const SizedBox(height: 16),
            ElevatedButton(onPressed: () => context.read<ReportsBloc>().add(LoadAvailableReports()), child: const Text('إعادة المحاولة')),
          ]));
          if (state is ReportsListLoaded) {
            if (state.reports.isEmpty) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.bar_chart, size: 64, color: Colors.grey.shade400), const SizedBox(height: 16),
              Text('لا توجد تقارير متاحة', style: TextStyle(fontSize: 18, color: Colors.grey.shade600)),
            ]));
            return RefreshIndicator(
              onRefresh: () async => context.read<ReportsBloc>().add(LoadAvailableReports()),
              child: ListView.builder(padding: const EdgeInsets.all(16), itemCount: state.reports.length, itemBuilder: (context, i) {
                final report = state.reports[i];
                final name = report['name'] ?? report['title'] ?? 'تقرير';
                final description = report['description'] ?? '';
                final icon = report['icon'] ?? 'bar_chart';
                final category = report['category'] ?? '';
                return Card(margin: const EdgeInsets.only(bottom: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: Container(width: 48, height: 48,
                      decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                      child: Icon(Icons.bar_chart, color: AppTheme.primaryColor)),
                    title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (description.isNotEmpty) Text(description, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                      if (category.isNotEmpty) ...[const SizedBox(height: 4),
                        Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(6)),
                          child: Text(category, style: TextStyle(fontSize: 10, color: Colors.blue.shade700)))],
                    ]),
                    trailing: const Icon(Icons.chevron_right),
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
