import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/itinerary_item.dart';
import '../../models/trip_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/itinerary_provider.dart';
import '../../widgets/strings.dart';
import 'itinerary_item_screen.dart';

class ItineraryScreen extends StatelessWidget {
  final Trip trip;
  const ItineraryScreen({super.key, required this.trip});

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthProvider>().uid;
    if (uid == null || uid != trip.ownerId) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(context.tr('Sign in to see your itinerary.'))),
      );
    }
    return ChangeNotifierProvider(
      create: (_) => ItineraryProvider(uid: uid, tripId: trip.id),
      child: _ItineraryView(trip: trip),
    );
  }
}

class _ItineraryView extends StatelessWidget {
  final Trip trip;
  const _ItineraryView({required this.trip});

  String formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  void openEditor(BuildContext context, {ItineraryItem? item, DateTime? day}) {
    final provider = context.read<ItineraryProvider>();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ItineraryItemScreen(
          provider: provider,
          trip: trip,
          item: item,
          initialDate: day,
        ),
      ),
    );
  }

  Future<void> confirmDelete(BuildContext context, ItineraryItem item) async {
    final provider = context.read<ItineraryProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.tr(
      'Could not delete this activity. Please try again.',
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.tr('Delete activity?')),
        content: Text(
          dialogContext.tr(
            'This activity will be removed from your itinerary.',
          ),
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
    final ok = await provider.deleteItem(item.id);
    if (!ok) messenger.showSnackBar(SnackBar(content: Text(failed)));
  }

  Widget activityCard(BuildContext context, ItineraryItem item) {
    final colors = Theme.of(context).colorScheme;
    final time = item.timeLabel;
    final place = item.placeName;
    final notes = item.notes;
    final details = [
      if (place != null && place != item.title) place,
      if (notes != null && notes.isNotEmpty) notes,
    ].join('\n');
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () => openEditor(context, item: item),
        leading: time == null
            ? Icon(Icons.event_note_outlined, color: colors.primary)
            : Text(
                time,
                style: TextStyle(
                  color: colors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
        title: Text(item.title),
        subtitle: details.isEmpty
            ? null
            : Text(details, maxLines: 3, overflow: TextOverflow.ellipsis),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              openEditor(context, item: item);
            } else {
              confirmDelete(context, item);
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(value: 'edit', child: Text(context.tr('Edit'))),
            PopupMenuItem(value: 'delete', child: Text(context.tr('Delete'))),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ItineraryProvider>();
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final Widget body;

    if (provider.loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (provider.error != null && provider.items.isEmpty) {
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
      final byDay = provider.byDay;
      body = ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
        itemCount: trip.days,
        itemBuilder: (context, index) {
          final day = DateTime(
            trip.startDate.year,
            trip.startDate.month,
            trip.startDate.day + index,
          );
          final items = byDay[day] ?? const <ItineraryItem>[];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${context.tr('Day')} ${index + 1}  -  ${formatDate(day)}',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('Add activity'),
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: () => openEditor(context, day: day),
                  ),
                ],
              ),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    context.tr('No activities planned.'),
                    style: textTheme.bodySmall,
                  ),
                ),
              ...items.map((item) => activityCard(context, item)),
              const SizedBox(height: 12),
            ],
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Itinerary'))),
      body: SafeArea(child: body),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openEditor(context),
        icon: const Icon(Icons.add),
        label: Text(context.tr('Add activity')),
      ),
    );
  }
}
