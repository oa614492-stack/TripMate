import 'dart:async';
import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../providers/auth_provider.dart';
import '../../providers/trip_provider.dart';
import '../../services/ai_service.dart';
import '../groups/groups_screen.dart';

class AiScreen extends StatefulWidget {
  const AiScreen({super.key});
  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> {
  final input = TextEditingController();
  final ai = AiService();
  final List<Map<String, String>> messages = [];
  late final String key;
  bool loading = true;
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    key = 'tripmate_ai_${context.read<AuthProvider>().uid}';
    load();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final saved = jsonDecode(prefs.getString(key) ?? '[]') as List;
      messages.addAll(saved.map((m) => Map<String, String>.from(m as Map)));
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      key,
      jsonEncode(
        messages.length > 60
            ? messages.sublist(messages.length - 60)
            : messages,
      ),
    );
  }

  Future<void> ask(String value) async {
    final question = value.trim();
    if (loading || busy || question.isEmpty || question.length > 2000) return;
    final provider = context.read<TripProvider>();
    final catalog = List.of(provider.catalog);
    final catalogReady =
        !provider.catalogLoading && provider.catalogError == null;
    setState(() {
      busy = true;
      error = null;
      messages.add({'role': 'user', 'text': question});
      input.clear();
    });
    try {
      await save();
      final answer = await ai
          .ask(messages: messages, catalog: catalog, catalogReady: catalogReady)
          .timeout(const Duration(seconds: 65));
      messages.add({'role': 'model', 'text': answer});
      await save();
    } on FirebaseAIException catch (e) {
      if (mounted) {
        final reason = e.message.toLowerCase();
        if (reason.contains('quota') ||
            reason.contains('429') ||
            reason.contains('resource_exhausted')) {
          error = tr2(
            context,
            'Free quota reached or service busy. Try again later.',
            'تم الوصول للحد المجاني أو الخدمة مشغولة. حاول لاحقًا.',
          );
        } else if (reason.contains('app check') ||
            reason.contains('appcheck') ||
            reason.contains('403') ||
            reason.contains('permission') ||
            reason.contains('unauthenticated')) {
          error = tr2(
            context,
            'AI access denied. Check Firebase AI Logic and App Check registration.',
            'تعذر الوصول للمساعد. تحقق من تفعيل Firebase AI Logic وتسجيل App Check.',
          );
        } else if (reason.contains('not found') || reason.contains('404')) {
          error = tr2(
            context,
            'AI model or service not available. Check Gemini Developer API setup.',
            'نموذج الذكاء الاصطناعي غير متاح. تحقق من إعداد Gemini Developer API.',
          );
        } else {
          error = tr2(
            context,
            'Gemini could not answer. Check Firebase AI setup and connection.',
            'تعذر الحصول على رد من Gemini. تحقق من الإعدادات والاتصال.',
          );
        }
      }
    } on TimeoutException {
      if (mounted) {
        error = tr2(
          context,
          'Request timed out. Please retry.',
          'انتهت مهلة الطلب. حاول مرة أخرى.',
        );
      }
    } catch (_) {
      if (mounted) {
        error = tr2(
          context,
          'Could not get an answer. Please retry.',
          'تعذر الحصول على رد. حاول مرة أخرى.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        ListTile(
          leading: CircleAvatar(
            backgroundColor: colors.primaryContainer,
            child: const Icon(Icons.auto_awesome),
          ),
          title: const Text('TripMate AI'),
          subtitle: Text(
            tr2(
              context,
              'Your travel assistant · Gemini',
              'مساعدك في السفر · Gemini',
            ),
          ),
          trailing: IconButton(
            tooltip: tr2(context, 'Clear chat', 'مسح المحادثة'),
            icon: const Icon(Icons.delete_outline),
            onPressed: loading || busy || messages.isEmpty
                ? null
                : () async {
                    setState(() {
                      messages.clear();
                      error = null;
                    });
                    await save();
                  },
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : messages.isEmpty
              ? ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      tr2(
                        context,
                        'Where would you like to travel?',
                        'أين ترغب في السفر؟',
                      ),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                    for (final prompt in [
                      tr2(
                        context,
                        'Recommend available trips in Egypt',
                        'رشح لي رحلات متاحة في مصر',
                      ),
                      tr2(
                        context,
                        'Plan a 3-day trip to Cairo',
                        'خطط لرحلة ثلاثة أيام في القاهرة',
                      ),
                      tr2(
                        context,
                        'Suggest a budget-friendly beach holiday',
                        'اقترح رحلة شاطئية اقتصادية',
                      ),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: OutlinedButton(
                          onPressed: () => ask(prompt),
                          child: Text(prompt),
                        ),
                      ),
                  ],
                )
              : ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(12),
                  itemCount: messages.length + (busy ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (busy && index == 0) {
                      return const Padding(
                        padding: EdgeInsets.all(12),
                        child: LinearProgressIndicator(),
                      );
                    }
                    final message =
                        messages[messages.length - 1 - index + (busy ? 1 : 0)];
                    final me = message['role'] == 'user';
                    return Align(
                      alignment: me
                          ? AlignmentDirectional.centerEnd
                          : AlignmentDirectional.centerStart,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * .86,
                        ),
                        margin: const EdgeInsets.symmetric(vertical: 5),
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
                              me ? tr2(context, 'You', 'أنت') : 'TripMate AI',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: colors.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            SelectableText(message['text'] ?? ''),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(error!, style: TextStyle(color: colors.error)),
                ),
                TextButton(
                  onPressed: busy
                      ? null
                      : () {
                          if (messages.isNotEmpty &&
                              messages.last['role'] == 'user') {
                            final last = messages.removeLast()['text']!;
                            ask(last);
                          }
                        },
                  child: Text(tr2(context, 'Retry', 'إعادة المحاولة')),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: input,
                  maxLength: 2000,
                  maxLines: 3,
                  minLines: 1,
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: tr2(
                      context,
                      'Ask TripMate AI...',
                      'اسأل TripMate AI...',
                    ),
                  ),
                ),
              ),
              IconButton.filled(
                onPressed: busy || loading ? null : () => ask(input.text),
                icon: const Icon(Icons.send),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
