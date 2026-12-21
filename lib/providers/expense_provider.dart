import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/expense.dart';
import '../services/expense_service.dart';

class ExpenseProvider extends ChangeNotifier {
  final String uid;
  final String tripId;
  final ExpenseService _service;
  StreamSubscription<List<Expense>>? _subscription;

  List<Expense> expenses = [];
  bool loading = true;
  String? error;

  ExpenseProvider({
    required this.uid,
    required this.tripId,
    ExpenseService? service,
  }) : _service = service ?? ExpenseService() {
    _listen();
  }

  double get total => expenses.fold(0, (sum, e) => sum + e.amount);

  Map<ExpenseCategory, double> get totalsByCategory {
    final map = <ExpenseCategory, double>{};
    for (final e in expenses) {
      map[e.category] = (map[e.category] ?? 0) + e.amount;
    }
    return map;
  }

  double remaining(double budget) => budget - total;

  bool isOverBudget(double budget) => total > budget;

  double spentFraction(double budget) {
    if (budget <= 0) return total > 0 ? 1 : 0;
    return (total / budget).clamp(0.0, 1.0);
  }

  void _listen() {
    _subscription?.cancel();
    loading = true;
    error = null;
    _subscription = _service
        .watchExpenses(uid, tripId)
        .listen(
          (value) {
            expenses = value;
            loading = false;
            error = null;
            notifyListeners();
          },
          onError: (Object _) {
            loading = false;
            error = 'Could not load your expenses. Check your connection.';
            notifyListeners();
          },
        );
  }

  void retry() {
    _listen();
    notifyListeners();
  }

  Future<bool> addExpense(Expense expense) =>
      _write(() => _service.addExpense(uid, tripId, expense));

  Future<bool> updateExpense(Expense expense) =>
      _write(() => _service.updateExpense(uid, tripId, expense));

  Future<bool> deleteExpense(String expenseId) =>
      _write(() => _service.deleteExpense(uid, tripId, expenseId));

  Future<bool> _write(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      return false;
    }
    return true;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
