import 'package:flutter/material.dart';
import '../../data/models/payslip_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/premium_widgets.dart';

class PayslipDetailsPage extends StatelessWidget {
  final PayslipModel payslip;

  const PayslipDetailsPage({super.key, required this.payslip});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryColor,
      appBar: AppBar(
        title: Text('راتب ${payslip.periodLabel}'),
        centerTitle: true,
      ),
      body: PremiumFadeView(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Summary Card
            _SummaryCard(payslip: payslip),
            const SizedBox(height: 16),

            // Earnings Section
            _SectionCard(
              title: '💰 المستحقات',
              items: payslip.earnings,
              isEarning: true,
            ),
            const SizedBox(height: 16),

            // Deductions Section
            _SectionCard(
              title: '📉 الخصومات',
              items: payslip.deductions,
              isEarning: false,
            ),
            const SizedBox(height: 16),

            // Calculation Trace
            if (payslip.calculationTrace != null && 
                payslip.calculationTrace!.isNotEmpty)
              _TraceCard(trace: payslip.calculationTrace!),
          ],
        ),
      ),
    ),
  );
}
}

class _SummaryCard extends StatelessWidget {
  final PayslipModel payslip;

  const _SummaryCard({required this.payslip});

  @override
  Widget build(BuildContext context) {
    return OfficialCard(
      backgroundColor: AppTheme.primaryColor,
      showChampagneAccent: true,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      child: Column(
        children: [
          Text(
            'صافي الراتب المستحق',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 14,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),
          AnimatedCounter(
            value: payslip.netSalary,
            suffix: ' ر.س',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 40,
              fontWeight: FontWeight.bold,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 32),
          const DashedDivider(color: Colors.white),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _SummaryItem(
                  label: 'الراتب الأساسي',
                  value: payslip.baseSalary,
                ),
              ),
              Expanded(
                child: _SummaryItem(
                  label: 'إجمالي البدلات',
                  value: payslip.grossSalary - payslip.baseSalary,
                ),
              ),
              Expanded(
                child: _SummaryItem(
                  label: 'إجمالي الخصومات',
                  value: payslip.totalDeductions,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final double value;

  const _SummaryItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.8),
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${value.toStringAsFixed(0)} ر.س',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final List<PayslipLineModel> items;
  final bool isEarning;

  const _SectionCard({
    required this.title,
    required this.items,
    required this.isEarning,
  });

  @override
  Widget build(BuildContext context) {
    final total = items.fold<double>(0, (sum, item) => sum + item.amount);

    return OfficialCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                  color: isEarning ? AppTheme.successColor : AppTheme.errorColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: AppTheme.primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('لا توجد بنود حالياً', style: TextStyle(color: AppTheme.textSecondaryLight)),
            )
          else
            ...items.map((item) => _LineItem(item: item, isEarning: isEarning)),
          const SizedBox(height: 12),
          const DashedDivider(),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'المجموع الفرعي',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondaryLight,
                ),
              ),
              Text(
                '${total.toStringAsFixed(2)} ر.س',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: isEarning ? AppTheme.successColor : AppTheme.errorColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LineItem extends StatelessWidget {
  final PayslipLineModel item;
  final bool isEarning;

  const _LineItem({required this.item, required this.isEarning});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(fontSize: 14),
                ),
                if (item.description != null && item.description != item.name)
                  Text(
                    item.description!,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[600],
                    ),
                  ),
              ],
            ),
          ),
          Text(
            '${isEarning ? '+' : '-'} ${item.amount.toStringAsFixed(0)} ر.س',
            style: TextStyle(
              color: isEarning ? Colors.green : Colors.red,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _TraceCard extends StatelessWidget {
  final List<CalculationTraceModel> trace;

  const _TraceCard({required this.trace});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        initiallyExpanded: false,
        title: Text(
          '📊 خطوات الحساب (${trace.length} خطوة)',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: trace.asMap().entries.map((entry) {
                final index = entry.key;
                final step = entry.value;
                return _TraceStep(index: index + 1, step: step);
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _TraceStep extends StatelessWidget {
  final int index;
  final CalculationTraceModel step;

  const _TraceStep({required this.index, required this.step});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$index',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.description,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  step.formula,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '= ${step.result.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
