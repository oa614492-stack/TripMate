import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/trip_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/trip_provider.dart';
import '../../widgets/strings.dart';
import 'create_trip_screen.dart';
import 'budget_screen.dart';
import 'trip_booking_panel.dart';
import 'itinerary_screen.dart';

class TripDetailsScreen extends StatelessWidget {
  final String tripId;
  const TripDetailsScreen({super.key, required this.tripId});

  String formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String formatMoney(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  String statusOf(Trip trip) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (trip.isPast) return 'Completed';
    if (!trip.startDate.isAfter(today)) return 'Ongoing';
    return 'Upcoming';
  }

  Future<void> confirmDelete(BuildContext context, Trip trip) async {
    final provider = context.read<TripProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.tr('Could not delete this trip. Please try again.');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.tr('Delete trip?')),
        content: Text(
          dialogContext.tr('This trip will be removed permanently.'),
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
    final ok = await provider.deleteTrip(trip.id);
    if (ok) {
      navigator.pop();
    } else {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  Widget infoRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, color: colors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr(label),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 2),
              Text(value, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TripProvider>();
    final trip = provider.tripById(tripId);
    if (trip == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: provider.loading
              ? const CircularProgressIndicator()
              : Text(context.tr('Trip not found.')),
        ),
      );
    }
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final notes = trip.notes;
    final isOwner = context.watch<AuthProvider>().uid == trip.ownerId;
    return Scaffold(
      appBar: AppBar(
        title: Text(trip.name, overflow: TextOverflow.ellipsis),
        actions: [
          if (isOwner)
            IconButton(
              tooltip: context.tr('Edit trip'),
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => CreateTripScreen(trip: trip)),
              ),
            ),
          if (isOwner)
            IconButton(
              tooltip: context.tr('Delete'),
              icon: const Icon(Icons.delete_outline),
              onPressed: trip.bookedCount > 0
                  ? null
                  : () => confirmDelete(context, trip),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  colors: [
                    colors.primary,
                    colors.primary.withValues(alpha: .72),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: colors.onPrimary.withValues(alpha: .2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      context.tr(statusOf(trip)),
                      style: TextStyle(
                        color: colors.onPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    trip.name,
                    style: textTheme.headlineSmall?.copyWith(
                      color: colors.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.place_outlined,
                        color: colors.onPrimary,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          trip.location,
                          style: TextStyle(color: colors.onPrimary),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    infoRow(
                      context,
                      Icons.date_range_outlined,
                      'Dates',
                      '${formatDate(trip.startDate)}  -  ${formatDate(trip.endDate)}',
                    ),
                    const Divider(height: 24),
                    infoRow(
                      context,
                      Icons.schedule,
                      'Duration',
                      '${trip.days} ${context.tr(trip.days == 1 ? 'day' : 'days')}',
                    ),
                    const Divider(height: 24),
                    infoRow(
                      context,
                      Icons.category_outlined,
                      'Trip type',
                      context.tr(trip.type),
                    ),
                    const Divider(height: 24),
                    infoRow(
                      context,
                      Icons.payments_outlined,
                      'Price per person (EGP)',
                      formatMoney(trip.budget),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            TripBookingPanel(trip: trip, isOwner: isOwner),
            const SizedBox(height: 16),
            if (isOwner)
              FilledButton.tonalIcon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ItineraryScreen(trip: trip),
                  ),
                ),
                icon: const Icon(Icons.map_outlined),
                label: Text(context.tr('Itinerary')),
              ),
            if (isOwner)
              FilledButton.tonalIcon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => BudgetScreen(trip: trip)),
                ),
                icon: const Icon(Icons.receipt_long_outlined),
                label: Text(context.tr('Budget')),
              ),
            if (notes != null && notes.isNotEmpty) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('Trip description'),
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(notes),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
