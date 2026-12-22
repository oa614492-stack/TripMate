import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/place_model.dart';
import '../../providers/places_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/favorites_service.dart';
import '../../widgets/place_card.dart';
import '../../widgets/strings.dart';
import '../weather/weather_screen.dart';
import 'destination_details_screen.dart';

class ExploreScreen extends StatefulWidget {
  final String? initialCity;
  const ExploreScreen({super.key, this.initialCity});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  late final TextEditingController _cityController;
  final _favorites = FavoritesService();
  final Set<String> _busyIds = {};
  Stream<List<PlaceModel>>? _favoriteStream;
  String _category = 'all';
  bool _started = false;

  static const _destinations = [
    ('Paris, France', 'Paris'),
    ('Tokyo, Japan', 'Tokyo'),
    ('Rome, Italy', 'Rome'),
    ('London, United Kingdom', 'London'),
    ('New York, USA', 'New York'),
    ('Istanbul, Türkiye', 'Istanbul'),
    ('Dubai, UAE', 'Dubai'),
    ('Cairo, Egypt', 'Cairo'),
  ];

  final _categories = const [
    ('all', 'For you', Icons.auto_awesome),
    ('museum', 'Museums', Icons.museum_outlined),
    ('park', 'Parks', Icons.park_outlined),
    ('restaurant', 'Food', Icons.restaurant_outlined),
    ('viewpoint', 'Views', Icons.landscape_outlined),
  ];

  @override
  void initState() {
    super.initState();
    final provider = context.read<PlacesProvider>();
    _category = provider.category;
    _cityController = TextEditingController(
      text: widget.initialCity ?? provider.city,
    );
    final uid = context.read<AuthProvider>().uid;
    if (uid != null) _favoriteStream = _favorites.watchFavorites(uid);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      final provider = context.read<PlacesProvider>();
      final initialCity = widget.initialCity?.trim() ?? '';
      if (initialCity.isNotEmpty || provider.city.isEmpty) {
        final city = initialCity.isNotEmpty ? initialCity : 'Cairo, Egypt';
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _cityController.text = city;
            context.read<PlacesProvider>().search(
              cityName: city,
              selectedCategory: _category,
            );
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _search([String? city]) async {
    final value = (city ?? _cityController.text).trim();
    if (value.isEmpty) {
      context.read<PlacesProvider>().clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('Enter a city or destination to explore.')),
        ),
      );
      return;
    }
    _cityController.text = value;
    FocusScope.of(context).unfocus();
    await context.read<PlacesProvider>().search(
      cityName: value,
      selectedCategory: _category,
    );
  }

  Future<void> _openPlace(PlaceModel place) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DestinationDetailsScreen(place: place)),
    );
  }

  Future<void> _toggleFavorite(
    String uid,
    PlaceModel place,
    bool wasSaved,
  ) async {
    if (_busyIds.contains(place.id)) return;
    setState(() => _busyIds.add(place.id));
    try {
      if (wasSaved) {
        await _favorites.remove(uid, place.id);
      } else {
        await _favorites.add(uid, place);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
              wasSaved ? 'Removed from favorites' : 'Added to favorites',
            ),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr('Could not update favorites. Please retry.'),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busyIds.remove(place.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlacesProvider>();
    final uid = context.watch<AuthProvider>().uid;
    final colors = Theme.of(context).colorScheme;
    final hasResults = provider.city.isNotEmpty;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: hasResults
            ? () => provider.search(
                cityName: _cityController.text,
                selectedCategory: _category,
              )
            : () async {},
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('DISCOVER THE WORLD'),
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: colors.primary,
                              letterSpacing: 2,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        context.tr('Find your next escape.'),
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: context.tr('Weather'),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const WeatherScreen()),
                  ),
                  icon: const Icon(Icons.cloud_outlined),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('Where do you want to go?'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: colors.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _cityController,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (_) => _search(),
                          decoration: InputDecoration(
                            hintText: context.tr(
                              'Search any city in the world',
                            ),
                            prefixIcon: const Icon(Icons.location_on_outlined),
                            filled: true,
                            fillColor: colors.surface,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        onPressed: _search,
                        icon: const Icon(Icons.search),
                        style: IconButton.styleFrom(
                          backgroundColor: colors.secondaryContainer,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            ...[
              Text(
                context.tr('Popular destinations'),
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                context.tr(
                  'Choose a destination to discover real places nearby.',
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 9,
                runSpacing: 9,
                children: _destinations
                    .map(
                      (item) => ActionChip(
                        avatar: const Icon(Icons.public, size: 17),
                        label: Text(context.tr(item.$2)),
                        onPressed: () => _search(item.$1),
                      ),
                    )
                    .toList(),
              ),
            ],
            if (hasResults || provider.loading) ...[
              Text(
                context.tr('Explore by category'),
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 42,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: _categories.map((item) {
                    final selected = _category == item.$1;
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        selected: selected,
                        avatar: Icon(item.$3, size: 17),
                        label: Text(context.tr(item.$2)),
                        onSelected: (_) {
                          setState(() => _category = item.$1);
                          if (_cityController.text.trim().isNotEmpty) _search();
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${context.tr('Places near')} ${provider.city}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (!provider.loading && provider.error == null)
                    Text('${provider.places.length} ${context.tr('found')}'),
                ],
              ),
              const SizedBox(height: 12),
              if (provider.loading)
                const Padding(
                  padding: EdgeInsets.all(35),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (provider.error != null && provider.places.isEmpty)
                _MessageCard(
                  message: context.tr(provider.error!),
                  onRetry: _search,
                )
              else if (provider.places.isEmpty)
                _MessageCard(
                  message: context.tr(
                    'No places found. Try another city or category.',
                  ),
                  onRetry: _search,
                )
              else
                StreamBuilder<List<PlaceModel>>(
                  stream: _favoriteStream,
                  builder: (context, favoriteSnapshot) {
                    final savedIds = <String>{
                      for (final saved
                          in favoriteSnapshot.data ?? <PlaceModel>[])
                        saved.id,
                    };
                    final canSave =
                        uid != null &&
                        favoriteSnapshot.hasData &&
                        !favoriteSnapshot.hasError;
                    return Column(
                      children: [
                        if (provider.error != null)
                          _MessageCard(
                            message: context.tr(
                              'Showing previously loaded places. Retry to refresh.',
                            ),
                            onRetry: _search,
                          ),
                        if (favoriteSnapshot.hasError)
                          _MessageCard(
                            message: context.tr(
                              'Favorites could not be loaded. Check your connection and retry.',
                            ),
                            onRetry: () {
                              if (uid != null) {
                                setState(
                                  () => _favoriteStream = _favorites
                                      .watchFavorites(uid),
                                );
                              }
                            },
                          ),
                        ...provider.places.map(
                          (place) => PlaceCard(
                            place: place,
                            onTap: () => _openPlace(place),
                            isFavorite: savedIds.contains(place.id),
                            onFavorite: uid == null
                                ? null
                                : () => _toggleFavorite(
                                    uid,
                                    place,
                                    savedIds.contains(place.id),
                                  ),
                            favoriteEnabled:
                                canSave && !_busyIds.contains(place.id),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => launchUrl(Uri.https('www.geoapify.com')),
                child: Text(
                  context.tr(
                    'Powered by Geoapify · © OpenStreetMap contributors',
                  ),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colors.onSurfaceVariant),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _MessageCard({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Icon(Icons.travel_explore, size: 34),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: Text(context.tr('Retry')),
          ),
        ],
      ),
    ),
  );
}
