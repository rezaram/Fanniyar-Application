import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class MathDescriptionBlock extends StatefulWidget {
  final String text;
  final double fontSize;
  final Color? textColor;

  const MathDescriptionBlock({
    super.key,
    required this.text,
    this.fontSize = 13.5,
    this.textColor,
  });

  @override
  State<MathDescriptionBlock> createState() => _MathDescriptionBlockState();
}

class _MathDescriptionBlockState extends State<MathDescriptionBlock> {
  late final WebViewController _controller;
  double _height = 100;

  @override
  void initState() {
    super.initState();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..addJavaScriptChannel(
        'HeightChannel',
        onMessageReceived: (msg) {
          final h = double.tryParse(msg.message) ?? _height;
          if (mounted && (h - _height).abs() > 2) {
            setState(() => _height = h);
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) => _render(),
        ),
      )
      ..loadFlutterAsset('assets/math_block.html');
  }

  void _render() {
    final segments = _splitSegments(widget.text);
    final json = jsonEncode(segments);
    final color = _colorToCss(widget.textColor ?? Colors.black);

    _controller.runJavaScript('''
      document.body.style.fontSize = '${widget.fontSize}px';
      document.body.style.color = '$color';
      renderSegments($json);
    ''');
  }

  // ⚡ تقسیم متن به قطعات متن/فرمول
  List<Map<String, String>> _splitSegments(String source) {
    final result = <Map<String, String>>[];
    final pattern = RegExp(r'\$\$(.+?)\$\$|\$(.+?)\$', dotAll: true);

    int lastEnd = 0;
    for (final m in pattern.allMatches(source)) {
      if (m.start > lastEnd) {
        final t = source.substring(lastEnd, m.start);
        if (t.isNotEmpty) {
          result.add({'type': 'text', 'content': t});
        }
      }
      final math = m.group(1) ?? m.group(2) ?? '';
      if (math.isNotEmpty) {
        result.add({'type': 'math', 'content': math});
      }
      lastEnd = m.end;
    }
    if (lastEnd < source.length) {
      final t = source.substring(lastEnd);
      if (t.isNotEmpty) {
        result.add({'type': 'text', 'content': t});
      }
    }
    if (result.isEmpty) {
      result.add({'type': 'text', 'content': source});
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: _height,
      child: WebViewWidget(controller: _controller),
    );
  }

  String _colorToCss(Color c) {
    final r = (c.r * 255).toInt();
    final g = (c.g * 255).toInt();
    final b = (c.b * 255).toInt();
    return 'rgba($r,$g,$b,${c.a})';
  }
}