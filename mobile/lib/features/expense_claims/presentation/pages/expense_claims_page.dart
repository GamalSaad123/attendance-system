import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/expense_claims_bloc.dart';

class ExpenseClaimsPage extends StatefulWidget {
  const ExpenseClaimsPage({super.key});
  @override
  State<ExpenseClaimsPage> createState() => _ExpenseClaimsPageState();
}

class _ExpenseClaimsPageState extends State<ExpenseClaimsPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    context.read<ExpenseClaimsBloc>().add(LoadMyExpenseClaims());
  }

  @override
  void dispose() { _tabController.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('مطالبات المصروفات'),
        centerTitle: true,
        bottom: TabBar(controller: _tabController, tabs: const [
          Tab(text: 'مطالباتي', icon: Icon(Icons.receipt_long)),
          Tab(text: 'طلب جديد', icon: Icon(Icons.add_circle_outline)),
        ]),
      ),
      body: TabBarView(controller: _tabController, children: [_buildClaimsList(), _buildCreateForm()]),
    );
  }

  Widget _buildClaimsList() {
    return BlocBuilder<ExpenseClaimsBloc, ExpenseClaimsState>(
      builder: (context, state) {
        if (state is ExpenseClaimsLoading) return const Center(child: CircularProgressIndicator());
        if (state is ExpenseClaimsError) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.error_outline, size: 48, color: Colors.red.shade300), const SizedBox(height: 16),
          Text(state.message), const SizedBox(height: 16),
          ElevatedButton(onPressed: () => context.read<ExpenseClaimsBloc>().add(LoadMyExpenseClaims()), child: const Text('إعادة المحاولة')),
        ]));
        if (state is ExpenseClaimsLoaded) {
          if (state.claims.isEmpty) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.receipt_long_outlined, size: 64, color: Colors.grey.shade400), const SizedBox(height: 16),
            Text('لا توجد مطالبات', style: TextStyle(fontSize: 18, color: Colors.grey.shade600)),
          ]));
          return RefreshIndicator(
            onRefresh: () async => context.read<ExpenseClaimsBloc>().add(LoadMyExpenseClaims()),
            child: ListView.builder(padding: const EdgeInsets.all(16), itemCount: state.claims.length, itemBuilder: (context, index) {
              final claim = state.claims[index];
              final amount = (claim['amount'] ?? claim['totalAmount'] ?? 0).toDouble();
              final status = claim['status'] ?? 'PENDING';
              final category = claim['category'] ?? claim['expenseType'] ?? '';
              final description = claim['description'] ?? '';
              final createdAt = claim['createdAt'] ?? '';
              return Card(margin: const EdgeInsets.only(bottom: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Expanded(child: Text(category.isNotEmpty ? category : 'مطالبة', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                    Text('${amount.toStringAsFixed(2)} ر.س', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.primaryColor)),
                  ]),
                  if (description.isNotEmpty) ...[const SizedBox(height: 8), Text(description, style: TextStyle(color: Colors.grey.shade700))],
                  const SizedBox(height: 8),
                  Row(children: [
                    Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: _statusColor(status).withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                      child: Text(_statusLabel(status), style: TextStyle(color: _statusColor(status), fontSize: 12))),
                    const Spacer(),
                    if (createdAt.isNotEmpty) Text(_formatDate(createdAt), style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                  ]),
                ])));
            }),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildCreateForm() {
    final formKey = GlobalKey<FormState>();
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String category = 'TRANSPORT';
    final categories = [
      {'value': 'TRANSPORT', 'label': 'مواصلات', 'icon': Icons.directions_car},
      {'value': 'MEALS', 'label': 'وجبات', 'icon': Icons.restaurant},
      {'value': 'SUPPLIES', 'label': 'مستلزمات', 'icon': Icons.shopping_bag},
      {'value': 'TRAVEL', 'label': 'سفر', 'icon': Icons.flight},
      {'value': 'OTHER', 'label': 'أخرى', 'icon': Icons.more_horiz},
    ];

    return BlocListener<ExpenseClaimsBloc, ExpenseClaimsState>(
      listener: (context, state) {
        if (state is ExpenseClaimCreated) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال المطالبة بنجاح'), backgroundColor: Colors.green));
          amountCtrl.clear(); descCtrl.clear();
          context.read<ExpenseClaimsBloc>().add(LoadMyExpenseClaims());
        }
        if (state is ExpenseClaimsError) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message), backgroundColor: Colors.red));
      },
      child: StatefulBuilder(builder: (context, setFormState) => SingleChildScrollView(padding: const EdgeInsets.all(16),
        child: Form(key: formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('نوع المصروف', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)), const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: categories.map((c) => ChoiceChip(
            label: Row(mainAxisSize: MainAxisSize.min, children: [Icon(c['icon'] as IconData, size: 16), const SizedBox(width: 4), Text(c['label'] as String)]),
            selected: category == c['value'],
            onSelected: (_) => setFormState(() => category = c['value'] as String),
          )).toList()),
          const SizedBox(height: 24),
          const Text('المبلغ (ر.س)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)), const SizedBox(height: 8),
          TextFormField(controller: amountCtrl, keyboardType: TextInputType.number,
            decoration: InputDecoration(hintText: '0.00', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
            validator: (v) => v == null || v.isEmpty || double.tryParse(v) == null ? 'أدخل المبلغ' : null),
          const SizedBox(height: 24),
          const Text('الوصف', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)), const SizedBox(height: 8),
          TextFormField(controller: descCtrl, maxLines: 3,
            decoration: InputDecoration(hintText: 'وصف المصروف...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
          const SizedBox(height: 24),
          SizedBox(width: double.infinity, height: 48, child: ElevatedButton.icon(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              context.read<ExpenseClaimsBloc>().add(CreateExpenseClaim({
                'category': category, 'amount': double.parse(amountCtrl.text), 'description': descCtrl.text.trim(),
              }));
            },
            icon: const Icon(Icons.send), label: const Text('إرسال المطالبة'),
            style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          )),
        ])),
      )),
    );
  }

  Color _statusColor(String s) => switch(s) { 'APPROVED' => Colors.green, 'REJECTED' => Colors.red, 'CANCELLED' => Colors.grey, _ => Colors.orange };
  String _statusLabel(String s) => switch(s) { 'APPROVED' => 'مقبولة', 'REJECTED' => 'مرفوضة', 'CANCELLED' => 'ملغاة', 'PENDING' => 'معلقة', _ => s };
  String _formatDate(String d) { try { return DateFormat('yyyy/MM/dd').format(DateTime.parse(d)); } catch (_) { return d; } }
}
