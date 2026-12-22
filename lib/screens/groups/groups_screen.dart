import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/trip_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/trip_service.dart';
import 'group_chat_screen.dart';

String tr2(BuildContext c, String en, String ar) =>
    c.read<ThemeProvider>().arabic ? ar : en;

class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});
  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  late final String uid = context.read<AuthProvider>().uid!;
  late final catalog = TripService().watchCatalog();
  late final bookings = TripService().watchBookings(uid);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr2(context, 'Group trips', 'رحلات المجموعة'))),
    body: StreamBuilder(
      stream: catalog,
      builder: (context, trips) => StreamBuilder(
        stream: bookings,
        builder: (context, mine) {
          if (trips.hasError || mine.hasError) {
            return Center(
              child: Text(tr2(context, 'Could not load', 'تعذر التحميل')),
            );
          }
          if (!trips.hasData || !mine.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final joined = mine.data!.map((b) => b.tripId).toSet();
          final groups = trips.data!
              .where((t) => t.ownerId == uid || joined.contains(t.id))
              .toList();
          if (groups.isEmpty) {
            return Center(
              child: Text(
                tr2(
                  context,
                  'Create or join a trip to start',
                  'أنشئ رحلة أو انضم لواحدة',
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: groups.length,
            itemBuilder: (context, i) => _card(context, groups[i]),
          );
        },
      ),
    ),
  );

  Widget _card(BuildContext context, Trip trip) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: ListTile(
      contentPadding: const EdgeInsets.all(12),
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        child: const Icon(Icons.groups_rounded),
      ),
      title: Text(trip.name),
      subtitle: Text(
        '${trip.location}\n${tr2(context, 'Booked seats', 'المقاعد المحجوزة')}: '
        '${trip.bookedCount}/${trip.capacity}',
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => GroupChatScreen(trip: trip)),
      ),
    ),
  );
}
