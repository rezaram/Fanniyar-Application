import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'predefined_answers.dart';

class AiService {
  final http.Client _client = http.Client();
  static const String _baseUrl =
      'https://api.z.ai/api/paas/v4/chat/completions';

  static const String _apiKey =
      '4d1f86e2500848fea90bcf2a9b09025d.stYCNxSmvXPq3yow';

  static const String _model = 'glm-4.5-flash';

  // ============ پرامپت سیستمی ============
String _buildSystemPrompt(String grade, String field) {
  return 'به فارسی و کوتاه جواب بده';
}

  // ============ ارسال پیام (غیر استریم) ============
  Future<String> sendMessage({
    required String userMessage,
    required String grade,
    required String field,
    List<Map<String, String>> history = const [],
  }) async {
    try {
      final systemPrompt = _buildSystemPrompt(grade, field);

      final messages = <Map<String, String>>[
        {'role': 'system', 'content': systemPrompt},
        ...history,
        {'role': 'user', 'content': userMessage},
      ];

      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
          'User-Agent': 'StudyApp/1.0',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'model': _model,
          'messages': messages,
          'max_tokens': 1200,
        }),
      ).timeout(const Duration(seconds: 120));

      print('📊 کد وضعیت: ${response.statusCode}');
      print('📊 پاسخ: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        final message = data['choices'][0]['message'];
        final content = message['content']?.toString() ?? '';
        final reasoning = message['reasoning_content']?.toString() ?? '';
        return content.isNotEmpty ? content.trim() : reasoning.trim();
      }

      return 'خطا در ارتباط با سرور (کد ${response.statusCode})';
    } catch (e) {
      print('❌ خطا: $e');
      return 'مشکلی پیش اومد: $e';
    }
  }

  // ============ ارسال پیام (استریم با کش) ============
    Stream<String> sendMessageStream({
    required String userMessage,
    required String grade,
    required String field,
    List<Map<String, String>> history = const [],
  }) async* {
        // ۱. چک کردن سوالات آماده (با تأخیر طبیعی)
    final quick = PredefinedAnswers.findAnswer(userMessage);
    if (quick != null) {
      print('✅ از سوالات آماده');
      await Future.delayed(const Duration(seconds: 1)); // ← تأخیر ۱ ثانیه
      yield quick;
      yield '[[READY]]';
      return;
    }

    // ۲. چک کردن کش معمولی (بدون وقفه)
    // ۲. چک کردن کش معمولی (با تأخیر طبیعی)
    final prefs = await SharedPreferences.getInstance();
    final cacheKey = '$grade|$field|$userMessage';
    final cached = prefs.getString(cacheKey);
    if (cached != null) {
      print('✅ از کش');
      await Future.delayed(const Duration(seconds: 1)); // ← تأخیر ۱ ثانیه
      yield cached;
      yield '[[READY]]';
      return;
    }

    // ۳. اگه توی کش نبود، برو سراغ AI
    try {
      final systemPrompt = _buildSystemPrompt(grade, field);
      final messages = <Map<String, String>>[
        {'role': 'system', 'content': systemPrompt},
        ...history,
        {'role': 'user', 'content': userMessage},
      ];

      final request = http.Request('POST', Uri.parse(_baseUrl));
      request.headers.addAll({
        'Authorization': 'Bearer $_apiKey',
        'Content-Type': 'application/json',
        'User-Agent': 'StudyApp/1.0',
        'Accept': 'application/json',
      });
      request.body = jsonEncode({
        'model': _model,
        'messages': messages,
        'stream': true,
        'max_tokens': 1200,
      });

      final response = await _client.send(request);

      if (response.statusCode != 200) {
        yield 'خطا در ارتباط با سرور (کد ${response.statusCode})';
        yield '[[AI]]'; // ← از AI اومده
        return;
      }

      final stream = response.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter());

      final buffer = StringBuffer();

      await for (final line in stream) {
        if (line.startsWith('data: ')) {
          final data = line.substring(6);
          if (data == '[DONE]') break;

          try {
            final json = jsonDecode(data);
            final delta = json['choices'][0]['delta'];
            final content = delta['content'];
            if (content != null && content.isNotEmpty) {
              buffer.write(content);
              yield content;
            }
          } catch (e) {
            // نادیده گرفتن تکه‌های ناقص
          }
        }
      }

      yield '[[AI]]'; // ← از AI اومده

      // ۴. ذخیره جواب توی SharedPreferences
      final finalAnswer = buffer.toString().trim();
      if (finalAnswer.isNotEmpty) {
        await prefs.setString(cacheKey, finalAnswer);
        print('✅ جواب توی کش ذخیره شد');
      }
    } catch (e) {
      print('❌ خطای استریم: $e');
      yield 'مشکلی پیش اومد: $e';
      yield '[[AI]]';
    }
  }

  void dispose() {
    _client.close();
  }
}
