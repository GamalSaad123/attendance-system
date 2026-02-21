import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/location_tracking_bloc.dart';

class LocationTrackingPage extends StatefulWidget {
  const LocationTrackingPage({super.key});
  @override
  State<LocationTrackingPage> createState() => _LocationTrackingPageState();
}

class _LocationTrackingPageState extends State<LocationTrackingPage> {
  @override
  void initState() { super.initState(); context.read<LocationTrackingBloc>().add(LoadMyLocation()); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تتبع الموقع'), centerTitle: true),
      body: BlocBuilder<LocationTrackingBloc, LocationTrackingState>(
        builder: (context, state) {
          if (state is LocationTrackingLoading) return const Center(child: CircularProgressIndicator());
          if (state is LocationTrackingError) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red.shade300), const SizedBox(height: 16),
            Text(state.message, textAlign: TextAlign.center), const SizedBox(height: 16),
            ElevatedButton(onPressed: () => context.read<LocationTrackingBloc>().add(LoadMyLocation()), child: const Text('إعادة المحاولة')),
          ]));
          if (state is LocationLoaded) {
            return RefreshIndicator(
              onRefresh: () async => context.read<LocationTrackingBloc>().add(LoadMyLocation()),
              child: ListView(padding: const EdgeInsets.all(16), children: [
                if (state.location != null) _buildLocationCard(state.location!),
                const SizedBox(height: 16),
                Text('أحداث الخروج من النطاق', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                if (state.exitEvents.isEmpty)
                  Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(padding: const EdgeInsets.all(24), child: Center(child: Column(children: [
                      Icon(Icons.check_circle_outline, size: 48, color: Colors.green.shade300), const SizedBox(height: 8),
                      Text('لا توجد أحداث خروج اليوم', style: TextStyle(color: Colors.grey.shade600)),
                    ]))))
                else ...state.exitEvents.map((e) => _buildExitCard(e)),
              ]),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildLocationCard(Map<String, dynamic> loc) {
    final isInside = loc['isInsideGeofence'] == true;
    final distance = (loc['distanceFromBranch'] ?? 0).toDouble();
    return Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
        Icon(isInside ? Icons.location_on : Icons.location_off, size: 48, color: isInside ? Colors.green : Colors.red),
        const SizedBox(height: 8),
        Text(isInside ? 'داخل نطاق الفرع' : 'خارج نطاق الفرع', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isInside ? Colors.green : Colors.red)),
        const SizedBox(height: 4),
        Text('المسافة: ${distance.toStringAsFixed(0)} متر', style: TextStyle(color: Colors.grey.shade600)),
      ])),
    );
  }

  Widget _buildExitCard(dynamic event) {
    final exitTime = event['exitTime'] ?? '';
    final returnTime = event['returnTime'];
    final distance = (event['distanceFromBranch'] ?? 0).toDouble();
    final duration = event['durationMinutes'];
    return Card(margin: const EdgeInsets.only(bottom: 8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: Colors.red.shade100, child: Icon(Icons.exit_to_app, color: Colors.red.shade700)),
        title: Text('خروج: ${_fmtTime(exitTime)}${returnTime != null ? ' ← عودة: ${_fmtTime(returnTime)}' : ' (لم يعد بعد)'}'),
        subtitle: Text('${distance.toStringAsFixed(0)} متر${duration != null ? ' | $duration دقيقة' : ''}'),
      ),
    );
  }

  String _fmtTime(String d) { try { return DateFormat('HH:mm').format(DateTime.parse(d)); } catch (_) { return d; } }
}
