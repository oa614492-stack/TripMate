import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/place_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/favorites_service.dart';
import '../trips/create_trip_screen.dart';
import '../weather/weather_screen.dart';
import '../../widgets/strings.dart';

class DestinationDetailsScreen extends StatefulWidget {
  final PlaceModel place;
  const DestinationDetailsScreen({super.key, required this.place});
  @override
  State<DestinationDetailsScreen> createState() =>
      _DestinationDetailsScreenState();
}

class _DestinationDetailsScreenState extends State<DestinationDetailsScreen> {
  final _service = FavoritesService();
  Stream<List<PlaceModel>>? _favoriteStream;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final uid = context.read<AuthProvider>().uid;
    if (uid != null) _favoriteStream = _service.watchFavorites(uid);
  }

  Future<void> _toggleFavorite(bool saved) async {
    final uid = context.read<AuthProvider>().uid;
    if (uid == null || _busy) return;
    setState(() => _busy = true);
    try {
      if (saved) {
        await _service.remove(uid, widget.place.id);
      } else {
        await _service.add(uid, widget.place);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.tr('Could not update favorites. Please retry.'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final place = widget.place;
    final colors = Theme.of(context).colorScheme;
    return StreamBuilder<List<PlaceModel>>(
      stream: _favoriteStream,
      builder: (context, snapshot) {
        final saved =
            snapshot.data?.any((item) => item.id == place.id) ?? false;
        final canSave = !_busy && snapshot.hasData && !snapshot.hasError;
        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 260,
                pinned: true,
                foregroundColor: Colors.white,
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [colors.primary, colors.secondary],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        _placeIcon(place.category),
                        size: 100,
                        color: Colors.white.withValues(alpha: .9),
                      ),
                    ),
                  ),
                ),
                actions: [
                  IconButton(
                    onPressed: canSave ? () => _toggleFavorite(saved) : null,
                    icon: Icon(
                      saved ? Icons.favorite : Icons.favorite_border,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(place.categoryLabel).toUpperCase(),
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                          color: colors.primary,
                          letterSpacing: 2,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        place.name,
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            color: colors.secondary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              place.address ??
                                  '${place.latitude.toStringAsFixed(4)}, ${place.longitude.toStringAsFixed(4)}',
                            ),
                          ),
                        ],
                      ),
                      if (place.description != null &&
                          place.description!.trim().isNotEmpty) ...[
                        const SizedBox(height: 22),
                        Text(
                          context.tr('A little more about this place'),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(place.description!),
                      ],
                      if (place.openingHours != null &&
                          place.openingHours!.trim().isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(
                          context.tr('Opening hours'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(place.openingHours!),
                      ],
                      const SizedBox(height: 18),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Icon(
                                Icons.pin_drop_outlined,
                                color: colors.primary,
                                size: 28,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      context.tr('Coordinates'),
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      '${place.latitude.toStringAsFixed(5)}, ${place.longitude.toStringAsFixed(5)}',
                                    ),
                                    Text(
                                      'ID: ${place.id}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () async {
                                  await Clipboard.setData(
                                    ClipboardData(
                                      text:
                                      '${place.latitude}, ${place.longitude}',
                                    ),
                                  );
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        context.tr('Coordinates copied.'),
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.copy_outlined),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => WeatherScreen(
                              initialCity: place.name,
                              latitude: place.latitude,
                              longitude: place.longitude,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.cloud_outlined),
                        label: Text(context.tr('Check travel weather')),
                      ),
                      const SizedBox(height: 10),
                      FilledButton.tonalIcon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CreateTripScreen(
                              initialDestination: place.name,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.luggage_outlined),
                        label: Text(context.tr('Start a trip')),
                      ),
                      const SizedBox(height: 10),
                      if (snapshot.hasError) ...[
                        Text(
                          context.tr(
                            'Favorites could not be loaded. Check your connection and retry.',
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            final uid = context.read<AuthProvider>().uid;
                            if (uid != null) {
                              setState(
                                    () => _favoriteStream = _service.watchFavorites(
                                  uid,
                                ),
                              );
                            }
                          },
                          child: Text(context.tr('Retry')),
                        ),
                      ],
                      OutlinedButton.icon(
                        onPressed: canSave
                            ? () => _toggleFavorite(saved)
                            : null,
                        icon: Icon(
                          saved ? Icons.favorite : Icons.favorite_border,
                        ),
                        label: Text(
                          context.tr(
                            saved ? 'Saved to favorites' : 'Save to favorites',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

IconData _placeIcon(String category) {
  switch (category) {
    case 'museum':
      return Icons.account_balance_rounded;
    case 'park':
      return Icons.park_rounded;
    case 'restaurant':
      return Icons.restaurant_rounded;
    case 'viewpoint':
      return Icons.landscape_rounded;
    default:
      return Icons.explore_rounded;
  }
}