import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ai_service.dart';

/// 🤖 Notifier برای چت AI — خارج از lifecycle صفحه
class AiChatNotifier {
  AiChatNotifier._();
  static final AiChatNotifier instance = AiChatNotifier._();

  final ValueNotifier<List<Map<String, String>>> messages = ValueNotifier([]);
  final ValueNotifier<bool> isWaiting = ValueNotifier(false);
  final ValueNotifier<bool> showTypingBubble = ValueNotifier(false);

  final AiService _aiService = AiService();
  StreamSubscription<String>? _sub;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    final prefs = await SharedPreferences.getInstance();
    final chatStr = prefs.getString('chatHistory') ?? '[]';
    final data = jsonDecode(chatStr) as List<dynamic>;
    messages.value = data
        .map((e) => Map<String, String>.from(e as Map))
        .toList();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final list = messages.value;
    final toSave =
        list.length > 10 ? list.sublist(list.length - 10) : list;
    await prefs.setString('chatHistory', jsonEncode(toSave));
  }

  Future<void> clear() async {
    await _sub?.cancel();
    _sub = null;
    messages.value = [];
    isWaiting.value = false;
    showTypingBubble.value = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('chatHistory');
  }

  void sendMessage({
    required String text,
    required String grade,
    required String userField,
  }) {
    if (text.trim().isEmpty || isWaiting.value) return;

    // ⚡ اضافه کردن پیام کاربر
    final list = [...messages.value, {'role': 'user', 'content': text}];
    messages.value = list;
    isWaiting.value = true;
    showTypingBubble.value = true;
    _save();

    // ⚡ history
    final historyAll = list.length > 2
        ? list.sublist(0, list.length - 2).map((m) => {
              'role': m['role'] == 'user' ? 'user' : 'assistant',
              'content': m['content'] ?? '',
            }).toList()
        : <Map<String, String>>[];
    final history = historyAll.length > 2
        ? historyAll.sublist(historyAll.length - 2)
        : historyAll;

    final buffer = StringBuffer();
    bool aiAdded = false;
    bool fromAI = false;

    _sub = _aiService
        .sendMessageStream(
          userMessage: text,
          grade: grade,
          field: userField,
          history: history,
        )
        .listen(
      (token) {
        if (token == '[[AI]]') {
          fromAI = true;
          return;
        }
        if (token == '[[READY]]') {
          fromAI = false;
          return;
        }

        if (!aiAdded) {
          messages.value = [
            ...messages.value,
            {'role': 'ai', 'content': ''},
          ];
          aiAdded = true;
          showTypingBubble.value = false;
        }
        buffer.write(token);
        final cur = [...messages.value];
        cur[cur.length - 1] = {
          'role': 'ai',
          'content': buffer.toString(),
        };
        messages.value = cur;
      },
      onError: (e) {
        print('❌ AI error: $e');
        isWaiting.value = false;
        showTypingBubble.value = false;
        _sub = null;
      },
      onDone: () async {
        await _save();
        if (fromAI) {
          await Future.delayed(const Duration(seconds: 7));
        }
        isWaiting.value = false;
        _sub = null;
      },
      cancelOnError: false,
    );
  }
}