import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/trip_model.dart';
import '../../providers/trip_provider.dart';
import '../../widgets/strings.dart';

class CreateTripScreen extends StatefulWidget {
  final Trip? trip;
  final String? initialDestination;
  const CreateTripScreen({super.key, this.trip, this.initialDestination});

  @override
  State<CreateTripScreen> createState() => _CreateTripScreenState();
}

class _CreateTripScreenState extends State<CreateTripScreen> {
  final form = GlobalKey<FormState>();
  late final TextEditingController name;
  late final TextEditingController destination;
  late final TextEditingController country;
  late String type;
  late final TextEditingController budget;
  late final TextEditingController capacity;
  late final TextEditingController notes;
  DateTime? startDate;
  DateTime? endDate;
  bool saving = false;

  bool get editing => widget.trip != null;

  @override
  void initState() {
    super.initState();
    final trip = widget.trip;
    name = TextEditingController(text: trip?.name ?? '');
    destination = TextEditingController(
      text: trip?.destination ?? widget.initialDestination ?? '',
    );
    country = TextEditingController(text: trip?.country ?? '');
    type = tripTypes.contains(trip?.type) ? trip!.type : 'Other';
    budget = TextEditingController(
      text: trip == null
          ? ''
          : (trip.budget == trip.budget.roundToDouble()
                ? trip.budget.toStringAsFixed(0)
                : trip.budget.toString()),
    );
    capacity = TextEditingController(
      text: (trip?.capacity ?? 0) > 0 ? '${trip!.capacity}' : '',
    );
    notes = TextEditingController(text: trip?.notes ?? '');
    startDate = trip?.startDate;
    endDate = trip?.endDate;
  }

  @override
  void dispose() {
    name.dispose();
    destination.dispose();
    country.dispose();
    budget.dispose();
    capacity.dispose();
    notes.dispose();
    super.dispose();
  }

  String formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  void showMessage(String text) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.tr(text))));
  }

  Future<void> pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final first = isStart ? DateTime(2020) : (startDate ?? DateTime(2020));
    final initial = (isStart ? startDate : endDate) ?? startDate ?? today;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        startDate = picked;
        if (endDate != null && endDate!.isBefore(picked)) endDate = picked;
      } else {
        endDate = picked;
      }
    });
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    if (startDate == null || endDate == null) {
      showMessage('Choose the start and end dates.');
      return;
    }
    setState(() => saving = true);
    final provider = context.read<TripProvider>();
    final notesText = notes.text.trim();
    final trip = Trip(
      id: widget.trip?.id ?? '',
      name: name.text.trim(),
      destination: destination.text.trim(),
      country: country.text.trim(),
      type: type,
      startDate: startDate!,
      endDate: endDate!,
      budget: double.parse(budget.text.trim().replaceAll(',', '.')),
      capacity: int.parse(capacity.text.trim()),
      notes: notesText.isEmpty ? null : notesText,
      createdAt: widget.trip?.createdAt,
    );
    final ok = editing
        ? await provider.updateTrip(trip)
        : await provider.addTrip(trip);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => saving = false);
      showMessage(
        provider.writeError ?? 'Could not save your changes. Please try again.',
      );
    }
  }

  Widget dateField(String label, DateTime? value, VoidCallback onTap) {
    return InkWell(
      onTap: saving ? null : onTap,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: context.tr(label),
          prefixIcon: const Icon(Icons.calendar_today_outlined),
        ),
        child: Text(value == null ? context.tr('Select') : formatDate(value)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final length = startDate != null && endDate != null
        ? endDate!.difference(startDate!).inDays + 1
        : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr(editing ? 'Edit trip' : 'New trip')),
      ),
      body: SafeArea(
        child: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                controller: name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                validator: (v) {
                  final n = v?.trim().length ?? 0;
                  return n < 1 || n > 80
                      ? context.tr('Enter a name between 1 and 80 characters')
                      : null;
                },
                decoration: InputDecoration(
                  labelText: context.tr('Trip name'),
                  prefixIcon: const Icon(Icons.luggage_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: destination,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                validator: (v) {
                  final n = v?.trim().length ?? 0;
                  return n < 1 || n > 120
                      ? context.tr('Enter a destination')
                      : null;
                },
                decoration: InputDecoration(
                  labelText: context.tr('City or specific place'),
                  prefixIcon: const Icon(Icons.place_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: country,
                textCapitalization: TextCapitalization.words,
                validator: (v) =>
                    (v ?? '').trim().isEmpty || v!.trim().length > 80
                    ? context.tr('Enter a country')
                    : null,
                decoration: InputDecoration(
                  labelText: context.tr('Country'),
                  prefixIcon: const Icon(Icons.public),
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: type,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: context.tr('Trip type'),
                  prefixIcon: const Icon(Icons.category_outlined),
                ),
                items: tripTypes
                    .map(
                      (item) => DropdownMenuItem(
                        value: item,
                        child: Text(context.tr(item)),
                      ),
                    )
                    .toList(),
                onChanged: saving
                    ? null
                    : (value) => setState(() => type = value!),
              ),
              const SizedBox(height: 14),
              dateField('Start date', startDate, () => pickDate(isStart: true)),
              const SizedBox(height: 14),
              dateField('End date', endDate, () => pickDate(isStart: false)),
              if (length != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 4, right: 4),
                  child: Text(
                    '$length ${context.tr(length == 1 ? 'day' : 'days')}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              const SizedBox(height: 14),
              TextFormField(
                controller: budget,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.next,
                validator: (v) {
                  final value = double.tryParse(
                    (v ?? '').trim().replaceAll(',', '.'),
                  );
                  return value == null ||
                          !value.isFinite ||
                          value < 0 ||
                          value > 1000000000
                      ? context.tr('Enter a valid budget')
                      : null;
                },
                decoration: InputDecoration(
                  labelText: context.tr('Price per person (EGP)'),
                  prefixIcon: const Icon(Icons.payments_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: capacity,
                keyboardType: TextInputType.number,
                validator: (v) {
                  final count = int.tryParse((v ?? '').trim());
                  return count == null ||
                          count < 1 ||
                          count > 10000 ||
                          count < (widget.trip?.bookedCount ?? 0)
                      ? context.tr(
                          'Enter valid capacity (at least booked places)',
                        )
                      : null;
                },
                decoration: InputDecoration(
                  labelText: context.tr('Maximum participants'),
                  helperText: context.tr('Excluding trip organizer'),
                  prefixIcon: const Icon(Icons.groups_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: notes,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                validator: (v) => (v?.length ?? 0) > 1000
                    ? context.tr('Notes are too long')
                    : null,
                decoration: InputDecoration(
                  labelText: context.tr('Trip description'),
                  alignLabelWithHint: true,
                  prefixIcon: const Icon(Icons.notes_outlined),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                context.tr(
                  'Trip details will be shown to all signed-in users.',
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: saving ? null : save,
                child: Text(
                  context.tr(
                    saving
                        ? 'Saving…'
                        : (editing ? 'Save changes' : 'Create trip'),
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
