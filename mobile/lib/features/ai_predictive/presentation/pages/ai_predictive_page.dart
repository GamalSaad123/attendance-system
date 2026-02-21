import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/ai_predictive_bloc.dart';

class AiPredictivePage extends StatefulWidget {
  const AiPredictivePage({super.key});
  @override
  State<AiPredictivePage> createState() => _AiPredictivePageState();
}

class _AiPredictivePageState extends State<AiPredictivePage> {
  @override
  void initState() { super.initState(); context.read<AiPredictiveBloc>().add(LoadPredictions()); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('التحليل التنبؤي'), centerTitle: true),
      body: BlocBuilder<AiPredictiveBloc, AiPredictiveState>(
        builder: (context, state) {
          if (state is AiPredictiveLoading) return const Center(child: CircularProgressIndicator());
          if (state is AiPredictiveError) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red.shade300), const SizedBox(height: 16),
            Text(state.message, textAlign: TextAlign.center), const SizedBox(height: 16),
            ElevatedButton(onPressed: () => context.read<AiPredictiveBloc>().add(LoadPredictions()), child: const Text('إعادة المحاولة')),
          ]));
          if (state is PredictionsLoaded) {
            return RefreshIndicator(
              onRefresh: () async => context.read<AiPredictiveBloc>().add(LoadPredictions()),
              child: ListView(padding: const EdgeInsets.all(16), children: [
                if (state.analysis != null) ...[
                  Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    color: AppTheme.primaryColor,
                    child: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Row(children: [Icon(Icons.auto_graph, color: Colors.white, size: 28), SizedBox(width: 8),
                        Text('تحليل الأداء', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18))]),
                      const SizedBox(height: 16),
                      _buildAnalysisStat('الدرجة الإجمالية', '${state.analysis!['overallScore'] ?? state.analysis!['score'] ?? '-'}%'),
                      _buildAnalysisStat('الاتجاه', state.analysis!['trend']?.toString() ?? '-'),
                      _buildAnalysisStat('التوصية', state.analysis!['recommendation']?.toString() ?? '-'),
                    ])),
                  ),
                  const SizedBox(height: 16),
                ],
                Text('التنبؤات', style: Theme.of(context).textTheme.titleMedium), const SizedBox(height: 8),
                if (state.predictions.isEmpty)
                  Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(padding: const EdgeInsets.all(24), child: Center(child: Column(children: [
                      Icon(Icons.psychology, size: 48, color: Colors.grey.shade400), const SizedBox(height: 8),
                      Text('لا توجد تنبؤات حالياً', style: TextStyle(color: Colors.grey.shade600)),
                    ]))))
                else ...state.predictions.map((p) {
                  final title = p['title'] ?? p['type'] ?? 'تنبؤ';
                  final description = p['description'] ?? p['message'] ?? '';
                  final confidence = (p['confidence'] ?? p['probability'] ?? 0).toDouble();
                  final severity = p['severity'] ?? 'INFO';
                  return Card(margin: const EdgeInsets.only(bottom: 8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
                      Container(width: 40, height: 40,
                        decoration: BoxDecoration(color: _severityColor(severity).withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                        child: Icon(_severityIcon(severity), color: _severityColor(severity), size: 20)),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        if (description.isNotEmpty) Text(description, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                        if (confidence > 0) Text('الثقة: ${(confidence * 100).toStringAsFixed(0)}%', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                      ])),
                    ])),
                  );
                }),
              ]),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildAnalysisStat(String label, String value) => Padding(padding: const EdgeInsets.only(bottom: 4),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
      Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
    ]));

  Color _severityColor(String s) => switch(s.toUpperCase()) { 'HIGH' || 'CRITICAL' => Colors.red, 'MEDIUM' || 'WARNING' => Colors.orange, _ => Colors.blue };
  IconData _severityIcon(String s) => switch(s.toUpperCase()) { 'HIGH' || 'CRITICAL' => Icons.warning, 'MEDIUM' || 'WARNING' => Icons.info, _ => Icons.lightbulb };
}
