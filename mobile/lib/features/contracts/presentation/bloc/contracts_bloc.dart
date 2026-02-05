import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/contract_entity.dart';
import '../../domain/repositories/contracts_repository.dart';

// Events
abstract class ContractsEvent extends Equatable {
  const ContractsEvent();

  @override
  List<Object?> get props => [];
}

class LoadContracts extends ContractsEvent {
  const LoadContracts();
}

class RefreshContracts extends ContractsEvent {
  const RefreshContracts();
}

class SignContract extends ContractsEvent {
  final String contractId;
  final Map<String, dynamic> signatureData;

  const SignContract({required this.contractId, required this.signatureData});

  @override
  List<Object?> get props => [contractId, signatureData];
}

class RejectContract extends ContractsEvent {
  final String contractId;
  final String reason;

  const RejectContract({required this.contractId, required this.reason});

  @override
  List<Object?> get props => [contractId, reason];
}

// States
abstract class ContractsState extends Equatable {
  const ContractsState();

  @override
  List<Object?> get props => [];
}

class ContractsInitial extends ContractsState {
  const ContractsInitial();
}

class ContractsLoading extends ContractsState {
  const ContractsLoading();
}

class ContractsLoaded extends ContractsState {
  final List<ContractEntity> contracts;

  const ContractsLoaded(this.contracts);

  @override
  List<Object?> get props => [contracts];
}

class ContractActionInProgress extends ContractsState {
  final List<ContractEntity> contracts;

  const ContractActionInProgress(this.contracts);

  @override
  List<Object?> get props => [contracts];
}

class ContractActionSuccess extends ContractsState {
  final List<ContractEntity> contracts;
  final String message;

  const ContractActionSuccess({required this.contracts, required this.message});

  @override
  List<Object?> get props => [contracts, message];
}

class ContractsError extends ContractsState {
  final String message;

  const ContractsError(this.message);

  @override
  List<Object?> get props => [message];
}

// Bloc
class ContractsBloc extends Bloc<ContractsEvent, ContractsState> {
  final ContractsRepository _repository;
  List<ContractEntity> _contracts = [];

  ContractsBloc(this._repository) : super(const ContractsInitial()) {
    on<LoadContracts>(_onLoadContracts);
    on<RefreshContracts>(_onRefreshContracts);
    on<SignContract>(_onSignContract);
    on<RejectContract>(_onRejectContract);
  }

  Future<void> _onLoadContracts(
    LoadContracts event,
    Emitter<ContractsState> emit,
  ) async {
    emit(const ContractsLoading());
    try {
      _contracts = await _repository.getMyContracts();
      emit(ContractsLoaded(_contracts));
    } catch (e) {
      emit(ContractsError('فشل في تحميل العقود: ${e.toString().replaceAll('Exception: ', '')}'));
    }
  }

  Future<void> _onRefreshContracts(
    RefreshContracts event,
    Emitter<ContractsState> emit,
  ) async {
    try {
      _contracts = await _repository.getMyContracts();
      emit(ContractsLoaded(_contracts));
    } catch (e) {
      emit(ContractsError('فشل في تحميل العقود: ${e.toString().replaceAll('Exception: ', '')}'));
    }
  }

  Future<void> _onSignContract(
    SignContract event,
    Emitter<ContractsState> emit,
  ) async {
    emit(ContractActionInProgress(_contracts));
    try {
      await _repository.signContract(event.contractId, event.signatureData);
      _contracts = await _repository.getMyContracts();
      emit(ContractActionSuccess(
        contracts: _contracts,
        message: 'تم توقيع العقد بنجاح',
      ));
    } catch (e) {
      emit(ContractsError('فشل في التوقيع: ${e.toString().replaceAll('Exception: ', '')}'));
    }
  }

  Future<void> _onRejectContract(
    RejectContract event,
    Emitter<ContractsState> emit,
  ) async {
    emit(ContractActionInProgress(_contracts));
    try {
      await _repository.rejectContract(event.contractId, event.reason);
      _contracts = await _repository.getMyContracts();
      emit(ContractActionSuccess(
        contracts: _contracts,
        message: 'تم رفض العقد',
      ));
    } catch (e) {
      emit(ContractsError('فشل في الرفض: ${e.toString().replaceAll('Exception: ', '')}'));
    }
  }
}
