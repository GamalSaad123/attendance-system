import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/widgets/premium_widgets.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/bank_accounts_bloc.dart';
import '../../domain/entities/bank_account_entity.dart';

class MyBankAccountsPage extends StatelessWidget {
  const MyBankAccountsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<BankAccountsBloc>()..add(const LoadBankAccounts()),
      child: const _MyBankAccountsView(),
    );
  }
}

class _MyBankAccountsView extends StatelessWidget {
  const _MyBankAccountsView();

  Color _getBankColor(String? bankName) {
    if (bankName == null) return AppTheme.primaryColor;
    final name = bankName.toLowerCase();
    if (name.contains('الراجحي')) return const Color(0xFF004D40);
    if (name.contains('الأهلي')) return const Color(0xFF1A237E);
    if (name.contains('الرياض')) return const Color(0xFF5D4037);
    if (name.contains('سامبا') || name.contains('snb')) return const Color(0xFF00695C);
    if (name.contains('البلاد')) return const Color(0xFF283593);
    if (name.contains('الإنماء')) return const Color(0xFF1565C0);
    if (name.contains('الجزيرة')) return const Color(0xFF6A1B9A);
    return AppTheme.primaryColor;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryColor,
      appBar: AppBar(
        title: const Text('حساباتي البنكية'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<BankAccountsBloc>().add(const RefreshBankAccounts());
            },
          ),
        ],
      ),
      body: PremiumFadeView(
        child: BlocBuilder<BankAccountsBloc, BankAccountsState>(
          builder: (context, state) {
            if (state is BankAccountsLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is BankAccountsError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                    const SizedBox(height: 16),
                    Text(state.message, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () {
                        context.read<BankAccountsBloc>().add(const LoadBankAccounts());
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              );
            }

            if (state is BankAccountsLoaded) {
              if (state.accounts.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.account_balance_wallet_outlined, size: 80, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text(
                        'لا توجد حسابات بنكية مسجلة',
                        style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'تواصل مع قسم الموارد البشرية لإضافة حساب',
                        style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () async {
                  context.read<BankAccountsBloc>().add(const RefreshBankAccounts());
                },
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.accounts.length,
                  itemBuilder: (context, index) {
                    final account = state.accounts[index];
                    return _buildAccountCard(context, account);
                  },
                ),
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  Widget _buildAccountCard(BuildContext context, BankAccountEntity account) {
    final bankColor = _getBankColor(account.bankName);

    return OfficialCard(
      showChampagneAccent: account.isPrimary,
      padding: EdgeInsets.zero,
      backgroundColor: Colors.white,
      child: Column(
        children: [
          // Header with bank color
          Container(
            decoration: BoxDecoration(
              color: bankColor.withValues(alpha: 0.1),
              borderRadius: const BorderRadiusDirectional.only(
                topStart: Radius.circular(16),
                topEnd: Radius.circular(16),
              ),
            ),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: bankColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.account_balance, color: bankColor, size: 28),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        account.bankName,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: bankColor,
                        ),
                      ),
                      Text(
                        account.accountHolderName,
                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                      ),
                    ],
                  ),
                ),
                if (account.isPrimary)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: bankColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.star, size: 14, color: Colors.white),
                        SizedBox(width: 4),
                        Text(
                          'رئيسي',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          // Account details
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildDetailRow(
                  'رقم الحساب (IBAN)',
                  account.maskedIban, // Using masked IBAN for privacy
                  icon: Icons.numbers,
                ),
                const Divider(height: 20),
                _buildDetailRow(
                  'رقم الحساب',
                  account.accountNumber ?? '-',
                  icon: Icons.credit_card,
                ),
                const SizedBox(height: 12),
                // Status badges
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: account.isVerified
                              ? Colors.green.shade50
                              : Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              account.isVerified ? Icons.verified : Icons.pending,
                              size: 16,
                              color: account.isVerified ? Colors.green : Colors.orange,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              account.isVerified ? 'موثق' : 'بانتظار التوثيق',
                              style: TextStyle(
                                color: account.isVerified ? Colors.green : Colors.orange,
                                fontWeight: FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {IconData? icon}) {
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: Colors.grey[600]),
          const SizedBox(width: 8),
        ],
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w500),
          textDirection: TextDirection.ltr,
        ),
      ],
    );
  }
}
