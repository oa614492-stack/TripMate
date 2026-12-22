import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/favorites_service.dart';
import '../../widgets/place_card.dart';
import 'destination_details_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthProvider>().uid;
    final colors = Theme.of(context).colorScheme;
    if (uid == null) return const Center(child: Text('Sign in to see your saved places.'));
    return SafeArea(child: StreamBuilder(
      stream: FavoritesService().watchFavorites(uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text('Favorites could not be loaded. Check your connection and retry.'));
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        final places = snapshot.data ?? [];
        if (places.isEmpty) return Center(child: Padding(padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.favorite_border_rounded, size: 58, color: colors.primary),
            const SizedBox(height: 14),
            Text('Your travel wishlist is waiting', textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Save places you love from Explore and they will appear here.', textAlign: TextAlign.center),
          ])));
        return ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 28), children: [
          Text('YOUR COLLECTION', style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: colors.primary, letterSpacing: 2, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text('Places to remember.', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text('${places.length} saved ${places.length == 1 ? 'place' : 'places'}'),
          const SizedBox(height: 18),
          ...places.map((place) => PlaceCard(place: place, isFavorite: true,
            onFavorite: () async {
              try { await FavoritesService().remove(uid, place.id); }
              catch (_) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Could not remove this place. Please retry.')));
              }
            },
            onTap: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => DestinationDetailsScreen(place: place))))),
        ]);
      },
    ));
  }
}
