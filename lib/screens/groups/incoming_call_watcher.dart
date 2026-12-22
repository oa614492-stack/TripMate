import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/trip_model.dart';
import '../../providers/trip_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/app_config.dart';
import 'group_chat_screen.dart';
import '../../services/call_service.dart';
import 'group_call_screen.dart';
import 'groups_screen.dart';

/// Watches the signed-in user's groups while the app is open.
class IncomingCallWatcher extends StatefulWidget {
  const IncomingCallWatcher({
    super.key,
    required this.uid,
    required this.child,
  });
  final String uid;
  final Widget child;

  @override
  State<IncomingCallWatcher> createState() => _IncomingCallWatcherState();
}

class _IncomingCallWatcherState extends State<IncomingCallWatcher> {
  final _service = CallService();
  final _subscriptions = <String, StreamSubscription<GroupCall?>>{};
  final _seen = <String>{};
  bool _prompt = false;
  StreamSubscription<RemoteMessage>? _pushTaps;
  String? _pendingTrip;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    if (!AppConfig.useEmulators) {
      _pushTaps = FirebaseMessaging.onMessageOpenedApp.listen(_onPush);
      FirebaseMessaging.instance
          .getInitialMessage()
          .then((message) {
            if (mounted && message != null) _onPush(message);
          })
          .catchError((Object _) {});
    }
  }

  void _onPush(RemoteMessage message) {
    if (!mounted || message.data['recipient'] != widget.uid) return;
    final id = message.data['tripId'];
    if (id is! String || id.isEmpty) return;
    _pendingTrip = id;
    _openPending();
  }

  void _openPending() {
    if (_pendingTrip == null || _opening || !mounted) return;
    final provider = context.read<TripProvider>();
    if (provider.catalogLoading ||
        provider.bookingsLoading ||
        provider.catalogError != null ||
        provider.bookingError != null) {
      return;
    }
    final id = _pendingTrip!;
    final matches = provider.catalog.where(
      (t) =>
          t.id == id &&
          (t.ownerId == widget.uid || provider.bookingFor(t.id) != null),
    );
    if (matches.isEmpty) return;
    final trip = matches.first;
    _pendingTrip = null;
    _opening = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        await Navigator.of(context, rootNavigator: true).push<void>(
          MaterialPageRoute(builder: (_) => GroupChatScreen(trip: trip)),
        );
      } finally {
        _opening = false;
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final trips = context.watch<TripProvider>();
    final groups = {
      for (final t in trips.catalog)
        if (t.ownerId == widget.uid || trips.bookingFor(t.id) != null) t.id: t,
    };
    if (!trips.catalogLoading &&
        !trips.bookingsLoading &&
        trips.catalogError == null &&
        trips.bookingError == null &&
        !AppConfig.useEmulators) {
      context.read<AuthProvider>().notifications.setGroups(
        widget.uid,
        groups.keys,
      );
      _openPending();
    }
    for (final id in _subscriptions.keys.toList()) {
      if (!groups.containsKey(id)) {
        unawaited(_subscriptions.remove(id)?.cancel());
      }
    }
    for (final entry in groups.entries) {
      _subscriptions.putIfAbsent(
        entry.key,
        () => _service.watch(entry.key).listen((call) {
          if (call == null ||
              call.caller == widget.uid ||
              !call.active ||
              !call.ringing) {
            return;
          }
          final key = '${entry.key}/${call.id}';
          if (!_seen.add(key)) return;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) unawaited(_show(entry.value, call));
          });
          WidgetsBinding.instance.ensureVisualUpdate();
        }, onError: (Object _) {}),
      );
    }
  }

  Future<void> _show(Trip trip, GroupCall call) async {
    if (_prompt ||
        CallService.busy ||
        !call.ringing ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    _prompt = true;
    unawaited(HapticFeedback.mediumImpact());
    try {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          icon: Icon(
            call.video ? Icons.videocam_rounded : Icons.call_rounded,
            size: 40,
          ),
          title: Text(
            tr2(
              dialog,
              call.video ? 'Incoming video call' : 'Incoming voice call',
              call.video ? 'مكالمة فيديو واردة' : 'مكالمة صوتية واردة',
            ),
          ),
          content: Text(trip.name),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(tr2(dialog, 'Decline', 'رفض')),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(dialog, true),
              icon: const Icon(Icons.call),
              label: Text(tr2(dialog, 'Accept', 'قبول')),
            ),
          ],
        ),
      );
      if (accepted == true && mounted && call.active) {
        await GroupCallScreen.open(
          context,
          trip,
          video: call.video,
          incoming: call,
        );
      }
    } finally {
      _prompt = false;
    }
  }

  @override
  void dispose() {
    unawaited(_pushTaps?.cancel());
    for (final sub in _subscriptions.values) {
      unawaited(sub.cancel());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
