import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/kpi_bloc.dart';

class KpiPage extends StatefulWidget {
  const KpiPage({super.key});
  @override
  State<KpiPage> createState() => _KpiPageState();
}

class _KpiPageState extends State<KpiPage> {
  @override
  void initState() { super.initState(); context.read<KpiBloc>().add(LoadMyKPIs()); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مؤشرات الأداء KPI'), centerTitle: true),
      body: BlocBuilder<KpiBloc, KpiState>(
        builder: (context, state) {
          if (state is KpiLoading) return const Center(child: CircularProgressIndicator());
          if (state is KpiError) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red.shade300), const SizedBox(height: 16),
            Text(state.message, textAlign: TextAlign.center), const SizedBox(height: 16),
            ElevatedButton(onPressed: () => context.read<KpiBloc>().add(LoadMyKPIs()), child: const Text('إعادة المحاولة')),
          ]));
          if (state is KpiAssignmentsLoaded) {
            if (state.assignments.isEmpty) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.insights, size: 64, color: Colors.grey.shade400), const SizedBox(height: 16),
              Text('لا توجد مؤشرات أداء', style: TextStyle(fontSize: 18, color: Colors.grey.shade600)),
            ]));
            return RefreshIndicator(
              onRefresh: () async => context.read<KpiBloc>().add(LoadMyKPIs()),
              child: ListView.builder(padding: const EdgeInsets.all(16), itemCount: state.assignments.length, itemBuilder: (context, i) {
                final kpi = state.assignments[i];
                final def = kpi['kpiDefinition'] ?? {};
                final name = def['name'] ?? def['nameAr'] ?? 'مؤشر';
                final target = (kpi['target'] ?? 0).toDouble();
                final actual = (kpi['actualValue'] ?? 0).toDouble();
                final score = (kpi['score'] ?? 0).toDouble();
                final weight = (kpi['weight'] ?? 0).toDouble();
                final unit = def['unit'] ?? '';
                final progress = target > 0 ? (actual / target).clamp(0.0, 1.5) : 0.0;

                return Card(margin: const EdgeInsets.only(bottom: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(width: 40, height: 40,
                        decoration: BoxDecoration(color: _scoreColor(score).withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                        child: Center(child: Text('${score.toStringAsFixed(0)}%', style: TextStyle(color: _scoreColor(score), fontSize: 12, fontWeight: FontWeight.bold))),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        Text('الهدف: $target $unit  |  الفعلي: $actual $unit', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                      ])),
                    ]),
                    const SizedBox(height: 12),
                    ClipRRect(borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(value: progress.clamp(0.0, 1.0), minHeight: 8,
                        backgroundColor: Colors.grey.shade200, valueColor: AlwaysStoppedAnimation(_scoreColor(score)))),
                    const SizedBox(height: 8),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text('الوزن: ${weight.toStringAsFixed(0)}%', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                      Text('${(progress * 100).clamp(0, 150).toStringAsFixed(0)}% من الهدف',
                        style: TextStyle(fontSize: 12, color: _scoreColor(score), fontWeight: FontWeight.w600)),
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

  Color _scoreColor(double score) {
    if (score >= 90) return Colors.green;
    if (score >= 70) return Colors.blue;
    if (score >= 50) return Colors.orange;
    return Colors.red;
  }
}
