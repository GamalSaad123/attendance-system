import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../attendance/presentation/bloc/attendance_bloc.dart';
import '../../../notifications/presentation/bloc/notifications_bloc.dart';
import '../widgets/check_in_out_card.dart';
import '../widgets/quick_stats_card.dart';
import '../widgets/today_status_card.dart';
import '../widgets/letter_request_card.dart';
import '../widgets/announcements_widget.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    _loadData();
    _setupNotificationListeners();
  }

  void _setupNotificationListeners() {
    // Listen for foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('📬 Foreground notification: ${message.notification?.title}');
      
      // Refresh notifications when a new one arrives
      context.read<NotificationsBloc>().add(GetNotificationsEvent());
      
      // Check for task deep link
      final taskId = message.data['taskId'];
      
      // Show a snackbar or update UI
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message.notification?.title ?? 'إشعار جديد'),
            action: SnackBarAction(
              label: 'عرض',
              onPressed: () {
                // Navigate to task if taskId exists, otherwise to notifications
                if (taskId != null && taskId.isNotEmpty) {
                  context.push('/my-tasks/$taskId');
                } else {
                  context.go('/notifications');
                }
              },
            ),
          ),
        );
      }
    });

    // Listen for background messages (when app is opened from notification)
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('📬 Background notification opened: ${message.notification?.title}');
      
      // Check for task deep link
      final taskId = message.data['taskId'];
      
      if (mounted) {
        // Navigate to task if taskId exists, otherwise to notifications
        if (taskId != null && taskId.isNotEmpty) {
          context.push('/my-tasks/$taskId');
        } else {
          context.go('/notifications');
        }
      }
    });
  }

  void _loadData() {
    context.read<AttendanceBloc>().add(GetTodayAttendanceEvent());
    context.read<AttendanceBloc>().add(GetMonthlyStatsEvent(
      year: DateTime.now().year,
      month: DateTime.now().month,
    ));
    context.read<NotificationsBloc>().add(GetNotificationsEvent());
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      body: Container(
        color: isDark ? const Color(0xFF000000) : const Color(0xFFF2F2F7),
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: () async {
              _loadData();
            },
            color: AppTheme.primaryColor,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    // Modern Header with User Info
                    _buildModernHeader(context, isDark),
                    const SizedBox(height: 24),
                    // Date & Time Banner
                    _buildDateTimeBanner(isDark),
                    const SizedBox(height: 20),
                    // Status Cards
                    const TodayStatusCard(),
                    const SizedBox(height: 16),
                    const CheckInOutCard(),
                    const SizedBox(height: 20),
                    // Stats Section
                    _buildSectionTitle('📊 إحصائيات الشهر', isDark),
                    const SizedBox(height: 12),
                    const QuickStatsCard(),
                    const SizedBox(height: 20),
                    // Announcements Section
                    const AnnouncementsWidget(),
                    const SizedBox(height: 20),
                    // Recent Letters
                    const LetterRequestCard(),
                    const SizedBox(height: 20),
                    // Quick Actions Section
                    _buildSectionTitle('⚡ إجراءات سريعة', isDark),
                    const SizedBox(height: 12),
                    const _QuickActionsCard(),
                    const SizedBox(height: 100), // Space for bottom nav
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModernHeader(BuildContext context, bool isDark) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        String name = 'المستخدم';
        String jobTitle = '';

        if (state is AuthAuthenticated) {
          name = state.user.firstName;
          jobTitle = state.user.jobTitle ?? '';
        }

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [const Color(0xFF2C2C3A), const Color(0xFF1C1C2E)]
                  : [const Color(0xFF4A90D9), const Color(0xFF357ABD)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: isDark ? Colors.black38 : const Color(0xFF4A90D9).withValues(alpha: 0.35),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              // Avatar with gradient ring
              Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Colors.white.withValues(alpha: 0.8), Colors.white.withValues(alpha: 0.3)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.white.withValues(alpha: 0.15),
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : 'U',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              // Name and Job
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'أهلاً $name 👋',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                      ),
                    ),
                    if (jobTitle.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        jobTitle,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.75),
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              // Notification Button
              _buildNotificationButton(context),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNotificationButton(BuildContext context) {
    return BlocBuilder<NotificationsBloc, NotificationsState>(
      builder: (context, notifState) {
        int unreadCount = 0;
        if (notifState is NotificationsLoaded) {
          unreadCount = notifState.unreadCount;
        }
        
        return GestureDetector(
          onTap: () => context.go('/notifications'),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text(unreadCount > 9 ? '9+' : unreadCount.toString()),
              backgroundColor: Colors.red,
              child: const Icon(
                Icons.notifications_outlined,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDateTimeBanner(bool isDark) {
    return _LiveDateTimeBanner(isDark: isDark);
  }

  Widget _buildSectionTitle(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: isDark ? Colors.white : AppTheme.textPrimaryLight,
        ),
      ),
    );
  }
}

class _QuickActionsCard extends StatelessWidget {
  const _QuickActionsCard();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        // تحديد صلاحيات المستخدم
        bool isManager = false;
        bool isAdmin = false;
        bool isHR = false;
        
        if (authState is AuthAuthenticated) {
          isAdmin = authState.user.role == 'ADMIN';
          isHR = authState.user.role == 'HR' || isAdmin;
          isManager = authState.user.role == 'MANAGER' || isAdmin;
        }
        
        return Column(
          children: [
            // ========== الطلبات ==========
            _CategoryCard(
              title: 'الطلبات',
              icon: Icons.assignment,
              color: Colors.blue,
              children: [
                _QuickActionButton(
                  icon: Icons.beach_access,
                  label: 'إجازة',
                  color: Colors.blue,
                  onTap: () => context.push('/leaves/new'),
                ),
                _QuickActionButton(
                  icon: Icons.description,
                  label: 'خطاب',
                  color: Colors.green,
                  onTap: () => context.push('/letters/new'),
                ),
                _QuickActionButton(
                  icon: Icons.account_balance_wallet,
                  label: 'سلفة',
                  color: Colors.orange,
                  onTap: () => context.push('/advances/new'),
                ),
                _QuickActionButton(
                  icon: Icons.trending_up,
                  label: 'زيادة',
                  color: Colors.purple,
                  onTap: () => context.push('/raises/new'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // ========== العمل والأداء ==========
            _CategoryCard(
              title: 'العمل والأداء',
              icon: Icons.work,
              color: Colors.indigo,
              children: [
                _QuickActionButton(
                  icon: Icons.task_alt,
                  label: 'مهامي',
                  color: Colors.indigo,
                  onTap: () => context.go('/my-tasks'),
                ),
                _QuickActionButton(
                  icon: Icons.receipt_long,
                  label: 'رواتبي',
                  color: Colors.teal,
                  onTap: () => context.go('/my-payslips'),
                ),
                _QuickActionButton(
                  icon: Icons.forum,
                  label: 'التواصل',
                  color: Colors.pink,
                  onTap: () => context.go('/social-feed'),
                ),
                _QuickActionButton(
                  icon: Icons.flag,
                  label: 'أهدافي',
                  color: Colors.green,
                  onTap: () => context.go('/my-goals'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // ========== المالية والعقود ==========
            _CategoryCard(
              title: 'المالية والعقود',
              icon: Icons.account_balance,
              color: Colors.teal,
              children: [
                _QuickActionButton(
                  icon: Icons.account_balance,
                  label: 'حساباتي',
                  color: Colors.teal,
                  onTap: () => context.go('/my-bank-accounts'),
                ),
                _QuickActionButton(
                  icon: Icons.money_off,
                  label: 'ديوني',
                  color: Colors.orange,
                  onTap: () => context.go('/my-debts'),
                ),
                _QuickActionButton(
                  icon: Icons.description,
                  label: 'عقودي',
                  color: Colors.blue,
                  onTap: () => context.go('/my-contracts'),
                ),
                _QuickActionButton(
                  icon: Icons.star,
                  label: 'التقدير',
                  color: Colors.amber,
                  onTap: () => context.go('/recognition'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // ========== الإدارة والأصول ==========
            // ✅ يظهر للجميع لكن الأزرار تختلف حسب الصلاحية
            _CategoryCard(
              title: isManager ? 'الإدارة والأصول' : 'الأصول والجزاءات',
              icon: isManager ? Icons.admin_panel_settings : Icons.inventory_2,
              color: Colors.brown,
              children: [
                // ✅ العهد - يظهر للجميع
                _QuickActionButton(
                  icon: Icons.inventory_2,
                  label: 'العهد',
                  color: Colors.brown,
                  onTap: () => context.go('/my-custody'),
                ),
                
                // ✅ الجزاءات - يظهر للجميع (المحتوى يختلف حسب الدور في صفحة الجزاءات)
                _QuickActionButton(
                  icon: Icons.gavel,
                  label: 'الجزاءات',
                  color: Colors.redAccent,
                  onTap: () => context.go('/disciplinary'),
                ),
                
                // ⛔ طلبات معلقة - للمدراء فقط
                if (isManager)
                  _QuickActionButton(
                    icon: Icons.pending_actions,
                    label: 'طلبات معلقة',
                    color: Colors.red,
                    onTap: () => context.go('/pending'),
                  ),
                
                // ⛔ تقرير شهري - للمدراء فقط
                if (isManager)
                  _QuickActionButton(
                    icon: Icons.bar_chart,
                    label: 'تقرير شهري',
                    color: Colors.teal,
                    onTap: () => context.go('/monthly-report'),
                  ),
                
                // ⛔ نهاية الخدمة - للـ HR والأدمن فقط
                if (isHR)
                  _QuickActionButton(
                    icon: Icons.exit_to_app,
                    label: 'نهاية الخدمة',
                    color: Colors.deepOrange,
                    onTap: () => context.go('/eos'),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // ========== الحضور والإجازات ==========
            _CategoryCard(
              title: 'الحضور والإجازات',
              icon: Icons.schedule,
              color: Colors.cyan,
              children: [
                _QuickActionButton(
                  icon: Icons.error_outline,
                  label: 'الأعذار',
                  color: Colors.cyan,
                  onTap: () => context.go('/excuses'),
                ),
                _QuickActionButton(
                  icon: Icons.celebration,
                  label: 'الإجازات',
                  color: Colors.pink,
                  onTap: () => context.go('/holidays'),
                ),
                _QuickActionButton(
                  icon: Icons.access_time,
                  label: 'جداول الدوام',
                  color: Colors.indigo,
                  onTap: () => context.go('/timesheets'),
                ),
                _QuickActionButton(
                  icon: Icons.location_on,
                  label: 'تتبع الموقع',
                  color: Colors.red,
                  onTap: () => context.go('/location-tracking'),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ========== المالية المتقدمة ==========
            _CategoryCard(
              title: 'المالية المتقدمة',
              icon: Icons.monetization_on,
              color: Colors.green,
              children: [
                _QuickActionButton(
                  icon: Icons.payment,
                  label: 'أقساط السلف',
                  color: Colors.orange,
                  onTap: () => context.go('/loan-payments'),
                ),
                _QuickActionButton(
                  icon: Icons.update,
                  label: 'بأثر رجعي',
                  color: Colors.deepPurple,
                  onTap: () => context.go('/retro-pay'),
                ),
                _QuickActionButton(
                  icon: Icons.receipt,
                  label: 'مصروفات',
                  color: Colors.teal,
                  onTap: () => context.go('/expense-claims'),
                ),
                _QuickActionButton(
                  icon: Icons.trending_up,
                  label: 'عمولات',
                  color: Colors.green,
                  onTap: () => context.go('/sales-commission'),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ========== الأداء والذكاء الاصطناعي ==========
            _CategoryCard(
              title: 'الأداء والذكاء الاصطناعي',
              icon: Icons.psychology,
              color: Colors.deepPurple,
              children: [
                _QuickActionButton(
                  icon: Icons.insights,
                  label: 'مؤشرات KPI',
                  color: Colors.blue,
                  onTap: () => context.go('/kpi'),
                ),
                _QuickActionButton(
                  icon: Icons.smart_toy,
                  label: 'المساعد الذكي',
                  color: Colors.deepPurple,
                  onTap: () => context.go('/ai-chat'),
                ),
                _QuickActionButton(
                  icon: Icons.auto_graph,
                  label: 'تحليل تنبؤي',
                  color: Colors.amber,
                  onTap: () => context.go('/ai-predictive'),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ========== الحوكمة وسير العمل ==========
            // ✅ سير العمل والسياسات تظهر للجميع (المهام المنوطة بالموظف)
            // ⛔ سجل التدقيق وتدقيق العهد والتقارير - HR/Admin فقط
            _CategoryCard(
              title: 'الحوكمة وسير العمل',
              icon: Icons.account_tree,
              color: Colors.blueGrey,
              children: [
                _QuickActionButton(
                  icon: Icons.account_tree,
                  label: 'سير العمل',
                  color: Colors.orange,
                  onTap: () => context.go('/workflows'),
                ),
                _QuickActionButton(
                  icon: Icons.policy,
                  label: 'السياسات',
                  color: Colors.blueGrey,
                  onTap: () => context.go('/smart-policies'),
                ),
                if (isHR) ...[
                  _QuickActionButton(
                    icon: Icons.history,
                    label: 'سجل التدقيق',
                    color: Colors.brown,
                    onTap: () => context.go('/audit-logs'),
                  ),
                  _QuickActionButton(
                    icon: Icons.inventory,
                    label: 'تدقيق العهد',
                    color: Colors.deepOrange,
                    onTap: () => context.go('/custody-audit'),
                  ),
                ],
                if (isManager)
                  _QuickActionButton(
                    icon: Icons.assessment,
                    label: 'التقارير',
                    color: Colors.teal,
                    onTap: () => context.go('/reports'),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final List<_QuickActionButton> children;

  const _CategoryCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C1C1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black26 : Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Container(
                  width: 32, height: 32,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [color, color.withValues(alpha: 0.7)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: Colors.white, size: 17),
                ),
                const SizedBox(width: 10),
                Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: isDark ? Colors.white : const Color(0xFF1C1C1E), letterSpacing: -0.3)),
              ],
            ),
          ),
          Divider(height: 1, color: isDark ? Colors.white12 : const Color(0xFFF0F0F0)),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 12),
            child: Wrap(
              spacing: 2,
              runSpacing: 6,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: 72,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color, color.withValues(alpha: 0.75)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                color: isDark ? Colors.white70 : const Color(0xFF3C3C43),
                fontWeight: FontWeight.w500,
                fontSize: 11,
                letterSpacing: -0.2,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

/// Live clock banner that ticks every second
class _LiveDateTimeBanner extends StatefulWidget {
  final bool isDark;
  const _LiveDateTimeBanner({required this.isDark});

  @override
  State<_LiveDateTimeBanner> createState() => _LiveDateTimeBannerState();
}

class _LiveDateTimeBannerState extends State<_LiveDateTimeBanner> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('EEEE، d MMMM yyyy', 'ar');
    final timeFormat = DateFormat('hh:mm a', 'ar');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: widget.isDark ? Colors.white.withValues(alpha: 0.08) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: widget.isDark ? null : [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.calendar_today_rounded,
                  color: AppTheme.primaryColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                dateFormat.format(_now),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: widget.isDark ? Colors.white : AppTheme.textPrimaryLight,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              timeFormat.format(_now),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
