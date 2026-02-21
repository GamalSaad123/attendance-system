import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/excuses_bloc.dart';

class ExcusesPage extends StatefulWidget {
  const ExcusesPage({super.key});

  @override
  State<ExcusesPage> createState() => _ExcusesPageState();
}

class _ExcusesPageState extends State<ExcusesPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    context.read<ExcusesBloc>().add(LoadMyExcuses());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('أعذار الحضور'),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'طلباتي', icon: Icon(Icons.list_alt)),
            Tab(text: 'طلب جديد', icon: Icon(Icons.add_circle_outline)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildMyExcusesList(),
          _buildNewExcuseForm(),
        ],
      ),
    );
  }

  Widget _buildMyExcusesList() {
    return BlocBuilder<ExcusesBloc, ExcusesState>(
      builder: (context, state) {
        if (state is ExcusesLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is ExcusesError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 48, color: Colors.red.shade300),
                const SizedBox(height: 16),
                Text(state.message, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => context.read<ExcusesBloc>().add(LoadMyExcuses()),
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          );
        }
        if (state is ExcusesLoaded) {
          if (state.excuses.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inbox_outlined, size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text('لا توجد أعذار', style: TextStyle(fontSize: 18, color: Colors.grey.shade600)),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => context.read<ExcusesBloc>().add(LoadMyExcuses()),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: state.excuses.length,
              itemBuilder: (context, index) => _ExcuseCard(excuse: state.excuses[index]),
            ),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildNewExcuseForm() {
    return const _CreateExcuseForm();
  }
}

class _ExcuseCard extends StatelessWidget {
  final dynamic excuse;
  const _ExcuseCard({required this.excuse});

  @override
  Widget build(BuildContext context) {
    final status = excuse['status'] ?? 'PENDING';
    final excuseType = excuse['excuseType'] ?? '';
    final reason = excuse['reason'] ?? '';
    final createdAt = excuse['createdAt'] ?? '';
    final lateMinutes = excuse['originalLateMinutes'] ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    _getExcuseTypeLabel(excuseType),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                _StatusBadge(status: status),
              ],
            ),
            const SizedBox(height: 8),
            Text(reason, style: TextStyle(color: Colors.grey.shade700)),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.access_time, size: 16, color: Colors.grey.shade500),
                const SizedBox(width: 4),
                Text('$lateMinutes دقيقة تأخير', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                const Spacer(),
                Text(
                  _formatDate(createdAt),
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                ),
              ],
            ),
            if (status == 'PENDING') ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => context.read<ExcusesBloc>().add(CancelExcuse(excuse['id'])),
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: const Text('إلغاء الطلب'),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _getExcuseTypeLabel(String type) {
    switch (type) {
      case 'TRAFFIC': return 'ازدحام مروري';
      case 'MEDICAL': return 'ظرف طبي';
      case 'FAMILY_EMERGENCY': return 'طارئ عائلي';
      case 'OFFICIAL_TASK': return 'مهمة رسمية';
      case 'WEATHER': return 'أحوال جوية';
      case 'CAR_BREAKDOWN': return 'عطل سيارة';
      case 'OTHER': return 'أخرى';
      default: return type;
    }
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '';
    try {
      return DateFormat('yyyy/MM/dd').format(DateTime.parse(dateStr));
    } catch (_) {
      return dateStr;
    }
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    String label;
    switch (status) {
      case 'APPROVED':
        color = Colors.green;
        label = 'مقبول';
        break;
      case 'MGR_APPROVED':
        color = Colors.blue;
        label = 'موافقة المدير';
        break;
      case 'REJECTED':
        color = Colors.red;
        label = 'مرفوض';
        break;
      case 'CANCELLED':
        color = Colors.grey;
        label = 'ملغي';
        break;
      default:
        color = Colors.orange;
        label = 'معلق';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

class _CreateExcuseForm extends StatefulWidget {
  const _CreateExcuseForm();
  @override
  State<_CreateExcuseForm> createState() => _CreateExcuseFormState();
}

class _CreateExcuseFormState extends State<_CreateExcuseForm> {
  final _formKey = GlobalKey<FormState>();
  String _excuseType = 'TRAFFIC';
  final _reasonController = TextEditingController();

  final _excuseTypes = [
    {'value': 'TRAFFIC', 'label': 'ازدحام مروري', 'icon': Icons.traffic},
    {'value': 'MEDICAL', 'label': 'ظرف طبي', 'icon': Icons.local_hospital},
    {'value': 'FAMILY_EMERGENCY', 'label': 'طارئ عائلي', 'icon': Icons.family_restroom},
    {'value': 'OFFICIAL_TASK', 'label': 'مهمة رسمية', 'icon': Icons.work},
    {'value': 'WEATHER', 'label': 'أحوال جوية', 'icon': Icons.cloud},
    {'value': 'CAR_BREAKDOWN', 'label': 'عطل سيارة', 'icon': Icons.car_repair},
    {'value': 'OTHER', 'label': 'أخرى', 'icon': Icons.more_horiz},
  ];

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ExcusesBloc, ExcusesState>(
      listener: (context, state) {
        if (state is ExcuseCreated) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم إرسال العذر بنجاح'), backgroundColor: Colors.green),
          );
          _reasonController.clear();
          context.read<ExcusesBloc>().add(LoadMyExcuses());
        }
        if (state is ExcusesError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: Colors.red),
          );
        }
      },
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('نوع العذر', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _excuseTypes.map((type) {
                  final isSelected = _excuseType == type['value'];
                  return ChoiceChip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(type['icon'] as IconData, size: 16),
                        const SizedBox(width: 4),
                        Text(type['label'] as String),
                      ],
                    ),
                    selected: isSelected,
                    onSelected: (_) => setState(() => _excuseType = type['value'] as String),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              const Text('سبب العذر', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _reasonController,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'اكتب سبب التأخير أو الغياب...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (v) => v == null || v.trim().isEmpty ? 'الرجاء كتابة السبب' : null,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _submitExcuse,
                  icon: const Icon(Icons.send),
                  label: const Text('إرسال العذر'),
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _submitExcuse() {
    if (!_formKey.currentState!.validate()) return;
    context.read<ExcusesBloc>().add(CreateExcuse({
      'excuseType': _excuseType,
      'reason': _reasonController.text.trim(),
    }));
  }
}
