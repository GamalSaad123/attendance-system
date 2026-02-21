import '../../domain/entities/bank_account_entity.dart';

/// Abstract repository for bank accounts
abstract class BankAccountsRepository {
  /// Get all bank accounts for current user
  Future<List<BankAccountEntity>> getMyBankAccounts();

  /// Set a bank account as primary
  Future<void> setPrimary(String accountId);

  /// Delete a bank account
  Future<void> deleteBankAccount(String accountId);
}
