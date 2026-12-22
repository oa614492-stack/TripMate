import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../services/app_config.dart';
import '../../services/user_service.dart';
import '../../widgets/strings.dart';
import '../groups/groups_screen.dart';
import '../ai/ai_screen.dart';
import '../places/explore_screen.dart';
import '../places/favorites_screen.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_screen.dart';
import '../trips/trips_screen.dart';
import '../trips/trip_catalog.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int index = 0;
  String? _selectedCity;
  StreamSubscription<RemoteMessage>? messages;
  late final Stream<AppUser?> profile;

  static const _cities = [
    ('Paris, France', 'Paris', Icons.account_balance),
    ('Tokyo, Japan', 'Tokyo', Icons.temple_buddhist),
    ('Rome, Italy', 'Rome', Icons.account_balance_outlined),
    ('Cairo, Egypt', 'Cairo', Icons.landscape),
    ('London, United Kingdom', 'London', Icons.castle),
    ('Istanbul, Türkiye', 'Istanbul', Icons.mosque),
  ];

  @override
  void initState() {
    super.initState();
    final uid = context.read<AuthProvider>().uid!;
    profile = UserService().watchUser(uid);
    if (!AppConfig.useEmulators) {
      context
          .read<AuthProvider>()
          .notifications
          .isEnabled(uid)
          .catchError((Object _) => false);
      messages = FirebaseMessaging.onMessage.listen((message) {
        if (mounted && message.notification != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                message.notification!.body ??
                    context.tr('New TripMate notification'),
              ),
            ),
          );
        }
      });
    }
  }

  @override
  void dispose() {
    messages?.cancel();
    super.dispose();
  }

  void _explore(String city) {
    setState(() {
      _selectedCity = city;
      index = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('TripMate'),
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: tr2(context, 'Group trips', 'رحلات المجموعة'),
            icon: const Icon(Icons.groups_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const GroupsScreen()),
            ),
          ),
          IconButton(
            tooltip: context.tr('Settings'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: index == 5 ? 1 : 0,
          children: [
            switch (index) {
              1 => ExploreScreen(initialCity: _selectedCity),
              2 => const FavoritesScreen(),
              3 => const TripsScreen(),
              4 => const ProfileScreen(),
              5 => const SizedBox.shrink(),
              _ => _homeContent(user),
            },
            const AiScreen(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (value) => setState(() {
          _selectedCity = null;
          index = value;
        }),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: context.tr('Home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.explore_outlined),
            selectedIcon: const Icon(Icons.explore),
            label: context.tr('Explore'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.favorite_border),
            selectedIcon: const Icon(Icons.favorite),
            label: context.tr('Favorites'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.luggage_outlined),
            selectedIcon: const Icon(Icons.luggage),
            label: context.tr('Trips'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: context.tr('Profile'),
          ),
          const NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'AI',
          ),
        ],
      ),
    );
  }

  Widget _homeContent(User user) {
    final colors = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
      children: [
        StreamBuilder<AppUser?>(
          stream: profile,
          builder: (context, snapshot) => Text(
            '${context.tr('Hello')}, ${snapshot.data?.name ?? user.displayName ?? context.tr('traveler')}!',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          context.tr(
            'Explore destinations around the world, save your favorite places, and plan your next trip.',
          ),
        ),
        const SizedBox(height: 20),
        const TripCatalog(),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              colors: [colors.primary, colors.primary.withValues(alpha: .72)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.travel_explore, color: Colors.white, size: 38),
              const SizedBox(height: 14),
              Text(
                context.tr('Plan smarter, travel further.'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.tr(
                  'Explore destinations around the world, save your favorite places, and plan your next trip.',
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),
              FilledButton.tonalIcon(
                onPressed: () => _explore(''),
                icon: const Icon(Icons.explore_outlined),
                label: Text(context.tr('Explore destinations')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const SizedBox(height: 22),
        Text(
          context.tr('Popular destinations'),
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 142,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _cities.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final city = _cities[i];
              return SizedBox(
                width: 142,
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _explore(city.$1),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(city.$3, size: 32, color: colors.primary),
                          Text(
                            context.tr(city.$2),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            context.tr('Explore now'),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: colors.primary),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
