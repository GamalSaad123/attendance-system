import '../datasources/bank_accounts_remote_datasource.dart';
import '../../domain/entities/bank_account_entity.dart';
import '../../domain/repositories/bank_accounts_repository.dart';

/// Implementation of BankAccountsRepository
class BankAccountsRepositoryImpl implements BankAccountsRepository {
  final BankAccountsRemoteDataSource _remoteDataSource;

  BankAccountsRepositoryImpl(this._remoteDataSource);

  @override
  Future<List<BankAccountEntity>> getMyBankAccounts() async {
    return await _remoteDataSource.getMyBankAccounts();
  }

  @override
  Future<void> setPrimary(String accountId) async {
    return await _remoteDataSource.setPrimary(accountId);
  }

  @override
  Future<void> deleteBankAccount(String accountId) async {
    return await _remoteDataSource.deleteBankAccount(accountId);
  }
}
