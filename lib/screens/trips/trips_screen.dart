import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/trip_model.dart';
import '../../providers/trip_provider.dart';
import '../../widgets/strings.dart';
import 'create_trip_screen.dart';
import 'trip_details_screen.dart';

class TripsScreen extends StatelessWidget {
  const TripsScreen({super.key});

  void openCreate(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreateTripScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TripProvider>();
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (provider.loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.error != null && provider.trips.isEmpty) {
      return Center(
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
    }

    if (provider.trips.isEmpty &&
        provider.joinedTrips.isEmpty &&
        !provider.bookingsLoading &&
        !provider.catalogLoading &&
        provider.bookingError == null &&
        provider.catalogError == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.luggage_outlined, size: 58, color: colors.primary),
              const SizedBox(height: 14),
              Text(
                context.tr('No trips yet'),
                textAlign: TextAlign.center,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.tr('Create your first trip and start planning.'),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              FilledButton.tonalIcon(
                onPressed: () => openCreate(context),
                icon: const Icon(Icons.add),
                label: Text(context.tr('New trip')),
              ),
            ],
          ),
        ),
      );
    }

    final upcoming = provider.upcomingTrips;
    final past = provider.pastTrips;

    Widget sectionTitle(String text) => Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Text(
        context.tr(text),
        style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
      ),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        Text(
          context.tr('YOUR TRIPS'),
          style: textTheme.labelMedium?.copyWith(
            color: colors.primary,
            letterSpacing: 2,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          context.tr('Where to next?'),
          style: textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 14),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilledButton.tonalIcon(
            onPressed: () => openCreate(context),
            icon: const Icon(Icons.add),
            label: Text(context.tr('New trip')),
          ),
        ),
        const SizedBox(height: 20),
        sectionTitle('Joined trips'),
        if (provider.bookingsLoading || provider.catalogLoading)
          const Center(child: CircularProgressIndicator())
        else if (provider.bookingError != null || provider.catalogError != null)
          TextButton(
            onPressed: provider.retry,
            child: Text(context.tr('Retry')),
          )
        else if (provider.joinedTrips.isEmpty)
          Text(context.tr('No joined trips yet'))
        else
          ...provider.joinedTrips.map((trip) => _TripCard(trip: trip)),
        const SizedBox(height: 20),
        sectionTitle('My created trips'),
        if (upcoming.isNotEmpty) ...[
          sectionTitle('Upcoming'),
          ...upcoming.map((trip) => _TripCard(trip: trip)),
        ],
        if (past.isNotEmpty) ...[
          sectionTitle('Past'),
          ...past.map((trip) => _TripCard(trip: trip)),
        ],
      ],
    );
  }
}

class _TripCard extends StatelessWidget {
  final Trip trip;
  const _TripCard({required this.trip});

  String formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => TripDetailsScreen(tripId: trip.id)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.flight_takeoff,
                  color: colors.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trip.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      trip.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatDate(trip.startDate)}  -  ${formatDate(trip.endDate)}',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
