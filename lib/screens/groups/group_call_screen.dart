import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart' as lk;

import '../../models/trip_model.dart';
import '../../services/call_service.dart';
import 'groups_screen.dart';

class GroupCallScreen extends StatefulWidget {
  const GroupCallScreen({super.key, required this.trip, required this.call});
  final Trip trip;
  final GroupCall call;

  static Future<void> open(
    BuildContext context,
    Trip trip, {
    required bool video,
    GroupCall? incoming,
  }) async {
    if (CallService.busy) return;
    CallService.busy = true;
    final service = CallService();
    GroupCall? call;
    try {
      call = incoming ?? await service.startOrJoin(trip.id, video);
      if (!context.mounted) return;
      await Navigator.of(context, rootNavigator: true).push<void>(
        MaterialPageRoute(
          builder: (_) => GroupCallScreen(trip: trip, call: call!),
        ),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr2(
                context,
                'Could not start call. Please retry.',
                'تعذر بدء المكالمة. حاول مرة أخرى.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (call != null) {
        try {
          await service.end(trip.id, call).timeout(const Duration(seconds: 8));
        } catch (_) {}
      }
      CallService.busy = false;
    }
  }

  @override
  State<GroupCallScreen> createState() => _GroupCallScreenState();
}

class _GroupCallScreenState extends State<GroupCallScreen> {
  final _service = CallService();
  final _room = lk.Room();
  late final lk.EventsListener<lk.RoomEvent> _events;
  StreamSubscription<GroupCall?>? _subscription;
  StreamSubscription<User?>? _auth;
  Timer? _expiry;
  bool connecting = true;
  bool ending = false;
  bool mic = false;
  bool camera = false;
  bool toggling = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _events = _room.createListener()
      ..on<lk.RoomDisconnectedEvent>((_) {
        if (mounted && !connecting && !ending) {
          unawaited(_leave());
        }
      });
    _room.addListener(_refresh);
    final uid = FirebaseAuth.instance.currentUser?.uid;
    _auth = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user?.uid != uid) unawaited(_leave());
    });
    _subscription = _service
        .watch(widget.trip.id)
        .listen(
          (current) {
            if (current == null ||
                current.id != widget.call.id ||
                !current.active) {
              // A local server-timestamp write can temporarily be unresolved.
              if (!connecting) unawaited(_leave());
            }
          },
          onError: (Object _) {
            if (!connecting) unawaited(_leave());
          },
        );
    _expiry = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!widget.call.active && !connecting) unawaited(_leave());
    });
    unawaited(_connect());
  }

  void _refresh() {
    if (mounted && !ending) setState(() {});
  }

  Future<void> _connect() async {
    try {
      final ticket = await _service.token(widget.trip.id, widget.call);
      if (!mounted || ending) return;
      await _room.connect(ticket.url, ticket.token);
      if (!mounted || ending) {
        await _room.disconnect();
        return;
      }
      final local = _room.localParticipant!;
      try {
        await local.setMicrophoneEnabled(true);
        mic = local.isMicrophoneEnabled();
      } catch (_) {
        error = 'Microphone unavailable. Check permissions.';
      }
      if (widget.call.video && mounted && !ending) {
        try {
          await local.setCameraEnabled(true);
          camera = local.isCameraEnabled();
        } catch (_) {
          error = 'Camera unavailable. Check permissions.';
        }
      }
      if (!mounted || ending) return;
      setState(() => connecting = false);
    } catch (e) {
      if (!mounted || ending) return;
      setState(() {
        connecting = false;
        error = e is StateError ? e.message : 'Could not connect to the call.';
      });
    }
  }

  Future<void> _leave() async {
    if (!mounted || ending) return;
    ending = true;
    try {
      await _room.disconnect();
    } catch (_) {}
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _toggle(bool video) async {
    final local = _room.localParticipant;
    if (local == null || toggling || ending) return;
    setState(() => toggling = true);
    try {
      if (video) {
        await local.setCameraEnabled(!camera);
        camera = local.isCameraEnabled();
      } else {
        await local.setMicrophoneEnabled(!mic);
        mic = local.isMicrophoneEnabled();
      }
      error = null;
    } catch (_) {
      error = 'Could not change media. Check permissions.';
    } finally {
      if (mounted) setState(() => toggling = false);
    }
  }

  @override
  void dispose() {
    ending = true;
    _expiry?.cancel();
    unawaited(_subscription?.cancel());
    unawaited(_auth?.cancel());
    _room.removeListener(_refresh);
    unawaited(_cleanup());
    super.dispose();
  }

  Future<void> _cleanup() async {
    try {
      await _events.dispose();
      await _room.dispose();
    } catch (_) {}
  }

  Widget _person(lk.Participant p, bool local) {
    lk.VideoTrack? video;
    for (final pub in p.videoTrackPublications) {
      final track = pub.track;
      if (!pub.muted && track is lk.VideoTrack) {
        video = track;
        break;
      }
    }
    final name = p.name.isEmpty ? 'Traveler' : p.name;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: ColoredBox(
        color: const Color(0xff24364e),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (video != null)
              lk.VideoTrackRenderer(video)
            else
              Center(
                child: CircleAvatar(
                  radius: 32,
                  child: Text(
                    name.characters.first.toUpperCase(),
                    style: const TextStyle(fontSize: 26),
                  ),
                ),
              ),
            Align(
              alignment: Alignment.bottomLeft,
              child: Container(
                padding: const EdgeInsets.all(10),
                color: Colors.black54,
                child: Text(
                  local ? '$name (You)' : name,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
            if (!p.isMicrophoneEnabled())
              const Positioned(
                top: 10,
                right: 10,
                child: Icon(Icons.mic_off, color: Colors.white),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final local = _room.localParticipant;
    final people = <lk.Participant>[?local, ..._room.remoteParticipants.values];
    return PopScope(
      canPop: !connecting,
      child: Scaffold(
        backgroundColor: const Color(0xff122034),
        appBar: AppBar(title: Text(widget.trip.name)),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  connecting
                      ? 'Connecting...'
                      : _room.remoteParticipants.isEmpty
                      ? 'Waiting for group members...'
                      : '${people.length} in call',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(
                    error!,
                    style: const TextStyle(color: Colors.orangeAccent),
                  ),
                ),
              Expanded(
                child: connecting
                    ? const Center(child: CircularProgressIndicator())
                    : GridView.builder(
                        padding: const EdgeInsets.all(12),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: people.length > 2 ? 2 : 1,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: people.length == 1 ? 0.9 : 1.4,
                        ),
                        itemCount: people.length,
                        itemBuilder: (_, i) =>
                            _person(people[i], people[i] == local),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton.filled(
                      tooltip: mic ? 'Mute' : 'Unmute',
                      onPressed: local == null || connecting || toggling
                          ? null
                          : () => _toggle(false),
                      icon: Icon(mic ? Icons.mic : Icons.mic_off),
                    ),
                    IconButton.filled(
                      tooltip: camera ? 'Camera off' : 'Camera on',
                      onPressed: local == null || connecting || toggling
                          ? null
                          : () => _toggle(true),
                      icon: Icon(camera ? Icons.videocam : Icons.videocam_off),
                    ),
                    IconButton.filled(
                      style: IconButton.styleFrom(backgroundColor: Colors.red),
                      tooltip: 'End call',
                      onPressed: connecting ? null : _leave,
                      icon: const Icon(Icons.call_end, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
