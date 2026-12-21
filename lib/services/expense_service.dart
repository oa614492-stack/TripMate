import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/expense.dart';

class ExpenseService {
  CollectionReference<Map<String, dynamic>> _collection(
      String uid,
      String tripId,
      ) => FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('trips')
      .doc(tripId)
      .collection('expenses');

  Stream<List<Expense>> watchExpenses(String uid, String tripId) =>
      _collection(uid, tripId).snapshots().map((snapshot) {
        final expenses = snapshot.docs
            .map((doc) => Expense.fromFirestore(doc.id, doc.data()))
            .toList();
        expenses.sort((a, b) => b.date.compareTo(a.date));
        return expenses;
      });

  Future<void> addExpense(String uid, String tripId, Expense expense) =>
      _collection(uid, tripId).add(expense.toJson());

  Future<void> updateExpense(String uid, String tripId, Expense expense) =>
      _collection(uid, tripId).doc(expense.id).update(expense.toJson());

  Future<void> deleteExpense(String uid, String tripId, String expenseId) =>
      _collection(uid, tripId).doc(expenseId).delete();

  Future<void> deleteAll(String uid, String tripId) async {
    final snapshot = await _collection(uid, tripId).get();
    if (snapshot.docs.isEmpty) return;
    final batch = FirebaseFirestore.instance.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}