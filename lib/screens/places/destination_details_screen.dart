import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/place_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/favorites_service.dart';
import '../weather/weather_screen.dart';

class DestinationDetailsScreen extends StatefulWidget {
  final PlaceModel place;
  const DestinationDetailsScreen({super.key, required this.place});
  @override
  State<DestinationDetailsScreen> createState() => _DestinationDetailsScreenState();
}
class _DestinationDetailsScreenState extends State<DestinationDetailsScreen> {
  final _service = FavoritesService();
  bool _saved = false;
  bool _checking = true;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _checkSaved();
  }
  Future<void> _checkSaved() async {
    final uid = context.read<AuthProvider>().uid;
    if (uid == null) { if (mounted) setState(() => _checking = false); return; }
    try {
      final saved = await _service.contains(uid, widget.place.id);
      if (mounted) setState(() { _saved = saved; _checking = false; });
    } catch (_) { if (mounted) setState(() => _checking = false); }
  }
  Future<void> _toggleFavorite() async {
    final uid = context.read<AuthProvider>().uid;
    if (uid == null || _busy) return;
    setState(() => _busy = true);
    try {
      if (_saved) { await _service.remove(uid, widget.place.id); }
      else { await _service.add(uid, widget.place); }
      if (mounted) setState(() => _saved = !_saved);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update favorites. Please retry.')));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) {
    final place = widget.place;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverAppBar(expandedHeight: 260, pinned: true, foregroundColor: Colors.white,
          flexibleSpace: FlexibleSpaceBar(background: Container(
            decoration: BoxDecoration(gradient: LinearGradient(
              colors: [colors.primary, colors.secondary], begin: Alignment.topLeft, end: Alignment.bottomRight)),
            child: Center(child: Icon(_placeIcon(place.category), size: 100, color: Colors.white.withValues(alpha: .9))),
          )),
          actions: [IconButton(onPressed: _checking || _busy ? null : _toggleFavorite,
            icon: Icon(_saved ? Icons.favorite : Icons.favorite_border, color: Colors.white))]),
        SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(22), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(place.categoryLabel.toUpperCase(), style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: colors.primary, letterSpacing: 2, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(place.name, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Row(children: [
              Icon(Icons.location_on_outlined, color: colors.secondary),
              const SizedBox(width: 6),
              Expanded(child: Text(place.address ?? '${place.latitude.toStringAsFixed(4)}, ${place.longitude.toStringAsFixed(4)}')),
            ]),
            const SizedBox(height: 22),
            Text('A little more about this place', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Add this spot to your travel wishlist and keep it close while planning your next adventure. TripMate brings your discoveries together in one simple place.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.55)),
            const SizedBox(height: 18),
            Card(child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
              Icon(Icons.pin_drop_outlined, color: colors.primary, size: 28),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Coordinates', style: TextStyle(fontWeight: FontWeight.bold)),
                Text('${place.latitude.toStringAsFixed(5)}, ${place.longitude.toStringAsFixed(5)}'),
              ])),
              IconButton(onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Coordinates are ready to use in your itinerary.')));
              }, icon: const Icon(Icons.copy_outlined)),
            ]))),
            const SizedBox(height: 12),
            FilledButton.icon(onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => WeatherScreen(initialCity: place.name, latitude: place.latitude, longitude: place.longitude))),
              icon: const Icon(Icons.cloud_outlined), label: const Text('Check travel weather')),
            const SizedBox(height: 10),
            OutlinedButton.icon(onPressed: _toggleFavorite,
              icon: Icon(_saved ? Icons.favorite : Icons.favorite_border),
              label: Text(_saved ? 'Saved to favorites' : 'Save to favorites')),
          ],
        ))),
      ]),
    );
  }
}
IconData _placeIcon(String category) {
  switch (category) {
    case 'museum': return Icons.account_balance_rounded;
    case 'park': return Icons.park_rounded;
    case 'restaurant': return Icons.restaurant_rounded;
    case 'viewpoint': return Icons.landscape_rounded;
    default: return Icons.explore_rounded;
  }
}
