import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/place_model.dart';
import '../../providers/places_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/favorites_service.dart';
import '../../widgets/place_card.dart';
import '../weather/weather_screen.dart';
import 'destination_details_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}
class _ExploreScreenState extends State<ExploreScreen> {
  final _cityController = TextEditingController(text: 'Alexandria');
  final _favorites = FavoritesService();
  String _category = 'all';
  bool _started = false;
  final _categories = const [
    ('all', 'For you', Icons.auto_awesome),
    ('museum', 'Museums', Icons.museum_outlined),
    ('park', 'Parks', Icons.park_outlined),
    ('restaurant', 'Food', Icons.restaurant_outlined),
    ('viewpoint', 'Views', Icons.landscape_outlined),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<PlacesProvider>().search(cityName: _cityController.text);
      });
    }
  }
  @override
  void dispose() { _cityController.dispose(); super.dispose(); }

  Future<void> _openPlace(PlaceModel place) async {
    await Navigator.push(context, MaterialPageRoute(
      builder: (_) => DestinationDetailsScreen(place: place)));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlacesProvider>();
    final uid = context.watch<AuthProvider>().uid;
    final colors = Theme.of(context).colorScheme;
    return SafeArea(child: RefreshIndicator(
      onRefresh: () => provider.search(cityName: _cityController.text, selectedCategory: _category),
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 28), children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('DISCOVER MORE', style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: colors.primary, letterSpacing: 2, fontWeight: FontWeight.bold)),
            const SizedBox(height: 5),
            Text('Find your next\nescape.', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
          ]),
          Container(decoration: BoxDecoration(color: colors.primaryContainer, shape: BoxShape.circle),
            child: IconButton(icon: const Icon(Icons.cloud_outlined), tooltip: 'Weather',
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WeatherScreen())))),
        ]),
        const SizedBox(height: 20),
        Container(padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: colors.primary, borderRadius: BorderRadius.circular(22)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Where to explore?', style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: colors.onPrimary, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: _cityController,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => provider.search(cityName: _cityController.text, selectedCategory: _category),
                decoration: InputDecoration(hintText: 'Enter a city', prefixIcon: const Icon(Icons.location_on_outlined),
                  filled: true, fillColor: colors.surface, contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)))),
              const SizedBox(width: 8),
              IconButton.filledTonal(onPressed: () => provider.search(cityName: _cityController.text, selectedCategory: _category),
                icon: const Icon(Icons.search), style: IconButton.styleFrom(backgroundColor: colors.secondaryContainer)),
            ]),
          ])),
        const SizedBox(height: 22),
        Text('Explore by mood', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        SizedBox(height: 42, child: ListView(scrollDirection: Axis.horizontal, children: _categories.map((item) {
          final selected = _category == item.$1;
          return Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(
            selected: selected, avatar: Icon(item.$3, size: 17),
            label: Text(item.$2), onSelected: (_) {
              setState(() => _category = item.$1);
              provider.search(cityName: _cityController.text, selectedCategory: _category);
            }));
        }).toList())),
        const SizedBox(height: 18),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Places near ${provider.city}', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          Text('${provider.places.length} found', style: Theme.of(context).textTheme.bodySmall),
        ]),
        const SizedBox(height: 12),
        if (provider.loading) const Padding(padding: EdgeInsets.all(35), child: Center(child: CircularProgressIndicator()))
        else if (provider.error != null) _MessageCard(message: provider.error!, onRetry: () => provider.search(cityName: _cityController.text, selectedCategory: _category))
        else if (provider.places.isEmpty) _MessageCard(message: 'No places found yet. Try another city or category.',
          onRetry: () => provider.search(cityName: _cityController.text, selectedCategory: _category))
        else ...provider.places.map((place) => PlaceCard(place: place,
          onTap: () => _openPlace(place),
          onFavorite: uid == null ? null : () async {
            try {
              final exists = await _favorites.contains(uid, place.id);
              if (exists) { await _favorites.remove(uid, place.id); }
              else { await _favorites.add(uid, place); }
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(exists ? 'Removed from favorites' : 'Added to favorites')));
            } catch (_) {
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Could not update favorites. Please retry.')));
            }
          })),
        const SizedBox(height: 10),
        Text('Place data © OpenStreetMap contributors', textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
      ]),
    ));
  }
}
class _MessageCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _MessageCard({required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(20),
    child: Column(children: [
      const Icon(Icons.travel_explore, size: 34),
      const SizedBox(height: 10), Text(message, textAlign: TextAlign.center),
      const SizedBox(height: 12), OutlinedButton.icon(onPressed: onRetry,
        icon: const Icon(Icons.refresh), label: const Text('Retry')),
    ])));
}
