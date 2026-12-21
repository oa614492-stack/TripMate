import 'package:flutter/material.dart';

import '../../models/expense.dart';
import '../../providers/expense_provider.dart';
import '../../widgets/strings.dart';

class ExpenseItemScreen extends StatefulWidget {
  final ExpenseProvider provider;
  final Expense? expense;
  const ExpenseItemScreen({super.key, required this.provider, this.expense});

  @override
  State<ExpenseItemScreen> createState() => _ExpenseItemScreenState();
}

class _ExpenseItemScreenState extends State<ExpenseItemScreen> {
  final form = GlobalKey<FormState>();
  late final TextEditingController title;
  late final TextEditingController amount;
  late final TextEditingController notes;
  late DateTime date;
  late ExpenseCategory category;
  bool saving = false;

  bool get editing => widget.expense != null;

  @override
  void initState() {
    super.initState();
    final expense = widget.expense;
    final now = DateTime.now();
    title = TextEditingController(text: expense?.title ?? '');
    amount = TextEditingController(
      text: expense == null
          ? ''
          : (expense.amount == expense.amount.roundToDouble()
                ? expense.amount.toStringAsFixed(0)
                : expense.amount.toString()),
    );
    notes = TextEditingController(text: expense?.notes ?? '');
    date = expense?.date ?? DateTime(now.year, now.month, now.day);
    category = expense?.category ?? ExpenseCategory.other;
  }

  @override
  void dispose() {
    title.dispose();
    amount.dispose();
    notes.dispose();
    super.dispose();
  }

  String formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  void showMessage(String text) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.tr(text))));
  }

  Future<void> pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => date = picked);
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => saving = true);
    final notesText = notes.text.trim();
    final value = Expense(
      id: widget.expense?.id ?? '',
      title: title.text.trim(),
      amount: double.parse(amount.text.trim().replaceAll(',', '.')),
      category: category,
      date: date,
      notes: notesText.isEmpty ? null : notesText,
    );
    final ok = editing
        ? await widget.provider.updateExpense(value)
        : await widget.provider.addExpense(value);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => saving = false);
      showMessage('Could not save your changes. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr(editing ? 'Edit expense' : 'Add expense')),
      ),
      body: SafeArea(
        child: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                controller: title,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                validator: (v) {
                  final n = v?.trim().length ?? 0;
                  return n < 1 || n > 100
                      ? context.tr('Enter a title between 1 and 100 characters')
                      : null;
                },
                decoration: InputDecoration(
                  labelText: context.tr('Expense'),
                  prefixIcon: const Icon(Icons.receipt_long_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.next,
                validator: (v) {
                  final value = double.tryParse(
                    (v ?? '').trim().replaceAll(',', '.'),
                  );
                  return value == null || value <= 0 || value > 1000000000
                      ? context.tr('Enter a valid amount')
                      : null;
                },
                decoration: InputDecoration(
                  labelText: context.tr('Amount'),
                  prefixIcon: const Icon(Icons.payments_outlined),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                context.tr('Category'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ExpenseCategory.values
                    .map(
                      (c) => ChoiceChip(
                        avatar: Icon(c.icon, size: 18),
                        label: Text(context.tr(c.label)),
                        selected: category == c,
                        onSelected: saving
                            ? null
                            : (_) => setState(() => category = c),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 18),
              InkWell(
                onTap: saving ? null : pickDate,
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: context.tr('Date'),
                    prefixIcon: const Icon(Icons.calendar_today_outlined),
                  ),
                  child: Text(formatDate(date)),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: notes,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                validator: (v) => (v?.length ?? 0) > 300
                    ? context.tr('Notes are too long')
                    : null,
                decoration: InputDecoration(
                  labelText: context.tr('Notes'),
                  alignLabelWithHint: true,
                  prefixIcon: const Icon(Icons.notes_outlined),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: saving ? null : save,
                child: Text(
                  context.tr(
                    saving
                        ? 'Saving…'
                        : (editing ? 'Save changes' : 'Add expense'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
