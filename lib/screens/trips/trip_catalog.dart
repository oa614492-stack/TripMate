import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/trip_model.dart';
import '../../providers/trip_provider.dart';
import '../../widgets/strings.dart';
import 'create_trip_screen.dart';
import 'trip_details_screen.dart';

class TripCatalog extends StatefulWidget {
  const TripCatalog({super.key});
  @override
  State<TripCatalog> createState() => _TripCatalogState();
}

class _TripCatalogState extends State<TripCatalog> {
  String query = '';
  String? category;

  static const icons = [
    Icons.pets,
    Icons.beach_access,
    Icons.hiking,
    Icons.museum,
    Icons.location_city,
    Icons.forest,
    Icons.cabin,
    Icons.directions_boat,
    Icons.spa,
    Icons.travel_explore,
  ];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TripProvider>();
    final colors = Theme.of(context).colorScheme;
    final trips = provider.catalog
        .where((trip) => trip.matches(query, category: category))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr('Discover trips'),
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            FilledButton.tonalIcon(
              // The global theme uses Size.fromHeight, which implies infinite
              // width. A non-flex child of a Row must have a finite width.
              style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CreateTripScreen()),
              ),
              icon: const Icon(Icons.add),
              label: Text(context.tr('New trip')),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          onChanged: (value) => setState(() => query = value),
          decoration: InputDecoration(
            hintText: context.tr('Search trips, places, countries or types'),
            prefixIcon: const Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [null, ...tripTypes]
                .map(
                  (item) => Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(context.tr(item ?? 'All trips')),
                      selected: category == item,
                      onSelected: (_) => setState(() => category = item),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 12),
        if (provider.catalogLoading)
          const Center(child: CircularProgressIndicator())
        else if (provider.catalogError != null)
          Column(
            children: [
              Text(context.tr(provider.catalogError!)),
              TextButton(
                onPressed: provider.retry,
                child: Text(context.tr('Retry')),
              ),
            ],
          )
        else if (trips.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Text(context.tr('No matching trips.')),
          )
        else
          ...trips.map((trip) {
            final index = tripTypes.indexOf(trip.type);
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TripDetailsScreen(tripId: trip.id),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      height: 100,
                      color: colors.primaryContainer,
                      child: Icon(
                        icons[index < 0 ? icons.length - 1 : index],
                        size: 52,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr(trip.type),
                            style: TextStyle(color: colors.primary),
                          ),
                          Text(
                            trip.name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(trip.location),
                          const SizedBox(height: 4),
                          Text(
                            trip.capacity == 0
                                ? context.tr('Capacity not set by organizer')
                                : trip.remaining == 0
                                ? context.tr('Fully booked')
                                : '${context.tr('Places remaining')}: ${trip.remaining} / ${trip.capacity}',
                          ),
                          Text(
                            '${trip.startDate.toIso8601String().substring(0, 10)} - ${trip.endDate.toIso8601String().substring(0, 10)}',
                          ),
                          const SizedBox(height: 8),
                          if (trip.notes?.isNotEmpty == true)
                            Text(
                              trip.notes!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${trip.budget.toStringAsFixed(2)} EGP / ${context.tr('person')}',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
