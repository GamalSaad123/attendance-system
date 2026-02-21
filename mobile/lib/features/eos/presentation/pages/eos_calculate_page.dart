import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dio/dio.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/di/injection.dart';
import '../../domain/entities/eos_breakdown_entity.dart';
import '../../domain/entities/eos_enums.dart';
import '../../presentation/bloc/eos_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/premium_widgets.dart';

/// Employee model for picker
class _EmployeeModel {
  final String id;
  final String firstName;
  final String lastName;
  final String? employeeCode;
  final String? email;

  const _EmployeeModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.employeeCode,
    this.email,
  });

  String get fullName => '$firstName $lastName';
  
  String get displayName {
    if (employeeCode != null && employeeCode!.isNotEmpty) {
      return '$fullName ($employeeCode)';
    }
    return fullName;
  }

  factory _EmployeeModel.fromJson(Map<String, dynamic> json) {
    return _EmployeeModel(
      id: json['id']?.toString() ?? '',
      firstName: json['firstName']?.toString() ?? '',
      lastName: json['lastName']?.toString() ?? '',
      employeeCode: json['employeeCode']?.toString(),
      email: json['email']?.toString(),
    );
  }
}

/// UUID validation helper
bool _isValidUUID(String? value) {
  if (value == null || value.isEmpty) return false;
  // UUID v4 format: 8-4-4-4-12 hex characters
  final uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'
  );
  return uuidRegex.hasMatch(value);
}

/// EOS Calculate Page
/// 
/// Form to calculate end of service for an employee
class EosCalculatePage extends StatelessWidget {
  final String? preselectedUserId;

  const EosCalculatePage({super.key, this.preselectedUserId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<EosBloc>(),
      child: _EosCalculateView(preselectedUserId: preselectedUserId),
    );
  }
}

class _EosCalculateView extends StatefulWidget {
  final String? preselectedUserId;

  const _EosCalculateView({this.preselectedUserId});

  @override
  State<_EosCalculateView> createState() => _EosCalculateViewState();
}

class _EosCalculateViewState extends State<_EosCalculateView> {
  final _formKey = GlobalKey<FormState>();
  final _baseSalaryController = TextEditingController();
  final _leaveDaysController = TextEditingController();
  final _notesController = TextEditingController();
  
  DateTime _lastWorkingDay = DateTime.now();
  EosReason _selectedReason = EosReason.resignation;
  
  // Employee picker state
  List<_EmployeeModel> _employees = [];
  List<_EmployeeModel> _filteredEmployees = [];
  _EmployeeModel? _selectedEmployee;
  bool _loadingEmployees = true;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadEmployees();
  }

  @override
  void dispose() {
    _baseSalaryController.dispose();
    _leaveDaysController.dispose();
    _notesController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadEmployees() async {
    setState(() => _loadingEmployees = true);
    try {
      final dio = getIt<Dio>();
      final response = await dio.get('/users', queryParameters: {'status': 'ACTIVE'});
      
      if (response.statusCode == 200) {
        final data = response.data;
        final List<dynamic> userList = data is List 
            ? data 
            : (data is Map && data['data'] != null ? data['data'] as List : []);
        
        _employees = userList
            .map((e) => _EmployeeModel.fromJson(e as Map<String, dynamic>))
            .toList();
        
        // Sort by name
        _employees.sort((a, b) => a.fullName.compareTo(b.fullName));
        _filteredEmployees = List.from(_employees);
        
        // If preselected user, find and select them
        if (widget.preselectedUserId != null) {
          final preselected = _employees.firstWhere(
            (e) => e.id == widget.preselectedUserId,
            orElse: () => _EmployeeModel(id: '', firstName: '', lastName: ''),
          );
          if (preselected.id.isNotEmpty) {
            _selectedEmployee = preselected;
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading employees: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل في تحميل الموظفين: $e'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loadingEmployees = false);
      }
    }
  }

  void _filterEmployees(String query) {
    setState(() {
      _searchQuery = query.toLowerCase();
      if (_searchQuery.isEmpty) {
        _filteredEmployees = List.from(_employees);
      } else {
        _filteredEmployees = _employees.where((emp) {
          return emp.fullName.toLowerCase().contains(_searchQuery) ||
                 (emp.employeeCode?.toLowerCase().contains(_searchQuery) ?? false) ||
                 (emp.email?.toLowerCase().contains(_searchQuery) ?? false);
        }).toList();
      }
    });
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _lastWorkingDay,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _lastWorkingDay = picked);
    }
  }

  void _calculate() {
    if (!_formKey.currentState!.validate()) return;
    
    if (_selectedEmployee == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى اختيار الموظف'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Validate UUID format
    if (!_isValidUUID(_selectedEmployee!.id)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('معرف الموظف غير صالح'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    context.read<EosBloc>().add(CalculateEos(
      userId: _selectedEmployee!.id,
      reason: _selectedReason,
      lastWorkingDay: _lastWorkingDay,
      overrideBaseSalary: _baseSalaryController.text.isNotEmpty 
          ? double.tryParse(_baseSalaryController.text) 
          : null,
      overrideRemainingLeaveDays: _leaveDaysController.text.isNotEmpty 
          ? int.tryParse(_leaveDaysController.text) 
          : null,
    ));
  }

  Future<void> _confirmTermination(EosBreakdownEntity breakdown) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد إنهاء الخدمات'),
        content: Text(
          'هل أنت متأكد من إنهاء خدمات ${breakdown.employeeName}؟\n\n'
          'سيتم إنشاء طلب تسوية نهاية الخدمة وسيحتاج للموافقة.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('تأكيد الإنهاء'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      context.read<EosBloc>().add(TerminateEmployee(
        userId: _selectedEmployee!.id,
        reason: _selectedReason,
        lastWorkingDay: _lastWorkingDay,
        overrideBaseSalary: _baseSalaryController.text.isNotEmpty 
            ? double.tryParse(_baseSalaryController.text) 
            : null,
        overrideRemainingLeaveDays: _leaveDaysController.text.isNotEmpty 
            ? int.tryParse(_leaveDaysController.text) 
            : null,
        notes: _notesController.text.isNotEmpty ? _notesController.text : null,
      ));
    }
  }

  void _showEmployeePicker() {
    _searchController.clear();
    _filterEmployees('');
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return DraggableScrollableSheet(
            initialChildSize: 0.7,
            minChildSize: 0.5,
            maxChildSize: 0.9,
            expand: false,
            builder: (context, scrollController) {
              return Column(
                children: [
                  // Handle bar
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 12),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  
                  // Title
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        const Icon(Icons.person_search, size: 24),
                        const SizedBox(width: 8),
                        const Text(
                          'اختر الموظف',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const Spacer(),
                        Text(
                          '${_filteredEmployees.length} موظف',
                          style: TextStyle(color: Colors.grey[600], fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Search field
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'ابحث بالاسم أو الكود أو البريد...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  _filterEmployees('');
                                  setModalState(() {});
                                },
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      onChanged: (v) {
                        _filterEmployees(v);
                        setModalState(() {});
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  
                  // Employee list
                  Expanded(
                    child: _filteredEmployees.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.person_off, size: 48, color: Colors.grey[400]),
                                const SizedBox(height: 12),
                                Text(
                                  _searchQuery.isNotEmpty 
                                      ? 'لا توجد نتائج للبحث'
                                      : 'لا يوجد موظفين',
                                  style: TextStyle(color: Colors.grey[600]),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            controller: scrollController,
                            itemCount: _filteredEmployees.length,
                            itemBuilder: (context, index) {
                              final emp = _filteredEmployees[index];
                              final isSelected = _selectedEmployee?.id == emp.id;
                              
                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: isSelected 
                                      ? Theme.of(context).primaryColor 
                                      : Colors.grey[200],
                                  child: Text(
                                    emp.firstName.isNotEmpty ? emp.firstName[0].toUpperCase() : '?',
                                    style: TextStyle(
                                      color: isSelected ? Colors.white : Colors.grey[700],
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  emp.fullName,
                                  style: TextStyle(
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                  ),
                                ),
                                subtitle: Text(
                                  emp.employeeCode ?? emp.email ?? '',
                                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                ),
                                trailing: isSelected
                                    ? Icon(Icons.check_circle, color: Theme.of(context).primaryColor)
                                    : null,
                                onTap: () {
                                  setState(() => _selectedEmployee = emp);
                                  Navigator.pop(context);
                                },
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('yyyy/MM/dd', 'ar');

    return Scaffold(
      backgroundColor: AppTheme.primaryColor,
      appBar: AppBar(
        title: const Text('حساب نهاية الخدمة'),
        actions: [
          if (_loadingEmployees)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
        ],
      ),
      body: BlocConsumer<EosBloc, EosState>(
        listener: (context, state) {
          if (state is EmployeeTerminated) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('تم إنشاء طلب إنهاء الخدمات بنجاح'),
                backgroundColor: Colors.green,
              ),
            );
            context.pop(true);
          } else if (state is EosError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          final isLoading = state is EosLoading;
          final breakdown = state is EosCalculated ? state.breakdown : null;
          final error = state is EosError ? state.message : null;

          return PremiumFadeView(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Employee Picker
                  const Text(
                    'الموظف *',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: _loadingEmployees ? null : _showEmployeePicker,
                    borderRadius: BorderRadius.circular(12),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.person),
                        suffixIcon: _loadingEmployees
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              )
                            : const Icon(Icons.arrow_drop_down),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        errorText: _selectedEmployee == null && state is EosError 
                            ? 'يرجى اختيار الموظف' 
                            : null,
                      ),
                      child: _selectedEmployee != null
                          ? Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _selectedEmployee!.fullName,
                                        style: const TextStyle(fontWeight: FontWeight.w500),
                                      ),
                                      if (_selectedEmployee!.employeeCode != null)
                                        Text(
                                          'كود: ${_selectedEmployee!.employeeCode}',
                                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                        ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.clear, size: 18),
                                  onPressed: () => setState(() => _selectedEmployee = null),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                              ],
                            )
                          : Text(
                              _loadingEmployees ? 'جاري التحميل...' : 'اختر الموظف...',
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Reason Dropdown
                  DropdownButtonFormField<EosReason>(
                    value: _selectedReason,
                    decoration: InputDecoration(
                      labelText: 'سبب إنهاء الخدمة',
                      prefixIcon: const Icon(Icons.logout),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: EosReason.values.map((r) => DropdownMenuItem(
                      value: r,
                      child: Text(r.arabicName),
                    )).toList(),
                    onChanged: (v) => setState(() => _selectedReason = v!),
                  ),
                  const SizedBox(height: 16),

                  // Last Working Day
                  InkWell(
                    onTap: _selectDate,
                    borderRadius: BorderRadius.circular(12),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'آخر يوم عمل',
                        prefixIcon: const Icon(Icons.calendar_today),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(dateFormat.format(_lastWorkingDay)),
                          const Icon(Icons.arrow_drop_down),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Optional Overrides
                  ExpansionTile(
                    title: const Text('إعدادات متقدمة (اختياري)'),
                    tilePadding: EdgeInsets.zero,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _baseSalaryController,
                              decoration: InputDecoration(
                                labelText: 'تجاوز الراتب الأساسي',
                                hintText: 'اتركه فارغاً لاستخدام الراتب المسجل',
                                prefixIcon: const Icon(Icons.attach_money),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              keyboardType: TextInputType.number,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _leaveDaysController,
                              decoration: InputDecoration(
                                labelText: 'تجاوز أيام الإجازة المتبقية',
                                hintText: 'اتركه فارغاً للحساب التلقائي',
                                prefixIcon: const Icon(Icons.beach_access),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              keyboardType: TextInputType.number,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _notesController,
                              decoration: InputDecoration(
                                labelText: 'ملاحظات',
                                prefixIcon: const Icon(Icons.note),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              maxLines: 2,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Calculate Button
                  ElevatedButton.icon(
                    onPressed: isLoading || _loadingEmployees ? null : _calculate,
                    icon: isLoading 
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.calculate),
                    label: const Text('حساب المكافأة'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),

                  // Error Message
                  if (error != null && breakdown == null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline, color: Theme.of(context).colorScheme.error),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              error,
                              style: TextStyle(color: Theme.of(context).colorScheme.error),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Breakdown Results
                  if (breakdown != null) ...[
                    const SizedBox(height: 24),
                    _EosBreakdownCard(
                      breakdown: breakdown,
                      onConfirm: () => _confirmTermination(breakdown),
                      isLoading: isLoading,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
}

class _EosBreakdownCard extends StatelessWidget {
  final EosBreakdownEntity breakdown;
  final VoidCallback onConfirm;
  final bool isLoading;

  const _EosBreakdownCard({
    required this.breakdown,
    required this.onConfirm,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currencyFormat = NumberFormat.currency(locale: 'ar_SA', symbol: 'ر.س ');

    return OfficialCard(
      showChampagneAccent: true,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header with Authority
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.account_balance_wallet_rounded, size: 28, color: AppTheme.accentColor),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'كشف تسوية مستحقات الموظف',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    Text(
                      breakdown.employeeName,
                      style: const TextStyle(color: AppTheme.textSecondaryLight, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const DashedDivider(color: AppTheme.primaryColor),
          const SizedBox(height: 24),

          // Detailed Breakdown Sections
          _SectionTitle(title: 'بيانات الخدمة والراتب'),
          _InfoRow(label: 'مدة الخدمة الكلية', value: breakdown.serviceDurationFormatted),
          _InfoRow(label: 'سبب الإنهاء القانوني', value: breakdown.reason.arabicName),
          _InfoRow(label: 'الراتب الأساسي المعتمد', value: currencyFormat.format(breakdown.baseSalary)),
          const SizedBox(height: 16),

          _SectionTitle(title: 'تفاصيل المكافأة المستحقة'),
          _InfoRow(label: 'مكافأة الـ 5 سنوات الأولى', value: currencyFormat.format(breakdown.eosForFirst5Years)),
          _InfoRow(label: 'مكافأة المدة المتبقية', value: currencyFormat.format(breakdown.eosForRemaining)),
          const DashedDivider(),
          const SizedBox(height: 8),
          _InfoRow(
            label: 'إجمالي مكافأة نهاية الخدمة',
            value: currencyFormat.format(breakdown.totalEos),
            isBold: true,
          ),
          if (breakdown.eosAdjustmentFactor < 1.0)
            _InfoRow(
              label: 'نسبة الاستحقاق النظامية',
              value: '${(breakdown.eosAdjustmentFactor * 100).toStringAsFixed(0)}% (${breakdown.adjustmentReasonText})',
              valueColor: AppTheme.warningColor,
            ),
          const SizedBox(height: 16),

          _SectionTitle(title: 'المستحقات الإضافية والخصومات'),
          _InfoRow(
            label: 'تعويض رصيد الإجازات (${breakdown.remainingLeaveDays} يوم)',
            value: currencyFormat.format(breakdown.leavePayout),
            valueColor: AppTheme.successColor,
          ),
          if (breakdown.totalDeductions > 0)
            _InfoRow(
              label: 'إجمالي الخصومات والالتزامات',
              value: '- ${currencyFormat.format(breakdown.totalDeductions)}',
              valueColor: AppTheme.errorColor,
            ),
          const SizedBox(height: 24),

          // Finial Net Calculation Highlight
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.backgroundLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.1)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'صافي مبلغ التسوية',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.primaryColor),
                ),
                AnimatedCounter(
                  value: breakdown.netSettlement,
                  suffix: ' ر.س',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 24,
                    color: breakdown.netSettlement >= 0 ? AppTheme.successColor : AppTheme.errorColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // Official Action Button
          ElevatedButton.icon(
            onPressed: isLoading ? null : onConfirm,
            icon: isLoading 
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.domain_verification_rounded),
            label: const Text('تأكيد واعتماد التسوية'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 18),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Colors.grey[600],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  const _InfoRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: isBold ? const TextStyle(fontWeight: FontWeight.w600) : null),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
