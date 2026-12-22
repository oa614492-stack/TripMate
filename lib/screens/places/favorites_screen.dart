import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../models/place_model.dart';
import '../../services/favorites_service.dart';
import '../../widgets/place_card.dart';
import '../../widgets/strings.dart';
import 'destination_details_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});
  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final _service = FavoritesService();
  Stream<List<PlaceModel>>? _stream;
  final Set<String> _busyIds = {};

  @override
  void initState() {
    super.initState();
    final uid = context.read<AuthProvider>().uid;
    if (uid != null) _stream = _service.watchFavorites(uid);
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthProvider>().uid;
    final colors = Theme.of(context).colorScheme;
    if (uid == null) {
      return Center(
        child: Text(context.tr('Sign in to see your saved places.')),
      );
    }
    return SafeArea(
      child: StreamBuilder(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    context.tr(
                      'Favorites could not be loaded. Check your connection and retry.',
                    ),
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    onPressed: () =>
                        setState(() => _stream = _service.watchFavorites(uid)),
                    child: Text(context.tr('Retry')),
                  ),
                ],
              ),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final places = snapshot.data ?? [];
          if (places.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.favorite_border_rounded,
                      size: 58,
                      color: colors.primary,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      context.tr('Your travel wishlist is waiting'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.tr(
                        'Save places you love from Explore and they will appear here.',
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            children: [
              Text(
                context.tr('YOUR COLLECTION'),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: colors.primary,
                  letterSpacing: 2,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                context.tr('Places to remember.'),
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text('${places.length} ${context.tr('saved places')}'),
              const SizedBox(height: 18),
              ...places.map(
                (place) => PlaceCard(
                  place: place,
                  isFavorite: true,
                  favoriteEnabled: !_busyIds.contains(place.id),
                  onFavorite: () async {
                    if (_busyIds.contains(place.id)) return;
                    setState(() => _busyIds.add(place.id));
                    try {
                      await _service.remove(uid, place.id);
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              context.tr(
                                'Could not remove this place. Please retry.',
                              ),
                            ),
                          ),
                        );
                      }
                    } finally {
                      if (mounted) setState(() => _busyIds.remove(place.id));
                    }
                  },
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DestinationDetailsScreen(place: place),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
