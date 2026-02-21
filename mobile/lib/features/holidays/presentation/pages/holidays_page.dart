import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/holidays_bloc.dart';

class HolidaysPage extends StatefulWidget {
  const HolidaysPage({super.key});

  @override
  State<HolidaysPage> createState() => _HolidaysPageState();
}

class _HolidaysPageState extends State<HolidaysPage> {
  int _selectedYear = DateTime.now().year;

  @override
  void initState() {
    super.initState();
    context.read<HolidaysBloc>().add(LoadHolidays(year: _selectedYear));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإجازات الرسمية'),
        centerTitle: true,
        actions: [
          PopupMenuButton<int>(
            icon: const Icon(Icons.calendar_today),
            onSelected: (year) {
              setState(() => _selectedYear = year);
              context.read<HolidaysBloc>().add(LoadHolidays(year: year));
            },
            itemBuilder: (_) => List.generate(5, (i) {
              final year = DateTime.now().year - 2 + i;
              return PopupMenuItem(value: year, child: Text('$year'));
            }),
          ),
        ],
      ),
      body: BlocBuilder<HolidaysBloc, HolidaysState>(
        builder: (context, state) {
          if (state is HolidaysLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is HolidaysError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 48, color: Colors.red.shade300),
                  const SizedBox(height: 16),
                  Text(state.message, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.read<HolidaysBloc>().add(LoadHolidays(year: _selectedYear)),
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            );
          }
          if (state is HolidaysLoaded) {
            if (state.holidays.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.event_busy, size: 64, color: Colors.grey.shade400),
                    const SizedBox(height: 16),
                    Text('لا توجد إجازات رسمية لسنة $_selectedYear', style: TextStyle(fontSize: 16, color: Colors.grey.shade600)),
                  ],
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: () async => context.read<HolidaysBloc>().add(LoadHolidays(year: _selectedYear)),
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: state.holidays.length,
                itemBuilder: (context, index) => _HolidayCard(holiday: state.holidays[index]),
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

class _HolidayCard extends StatelessWidget {
  final dynamic holiday;
  const _HolidayCard({required this.holiday});

  @override
  Widget build(BuildContext context) {
    final name = holiday['name'] ?? '';
    final nameEn = holiday['nameEn'] ?? '';
    final date = holiday['date'] ?? '';
    final isPaid = holiday['isPaid'] ?? true;
    final isRecurring = holiday['isRecurring'] ?? false;

    DateTime? parsedDate;
    try {
      parsedDate = DateTime.parse(date);
    } catch (_) {}

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (parsedDate != null) ...[
                    Text('${parsedDate.day}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                    Text(DateFormat('MMM').format(parsedDate), style: TextStyle(fontSize: 11, color: AppTheme.primaryColor)),
                  ] else
                    Icon(Icons.event, color: AppTheme.primaryColor),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  if (nameEn.isNotEmpty) Text(nameEn, style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (isPaid) _buildTag('مدفوعة', Colors.green),
                      if (isRecurring) _buildTag('سنوية', Colors.blue),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTag(String label, Color color) {
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}
