import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:jitsi_meet_flutter_sdk/jitsi_meet_flutter_sdk.dart';

import '../../models/trip_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/group_service.dart';
import 'groups_screen.dart';

class GroupChatScreen extends StatefulWidget {
  const GroupChatScreen({super.key, required this.trip});
  final Trip trip;
  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  final service = GroupService();
  final meeting = JitsiMeet();
  final input = TextEditingController();
  late final messages = service.messages(widget.trip.id);
  late final participants = service.participants(widget.trip.id);
  bool sending = false;
  bool calling = false;

  @override
  void initState() {
    super.initState();
    final uid = context.read<AuthProvider>().uid!;
    service
        .publishProfile(widget.trip.id, uid)
        .then<void>((_) {}, onError: (Object _) {});
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void notice(String en, String ar) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr2(context, en, ar))));
    }
  }

  Future<void> send() async {
    final text = input.text.trim();
    if (sending || text.isEmpty) return;
    setState(() => sending = true);
    try {
      await service.send(
        widget.trip.id,
        context.read<AuthProvider>().uid!,
        text,
      );
      if (mounted && input.text.trim() == text) input.clear();
    } catch (_) {
      notice(
        'Could not send. Please retry.',
        'تعذر إرسال الرسالة. حاول مرة أخرى.',
      );
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> call({required bool video}) async {
    if (calling) return;
    setState(() => calling = true);
    try {
      final uid = context.read<AuthProvider>().uid!;
      final name = await service.publishProfile(widget.trip.id, uid);
      final room = await service.callRoom(widget.trip.id);
      if (!mounted) return;
      final response = await meeting.join(
        JitsiMeetConferenceOptions(
          serverURL: 'https://meet.jit.si',
          room: room,
          userInfo: JitsiMeetUserInfo(displayName: name),
          configOverrides: {
            'startWithAudioMuted': false,
            'startWithVideoMuted': !video,
          },
          featureFlags: {'invite.enabled': false, 'chat.enabled': false},
        ),
        JitsiMeetEventListener(
          conferenceTerminated: (_, error) {
            if (error != null) {
              notice('Call ended with an error.', 'تعذر استمرار المكالمة.');
            }
          },
        ),
      );
      if (!response.isSuccess) throw StateError('Call unavailable');
    } catch (_) {
      notice(
        'Could not open the call. Please retry.',
        'تعذر فتح المكالمة. حاول مرة أخرى.',
      );
    } finally {
      if (mounted) setState(() => calling = false);
    }
  }

  Widget avatar(Map<String, dynamic>? profile, String name) {
    ImageProvider? image;
    try {
      final data = profile?['photoData'] as String?;
      final url = profile?['photoUrl'] as String?;
      if (data != null && data.isNotEmpty) {
        image = MemoryImage(base64Decode(data));
      } else if (url != null && url.startsWith('https://')) {
        image = NetworkImage(url);
      }
    } catch (_) {}
    return CircleAvatar(
      radius: 19,
      foregroundImage: image,
      onForegroundImageError: image == null ? null : (_, _) {},
      child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthProvider>().uid;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.trip.name),
        actions: [
          IconButton(
            tooltip: tr2(context, 'Voice call', 'مكالمة صوتية'),
            icon: const Icon(Icons.call_outlined),
            onPressed: calling ? null : () => call(video: false),
          ),
          IconButton(
            tooltip: tr2(context, 'Video call', 'مكالمة فيديو'),
            icon: const Icon(Icons.videocam_outlined),
            onPressed: calling ? null : () => call(video: true),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder(
                stream: participants,
                builder: (context, profiles) {
                  final byUid = {
                    for (final doc in profiles.data?.docs ?? [])
                      doc.id: doc.data(),
                  };
                  return StreamBuilder(
                    stream: messages,
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return Center(
                          child: Text(
                            tr2(
                              context,
                              'Cannot load messages. Check connection and group access.',
                              'تعذر تحميل الرسائل. تحقق من الاتصال والعضوية.',
                            ),
                          ),
                        );
                      }
                      if (!snap.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final docs = snap.data!.docs;
                      if (docs.isEmpty) {
                        return Center(
                          child: Text(
                            tr2(
                              context,
                              'No messages yet. Say hello!',
                              'لا توجد رسائل بعد. ابدأ المحادثة!',
                            ),
                          ),
                        );
                      }
                      return ListView.builder(
                        reverse: true,
                        padding: const EdgeInsets.all(12),
                        itemCount: docs.length,
                        itemBuilder: (context, i) {
                          final m = docs[i].data();
                          final me = m['uid'] == uid;
                          final profile = byUid[m['uid']];
                          final name =
                              (profile?['name'] ?? m['name'] ?? 'Traveler')
                                  .toString();
                          final stamp = m['createdAt'];
                          final time = stamp is Timestamp
                              ? MaterialLocalizations.of(context)
                                    .formatTimeOfDay(
                                      TimeOfDay.fromDateTime(stamp.toDate()),
                                    )
                              : '';
                          final bubble = Flexible(
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: me
                                    ? colors.primaryContainer
                                    : colors.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    me
                                        ? '$name · ${tr2(context, 'You', 'أنت')}'
                                        : name,
                                    style: TextStyle(
                                      color: colors.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text('${m['text']}'),
                                  if (time.isNotEmpty)
                                    Text(
                                      time,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall,
                                    ),
                                ],
                              ),
                            ),
                          );
                          return Row(
                            mainAxisAlignment: me
                                ? MainAxisAlignment.end
                                : MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: me
                                ? [
                                    bubble,
                                    const SizedBox(width: 8),
                                    avatar(profile, name),
                                  ]
                                : [
                                    avatar(profile, name),
                                    const SizedBox(width: 8),
                                    bubble,
                                  ],
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: input,
                      maxLength: 1000,
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: tr2(context, 'Message', 'اكتب رسالة'),
                      ),
                    ),
                  ),
                  IconButton.filled(
                    icon: sending
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded),
                    onPressed: sending ? null : send,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
