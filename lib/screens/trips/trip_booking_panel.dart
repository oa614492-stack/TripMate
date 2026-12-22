import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/trip_model.dart';
import '../../providers/trip_provider.dart';
import '../../widgets/strings.dart';

class TripBookingPanel extends StatefulWidget {
  final Trip trip;
  final bool isOwner;
  const TripBookingPanel({
    super.key,
    required this.trip,
    required this.isOwner,
  });

  @override
  State<TripBookingPanel> createState() => _TripBookingPanelState();
}

class _TripBookingPanelState extends State<TripBookingPanel> {
  int people = 1;
  bool busy = false;

  Future<void> changeBooking(bool cancel, int count) async {
    if (busy) return;
    final provider = context.read<TripProvider>();
    if (cancel) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(context.tr('Cancel reservation?')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.tr('Back')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.tr('Cancel reservation')),
            ),
          ],
        ),
      );
      if (confirm != true || !mounted) return;
    }
    setState(() => busy = true);
    final ok = cancel
        ? await provider.cancelBooking(widget.trip.id)
        : await provider.joinTrip(widget.trip, count);
    if (!mounted) return;
    setState(() => busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.tr(
            ok ? (cancel ? 'Reservation cancelled' : 'You joined the trip') : 'Could not update reservation. Check availability and connection.',
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final provider = context.watch<TripProvider>();
    final booking = provider.bookingFor(trip.id);
    final count = trip.remaining == 0 ? 1 : people.clamp(1, trip.remaining);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr('Availability'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (trip.capacity == 0)
              Text(context.tr('Capacity not set by organizer'))
            else ...[
              Text(
                '${trip.bookedCount} / ${trip.capacity} ${context.tr('places reserved')}',
              ),
              LinearProgressIndicator(
                value: (trip.bookedCount / trip.capacity).clamp(0.0, 1.0),
              ),
              const SizedBox(height: 8),
              Text(
                trip.remaining == 0
                    ? context.tr('Fully booked')
                    : '${context.tr('Places remaining')}: ${trip.remaining}',
              ),
            ],
            if (!widget.isOwner) ...[
              const SizedBox(height: 12),
              if (provider.bookingsLoading)
                const Center(child: CircularProgressIndicator())
              else if (provider.bookingError != null)
                TextButton(
                  onPressed: provider.retry,
                  child: Text(context.tr('Retry')),
                )
              else if (booking != null) ...[
                Text(
                  context.tr('You joined the trip'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text('${context.tr('Number of people')}: ${booking.people}'),
                Text(
                  '${context.tr('Reserved total')}: ${booking.total.toStringAsFixed(2)} EGP',
                ),
                OutlinedButton(
                  onPressed: busy
                      ? null
                      : () => changeBooking(true, booking.people),
                  child: Text(context.tr('Cancel reservation')),
                ),
              ] else if (trip.isPast)
                Text(context.tr('Trip has ended'))
              else if (trip.remaining > 0) ...[
                Row(
                  children: [
                    Expanded(child: Text(context.tr('Number of people'))),
                    IconButton(
                      onPressed: !busy && count > 1
                          ? () => setState(() => people = count - 1)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text('$count'),
                    IconButton(
                      onPressed: !busy && count < trip.remaining
                          ? () => setState(() => people = count + 1)
                          : null,
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
                Text(
                  '${context.tr('Estimated total')}: ${(count * trip.budget).toStringAsFixed(2)} EGP',
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: busy ? null : () => changeBooking(false, count),
                  icon: const Icon(Icons.group_add_outlined),
                  label: Text(context.tr('Join trip')),
                ),
              ],
              if (busy) const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
    );
  }
}
