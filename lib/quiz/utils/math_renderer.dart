import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class MathRenderer extends StatefulWidget {
  final String latex;
  final double fontSize;
  final Color? textColor;

  const MathRenderer({
    super.key,
    required this.latex,
    this.fontSize = 15,
    this.textColor,
  });

  @override
  State<MathRenderer> createState() => _MathRendererState();
}

class _MathRendererState extends State<MathRenderer> {
  late final WebViewController _controller;
  double _height = 60;   // ⚡ ارتفاع پیش‌فرض

  @override
  void initState() {
    super.initState();
    _height = widget.fontSize * 3.5;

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
          onPageFinished: (_) => _renderFormula(),
        ),
      )
      ..loadFlutterAsset('assets/math.html');
  }

  void _renderFormula() {
    final color = _colorToCss(widget.textColor ?? Colors.black);
    final fontSize = widget.fontSize;

    String cleaned = widget.latex.trim();
    if (cleaned.startsWith(r'$$') && cleaned.endsWith(r'$$')) {
      cleaned = cleaned.substring(2, cleaned.length - 2);
    } else if (cleaned.startsWith(r'$') && cleaned.endsWith(r'$')) {
      cleaned = cleaned.substring(1, cleaned.length - 1);
    }
    cleaned = cleaned.replaceAll(r'$', '').trim();

    final escaped = _escapeJs(cleaned);

    final js = '''
      document.body.style.fontSize = '${fontSize}px';
      document.body.style.color = '$color';
      if (typeof render === 'function') {
        render($escaped);
      }
    ''';

    _controller.runJavaScript(js);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return SizedBox(
      width: screenWidth - 100,
      height: _height,   // ⚡ داینامیک
      child: WebViewWidget(controller: _controller),
    );
  }

  String _escapeJs(String s) {
    final escaped = s
        .replaceAll('\\', '\\\\')
        .replaceAll("'", "\\'")
        .replaceAll('\n', '\\n')
        .replaceAll('\r', '\\r');
    return "'$escaped'";
  }

  String _colorToCss(Color c) {
    final r = (c.r * 255).toInt();
    final g = (c.g * 255).toInt();
    final b = (c.b * 255).toInt();
    return 'rgba($r,$g,$b,${c.a})';
  }
}