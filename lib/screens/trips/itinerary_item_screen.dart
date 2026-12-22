import 'package:flutter/material.dart';

import '../../models/itinerary_item.dart';
import '../../models/place_model.dart';
import '../../models/trip_model.dart';
import '../../providers/itinerary_provider.dart';
import '../../services/favorites_service.dart';
import '../../widgets/strings.dart';

class ItineraryItemScreen extends StatefulWidget {
  final ItineraryProvider provider;
  final Trip trip;
  final ItineraryItem? item;
  final DateTime? initialDate;
  const ItineraryItemScreen({
    super.key,
    required this.provider,
    required this.trip,
    this.item,
    this.initialDate,
  });

  @override
  State<ItineraryItemScreen> createState() => _ItineraryItemScreenState();
}

class _ItineraryItemScreenState extends State<ItineraryItemScreen> {
  final form = GlobalKey<FormState>();
  late final TextEditingController title;
  late final TextEditingController notes;
  late DateTime date;
  int? timeMinutes;
  String? placeId;
  String? placeName;
  double? latitude;
  double? longitude;
  bool saving = false;

  bool get editing => widget.item != null;
  DateTime get firstDay => widget.trip.startDate;
  DateTime get lastDay => widget.trip.endDate;

  DateTime clampDay(DateTime d) {
    final day = DateTime(d.year, d.month, d.day);
    if (day.isBefore(firstDay)) return firstDay;
    if (day.isAfter(lastDay)) return lastDay;
    return day;
  }

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    title = TextEditingController(text: item?.title ?? '');
    notes = TextEditingController(text: item?.notes ?? '');
    date = clampDay(item?.date ?? widget.initialDate ?? firstDay);
    timeMinutes = item?.timeMinutes;
    placeId = item?.placeId;
    placeName = item?.placeName;
    latitude = item?.latitude;
    longitude = item?.longitude;
  }

  @override
  void dispose() {
    title.dispose();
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
      firstDate: firstDay,
      lastDate: lastDay,
    );
    if (picked != null) setState(() => date = picked);
  }

  Future<void> pickTime() async {
    final current = timeMinutes ?? 9 * 60;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked != null) {
      setState(() => timeMinutes = picked.hour * 60 + picked.minute);
    }
  }

  Future<void> pickPlace() async {
    final stream = FavoritesService().watchFavorites(widget.provider.uid);
    final picked = await showModalBottomSheet<PlaceModel>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: StreamBuilder<List<PlaceModel>>(
          stream: stream,
          builder: (_, snapshot) {
            if (snapshot.hasError) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  sheetContext.tr(
                    'Favorites could not be loaded. Check your connection and retry.',
                  ),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const SizedBox(
                height: 160,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final places = snapshot.data!;
            if (places.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  sheetContext.tr(
                    'Save places from Explore and they will appear here.',
                  ),
                ),
              );
            }
            return ListView(
              shrinkWrap: true,
              children: places
                  .map(
                    (place) => ListTile(
                      leading: const Icon(Icons.place_outlined),
                      title: Text(place.name),
                      subtitle: Text(place.categoryLabel),
                      onTap: () => Navigator.pop(sheetContext, place),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ),
    );
    if (picked == null) return;
    setState(() {
      placeId = picked.id;
      placeName = picked.name;
      latitude = picked.latitude;
      longitude = picked.longitude;
      if (title.text.trim().isEmpty) title.text = picked.name;
    });
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => saving = true);
    final notesText = notes.text.trim();
    final value = ItineraryItem(
      id: widget.item?.id ?? '',
      title: title.text.trim(),
      date: date,
      timeMinutes: timeMinutes,
      notes: notesText.isEmpty ? null : notesText,
      placeId: placeId,
      placeName: placeName,
      latitude: latitude,
      longitude: longitude,
    );
    final ok = editing
        ? await widget.provider.updateItem(value)
        : await widget.provider.addItem(value);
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
    final time = timeMinutes;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr(editing ? 'Edit activity' : 'Add activity')),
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
                  labelText: context.tr('Activity'),
                  prefixIcon: const Icon(Icons.event_note_outlined),
                ),
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: saving ? null : pickDate,
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: context.tr('Day'),
                    prefixIcon: const Icon(Icons.calendar_today_outlined),
                  ),
                  child: Text(formatDate(date)),
                ),
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: saving ? null : pickTime,
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: context.tr('Time (optional)'),
                    prefixIcon: const Icon(Icons.access_time),
                    suffixIcon: time == null
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(() => timeMinutes = null),
                          ),
                  ),
                  child: Text(
                    time == null
                        ? context.tr('Not set')
                        : TimeOfDay(
                            hour: time ~/ 60,
                            minute: time % 60,
                          ).format(context),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: saving ? null : pickPlace,
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: context.tr('Place (optional)'),
                    prefixIcon: const Icon(Icons.place_outlined),
                    suffixIcon: placeId == null
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(() {
                              placeId = null;
                              placeName = null;
                              latitude = null;
                              longitude = null;
                            }),
                          ),
                  ),
                  child: Text(
                    placeName ?? context.tr('Choose from saved places'),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: notes,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                validator: (v) => (v?.length ?? 0) > 500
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
                        : (editing ? 'Save changes' : 'Add activity'),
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
