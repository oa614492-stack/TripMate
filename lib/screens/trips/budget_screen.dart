import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/expense.dart';
import '../../models/trip_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/expense_provider.dart';
import '../../widgets/strings.dart';
import 'expense_item_screen.dart';

class BudgetScreen extends StatelessWidget {
  final Trip trip;
  const BudgetScreen({super.key, required this.trip});

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthProvider>().uid;
    if (uid == null || uid != trip.ownerId) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(context.tr('Sign in to see your budget.'))),
      );
    }
    return ChangeNotifierProvider(
      create: (_) => ExpenseProvider(uid: uid, tripId: trip.id),
      child: _BudgetView(trip: trip),
    );
  }
}

class _BudgetView extends StatelessWidget {
  final Trip trip;
  const _BudgetView({required this.trip});

  String formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String formatMoney(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  void openEditor(BuildContext context, {Expense? expense}) {
    final provider = context.read<ExpenseProvider>();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExpenseItemScreen(provider: provider, expense: expense),
      ),
    );
  }

  Future<void> confirmDelete(BuildContext context, Expense expense) async {
    final provider = context.read<ExpenseProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.tr(
      'Could not delete this expense. Please try again.',
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.tr('Delete expense?')),
        content: Text(
          dialogContext.tr('This expense will be removed from your budget.'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(dialogContext.tr('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            child: Text(dialogContext.tr('Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final ok = await provider.deleteExpense(expense.id);
    if (!ok) messenger.showSnackBar(SnackBar(content: Text(failed)));
  }

  Widget stat(
    BuildContext context,
    String label,
    String value, {
    Color? color,
  }) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.tr(label), style: textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget summaryCard(BuildContext context, ExpenseProvider provider) {
    final colors = Theme.of(context).colorScheme;
    final over = provider.isOverBudget(trip.budget);
    final remaining = provider.remaining(trip.budget);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: stat(context, 'Budget', formatMoney(trip.budget)),
                ),
                Expanded(
                  child: stat(context, 'Spent', formatMoney(provider.total)),
                ),
                Expanded(
                  child: stat(
                    context,
                    over ? 'Over by' : 'Remaining',
                    formatMoney(remaining.abs()),
                    color: over ? colors.error : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: provider.spentFraction(trip.budget),
                minHeight: 10,
                color: over ? colors.error : colors.primary,
                backgroundColor: colors.surfaceContainerHighest,
              ),
            ),
            if (over)
              Container(
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: colors.onErrorContainer,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.tr('You have exceeded your budget.'),
                        style: TextStyle(color: colors.onErrorContainer),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget categoryCard(BuildContext context, ExpenseProvider provider) {
    final colors = Theme.of(context).colorScheme;
    final total = provider.total;
    final entries = provider.totalsByCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: entries.map((entry) {
            final share = total <= 0 ? 0.0 : entry.value / total;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(entry.key.icon, color: colors.primary, size: 20),
                      const SizedBox(width: 10),
                      Expanded(child: Text(context.tr(entry.key.label))),
                      Text(
                        '${formatMoney(entry.value)}  (${(share * 100).round()}%)',
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: share,
                      minHeight: 6,
                      backgroundColor: colors.surfaceContainerHighest,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget expenseCard(BuildContext context, Expense expense) {
    final colors = Theme.of(context).colorScheme;
    final notes = expense.notes;
    final details = [
      formatDate(expense.date),
      if (notes != null && notes.isNotEmpty) notes,
    ].join('\n');
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () => openEditor(context, expense: expense),
        leading: Icon(expense.category.icon, color: colors.primary),
        title: Text(expense.title),
        subtitle: Text(details, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              formatMoney(expense.amount),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') {
                  openEditor(context, expense: expense);
                } else {
                  confirmDelete(context, expense);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'edit', child: Text(context.tr('Edit'))),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(context.tr('Delete')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final Widget body;

    Widget sectionTitle(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        context.tr(text),
        style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
    );

    if (provider.loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (provider.error != null && provider.expenses.isEmpty) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_outlined, size: 58, color: colors.primary),
              const SizedBox(height: 14),
              Text(context.tr(provider.error!), textAlign: TextAlign.center),
              TextButton(
                onPressed: provider.retry,
                child: Text(context.tr('Retry')),
              ),
            ],
          ),
        ),
      );
    } else {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
        children: [
          summaryCard(context, provider),
          const SizedBox(height: 20),
          if (provider.expenses.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 58,
                    color: colors.primary,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    context.tr('No expenses yet'),
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr('Add your first expense to track your budget.'),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else ...[
            sectionTitle('By category'),
            categoryCard(context, provider),
            const SizedBox(height: 20),
            sectionTitle('Expenses'),
            ...provider.expenses.map((e) => expenseCard(context, e)),
          ],
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Budget'))),
      body: SafeArea(child: body),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openEditor(context),
        icon: const Icon(Icons.add),
        label: Text(context.tr('Add expense')),
      ),
    );
  }
}
