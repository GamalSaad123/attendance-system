import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/bank_account_entity.dart';
import '../../domain/repositories/bank_accounts_repository.dart';

// Events
abstract class BankAccountsEvent extends Equatable {
  const BankAccountsEvent();

  @override
  List<Object?> get props => [];
}

class LoadBankAccounts extends BankAccountsEvent {
  const LoadBankAccounts();
}

class RefreshBankAccounts extends BankAccountsEvent {
  const RefreshBankAccounts();
}

class SetPrimaryBankAccount extends BankAccountsEvent {
  final String accountId;
  const SetPrimaryBankAccount(this.accountId);

  @override
  List<Object?> get props => [accountId];
}

class DeleteBankAccount extends BankAccountsEvent {
  final String accountId;
  const DeleteBankAccount(this.accountId);

  @override
  List<Object?> get props => [accountId];
}

// States
abstract class BankAccountsState extends Equatable {
  const BankAccountsState();

  @override
  List<Object?> get props => [];
}

class BankAccountsInitial extends BankAccountsState {
  const BankAccountsInitial();
}

class BankAccountsLoading extends BankAccountsState {
  const BankAccountsLoading();
}

class BankAccountsLoaded extends BankAccountsState {
  final List<BankAccountEntity> accounts;

  const BankAccountsLoaded(this.accounts);

  @override
  List<Object?> get props => [accounts];
}

class BankAccountsError extends BankAccountsState {
  final String message;

  const BankAccountsError(this.message);

  @override
  List<Object?> get props => [message];
}

class BankAccountActionSuccess extends BankAccountsState {
  final String message;
  final List<BankAccountEntity> accounts;

  const BankAccountActionSuccess(this.message, this.accounts);

  @override
  List<Object?> get props => [message, accounts];
}

// Bloc
class BankAccountsBloc extends Bloc<BankAccountsEvent, BankAccountsState> {
  final BankAccountsRepository _repository;

  BankAccountsBloc(this._repository) : super(const BankAccountsInitial()) {
    on<LoadBankAccounts>(_onLoadBankAccounts);
    on<RefreshBankAccounts>(_onRefreshBankAccounts);
    on<SetPrimaryBankAccount>(_onSetPrimaryBankAccount);
    on<DeleteBankAccount>(_onDeleteBankAccount);
  }

  Future<void> _onLoadBankAccounts(
    LoadBankAccounts event,
    Emitter<BankAccountsState> emit,
  ) async {
    emit(const BankAccountsLoading());
    try {
      final accounts = await _repository.getMyBankAccounts();
      emit(BankAccountsLoaded(accounts));
    } catch (e) {
      emit(BankAccountsError('فشل في تحميل الحسابات البنكية: ${e.toString().replaceAll('Exception: ', '')}'));
    }
  }

  Future<void> _onRefreshBankAccounts(
    RefreshBankAccounts event,
    Emitter<BankAccountsState> emit,
  ) async {
    try {
      final accounts = await _repository.getMyBankAccounts();
      emit(BankAccountsLoaded(accounts));
    } catch (e) {
      emit(BankAccountsError('فشل في تحميل الحسابات البنكية: ${e.toString().replaceAll('Exception: ', '')}'));
    }
  }

  Future<void> _onSetPrimaryBankAccount(
    SetPrimaryBankAccount event,
    Emitter<BankAccountsState> emit,
  ) async {
    emit(const BankAccountsLoading());
    try {
      await _repository.setPrimary(event.accountId);
      final accounts = await _repository.getMyBankAccounts();
      emit(BankAccountActionSuccess('تم تعيين الحساب كرئيسي بنجاح', accounts));
    } catch (e) {
      emit(BankAccountsError('فشل في تعيين الحساب كرئيسي: ${e.toString().replaceAll('Exception: ', '')}'));
    }
  }

  Future<void> _onDeleteBankAccount(
    DeleteBankAccount event,
    Emitter<BankAccountsState> emit,
  ) async {
    emit(const BankAccountsLoading());
    try {
      await _repository.deleteBankAccount(event.accountId);
      final accounts = await _repository.getMyBankAccounts();
      emit(BankAccountActionSuccess('تم حذف الحساب بنجاح', accounts));
    } catch (e) {
      emit(BankAccountsError('فشل في حذف الحساب: ${e.toString().replaceAll('Exception: ', '')}'));
    }
  }
}
