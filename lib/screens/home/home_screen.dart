import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../services/app_config.dart';
import '../../models/app_user.dart';
import '../../services/user_service.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_screen.dart';
import '../places/explore_screen.dart';
import '../places/favorites_screen.dart';
import '../../widgets/strings.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int index = 0;
  StreamSubscription<RemoteMessage>? messages;
  late final Stream<AppUser?> profile;
  @override
  void initState() {
    super.initState();
    profile = UserService().watchUser(context.read<AuthProvider>().uid!);
    if (!AppConfig.useEmulators) {
      context
          .read<AuthProvider>()
          .notifications
          .isEnabled(context.read<AuthProvider>().uid!)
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

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user!;
    return Scaffold(
      appBar: AppBar(
        title: const Text('TripMate'),
        centerTitle: false,
        actions: [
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
        child: switch (index) {
          1 => const ExploreScreen(),
          2 => const FavoritesScreen(),
          3 => const ProfileScreen(),
          _ => ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  StreamBuilder<AppUser?>(
                    stream: profile,
                    builder: (context, snapshot) => Text(
                      '${context.tr('Hello')}, ${snapshot.data?.name ?? user.displayName ?? context.tr('traveler')}!',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr('Ready for your next trip?'),
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 36,
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .secondaryContainer,
                          foregroundColor: Theme.of(context)
                              .colorScheme
                              .onSecondaryContainer,
                          child: const Icon(Icons.explore_outlined, size: 44),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          context.tr('Your travel companion'),
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          context.tr(
                            'Manage your account and get ready to explore new destinations.',
                          ),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton(
                          onPressed: () => setState(() => index = 3),
                          child: Text(context.tr('View my profile')),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
        },
      ),
      // Team members add their own feature destinations here as they integrate their screens.
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (value) => setState(() => index = value),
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
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: context.tr('Profile'),
          ),
        ],
      ),
    );
  }
}
