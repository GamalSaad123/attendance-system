import '../../domain/entities/debt_entity.dart';

/// Abstract repository for debts
abstract class DebtsRepository {
  /// Get all debts for current user
  Future<List<DebtEntity>> getMyDebts({String? status});

  /// Get total debts summary
  Future<TotalDebts> getMyTotalDebts();
}
