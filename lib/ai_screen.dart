import 'package:flutter/material.dart';
import 'dart:convert';
import 'app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ai_chat_notifier.dart';

class AiScreen extends StatefulWidget {
  final String userField;
  const AiScreen({super.key, required this.userField});

  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _inputFocus = FocusNode();

  String _selectedGrade = 'همه';

  // رنگ‌های متنوع
  static const Color _purple = Color(0xFF8B5CF6);
  static const Color _pink = Color(0xFFEC4899);
  static const Color _orange = Color(0xFFF97316);
  static const Color _cyan = Color(0xFF06B6D4);
  static const Color _green = Color(0xFF10B981);

  AiChatNotifier get _n => AiChatNotifier.instance;

  @override
  void initState() {
    super.initState();
    _n.init();
    _n.messages.addListener(_onMessagesChanged);
    _inputFocus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  void _onMessagesChanged() {
    _scrollToBottom();
  }

  @override
  void dispose() {
    _n.messages.removeListener(_onMessagesChanged);
    _messageController.dispose();
    _scrollController.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  Future<void> _confirmClearChat() async {
    final colors = context.colors;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          backgroundColor: colors.cardBackground,
          title: Row(
            children: [
              const Text('🗑️', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'پاک کردن چت‌ها',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colors.textPrimary,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 300,
            child: Text(
              'همه‌ی پیام‌های این چت پاک میشن.\nمطمئنی؟',
              textAlign: TextAlign.right,
              style: TextStyle(
                color: colors.textSecondary,
                height: 1.7,
                fontSize: 13,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                'لغو',
                style: TextStyle(color: colors.textTertiary),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'بله، پاک کن',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;
    await _n.clear();
    if (!mounted) return;
    setState(() {});
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    _messageController.clear();
    _n.sendMessage(
      text: text,
      grade: _selectedGrade,
      userField: widget.userField,
    );
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ============ منوی انتخاب پایه ============
  void _showGradeMenu() {
    final colors = context.colors;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(32),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'کتاب‌های کدوم پایه رو ببینه؟',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            _buildGradeOption('دهم', Icons.looks_one_rounded,
                const Color(0xFF3B82F6)),
            const SizedBox(height: 8),
            _buildGradeOption('یازدهم', Icons.looks_two_rounded, _purple),
            const SizedBox(height: 8),
            _buildGradeOption('دوازدهم', Icons.looks_3_rounded, _pink),
            const SizedBox(height: 8),
            _buildGradeOption(
                'همه', Icons.auto_awesome_rounded, _orange),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildGradeOption(String grade, IconData icon, Color color) {
    final colors = context.colors;
    final isSelected = _selectedGrade == grade;

    return GestureDetector(
      onTap: () {
        setState(() => _selectedGrade = grade);
        Navigator.pop(context);
      },
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? color : colors.border,
            width: 1.5,
          ),
        ),
        child: Row(
          textDirection: TextDirection.rtl,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                grade,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight:
                      isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? color : colors.textPrimary,
                ),
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle_rounded, color: color, size: 20),
          ],
        ),
      ),
    );
  }

  Color _getGradeColor() {
    switch (_selectedGrade) {
      case 'دهم':
        return const Color(0xFF3B82F6);
      case 'یازدهم':
        return _purple;
      case 'دوازدهم':
        return _pink;
      case 'همه':
      default:
        return _orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Scaffold(
        backgroundColor: context.colors.background,
        body: SafeArea(
          child: ValueListenableBuilder<List<Map<String, String>>>(
            valueListenable: _n.messages,
            builder: (context, messages, _) {
              return ValueListenableBuilder<bool>(
                valueListenable: _n.isWaiting,
                builder: (context, isWaiting, _) {
                  return ValueListenableBuilder<bool>(
                    valueListenable: _n.showTypingBubble,
                    builder: (context, showTyping, _) {
                      return Column(
                        children: [
                          _buildTopBar(messages),
                          const SizedBox(height: 8),
                          Expanded(
                            child: messages.isEmpty && !isWaiting
                                ? _buildEmptyState()
                                : ListView.builder(
                                    controller: _scrollController,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16),
                                    itemCount: messages.length +
                                        (showTyping ? 1 : 0),
                                    itemBuilder: (context, index) {
                                      if (index == messages.length &&
                                          showTyping) {
                                        return _buildTypingBubble();
                                      }
                                      final msg = messages[index];
                                      final isUser =
                                          msg['role'] == 'user';
                                      final content = msg['content'] ?? '';

                                      if (!isUser && content.isEmpty) {
                                        return const SizedBox.shrink();
                                      }

                                      return _buildMessageBubble(
                                          content, isUser);
                                    },
                                  ),
                          ),
                          _buildInputArea(isWaiting),
                        ],
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(List<Map<String, String>> messages) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // ⚡ دکمه برگشت
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: context.colors.cardBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: context.colors.border.withOpacity(0.5),
                  width: 1,
                ),
              ),
              child: Icon(
                Icons.arrow_back_rounded,
                color: context.colors.textPrimary,
                size: 20,
              ),
            ),
          ),
          // ⚡ دکمه سطل زباله
          if (messages.isNotEmpty) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _confirmClearChat,
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color:
                        const Color(0xFFEF4444).withOpacity(0.25),
                    width: 1.2,
                  ),
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: Color(0xFFEF4444),
                  size: 20,
                ),
              ),
            ),
          ],
          const Spacer(),
          // ⚡ متن‌ها
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'دستیار هوشمند',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: context.colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'بپرس، جواب می‌دم',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 12,
                    color: context.colors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // ⚡ لوگو
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [_cyan, _green],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: _cyan.withOpacity(0.4),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                    top: 10,
                    right: 20,
                    child: _buildColorBubble(_pink, 18)),
                Positioned(
                    bottom: 20,
                    left: 10,
                    child: _buildColorBubble(_orange, 14)),
                Positioned(
                    top: 40,
                    left: 0,
                    child: _buildColorBubble(_cyan, 10)),
                Positioned(
                    bottom: 0,
                    right: 30,
                    child: _buildColorBubble(_purple, 12)),
                const CuteRobot(size: 160),
              ],
            ),
            const SizedBox(height: 28),
            Text(
              'سوالی داری؟',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: context.colors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'هر چی می‌خوای بپرس،\nاینجام که کمکت کنم',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: context.colors.textTertiary,
                height: 1.7,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildColorBubble(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withOpacity(0.5),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.4),
            blurRadius: 15,
            spreadRadius: 2,
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(String content, bool isUser) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                    colors: [_purple, _pink]),
                boxShadow: [
                  BoxShadow(
                    color: _purple.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: 17,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: isUser
                    ? const LinearGradient(
                        colors: [Color(0xFF3B82F6), _purple],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                color: isUser ? null : context.colors.cardBackground,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  bottomLeft: Radius.circular(isUser ? 20 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: isUser
                        ? const Color(0xFF3B82F6).withOpacity(0.25)
                        : Colors.black.withOpacity(0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Text(
                  content,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.7,
                    color: isUser
                        ? Colors.white
                        : context.colors.textPrimary,
                  ),
                  textAlign: TextAlign.right,
                ),
              ),
            ),
          ),
          if (isUser) const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _buildTypingBubble() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                  colors: [_purple, _pink]),
              boxShadow: [
                BoxShadow(
                  color: _purple.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 17,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: context.colors.cardBackground,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                  bottomLeft: Radius.circular(4),
                  bottomRight: Radius.circular(20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'الان بهت می‌گم',
                    style: TextStyle(
                      fontSize: 14,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  _AnimatedDots(color: _purple),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea(bool isWaiting) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              decoration: BoxDecoration(
                color: colors.divider,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                  color:
                      _inputFocus.hasFocus ? _cyan : colors.border,
                  width: _inputFocus.hasFocus ? 2 : 1,
                ),
                boxShadow: _inputFocus.hasFocus
                    ? [
                        BoxShadow(
                          color: _cyan.withOpacity(0.2),
                          blurRadius: 12,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: TextField(
                controller: _messageController,
                focusNode: _inputFocus,
                enabled: !isWaiting,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontSize: 14,
                  color: colors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: 'سوالت رو بپرس...',
                  hintStyle: TextStyle(
                    color: colors.textTertiary,
                    fontSize: 14,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: isWaiting ? null : _sendMessage,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: isWaiting
                      ? [Colors.grey, Colors.grey]
                      : [_cyan, _green],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _cyan.withOpacity(0.4),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: const Icon(
                Icons.arrow_upward_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============ انیمیشن سه نقطه ============
class _AnimatedDots extends StatefulWidget {
  final Color color;
  const _AnimatedDots({required this.color});

  @override
  State<_AnimatedDots> createState() => _AnimatedDotsState();
}

class _AnimatedDotsState extends State<_AnimatedDots>
    with TickerProviderStateMixin {
  late List<AnimationController> _controllers;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(3, (index) {
      return AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 600),
      );
    });

    for (int i = 0; i < 3; i++) {
      Future.delayed(Duration(milliseconds: i * 150), () {
        if (mounted) _controllers[i].repeat(reverse: true);
      });
    }
  }

  @override
  void dispose() {
    for (var c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (index) {
        return AnimatedBuilder(
          animation: _controllers[index],
          builder: (context, child) {
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color.withOpacity(
                    0.3 + (_controllers[index].value * 0.7)),
              ),
            );
          },
        );
      }),
    );
  }
}

// ============ ربات بامزه ============
class CuteRobot extends StatefulWidget {
  final double size;
  const CuteRobot({super.key, this.size = 120});

  @override
  State<CuteRobot> createState() => _CuteRobotState();
}

class _CuteRobotState extends State<CuteRobot>
    with SingleTickerProviderStateMixin {
  late AnimationController _blinkController;

  @override
  void initState() {
    super.initState();
    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _startBlinking();
  }

  void _startBlinking() {
    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      _blinkController.forward().then((_) {
        _blinkController.reverse();
        _startBlinking();
      });
    });
  }

  @override
  void dispose() {
    _blinkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _blinkController,
      builder: (context, child) {
        return CustomPaint(
          size: Size(widget.size, widget.size),
          painter: _RobotPainter(blink: _blinkController.value),
        );
      },
    );
  }
}

class _RobotPainter extends CustomPainter {
  final double blink;
  _RobotPainter({required this.blink});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bodyColor = const Color(0xFF2D1B4E);
    final bodyLight = const Color(0xFF3D2866);
    final faceColor = const Color(0xFF1A0F2E);
    final eyeColor = const Color(0xFF06B6D4);
    final mouthColor = const Color(0xFF06B6D4);
    final antennaColor = const Color(0xFFEC4899);

    final shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.15)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w / 2, h * 0.95),
        width: w * 0.6,
        height: h * 0.06,
      ),
      shadowPaint,
    );

    final antennaPaint = Paint()
      ..color = antennaColor
      ..strokeWidth = w * 0.02
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
        Offset(w * 0.35, h * 0.22),
        Offset(w * 0.28, h * 0.08),
        antennaPaint);
    canvas.drawCircle(Offset(w * 0.28, h * 0.08), w * 0.035,
        Paint()..color = antennaColor);

    canvas.drawLine(
        Offset(w * 0.65, h * 0.22),
        Offset(w * 0.72, h * 0.08),
        antennaPaint);
    canvas.drawCircle(Offset(w * 0.72, h * 0.08), w * 0.035,
        Paint()..color = antennaColor);

    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.2, h * 0.22, w * 0.6, h * 0.62),
      Radius.circular(w * 0.12),
    );
    final bodyGradient = LinearGradient(
      colors: [bodyColor, bodyLight],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
    canvas.drawRRect(bodyRect,
        Paint()..shader = bodyGradient.createShader(bodyRect.outerRect));

    final faceRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.27, h * 0.32, w * 0.46, h * 0.35),
      Radius.circular(w * 0.08),
    );
    canvas.drawRRect(faceRect, Paint()..color = faceColor);

    final eyeHeight = h * 0.08 * (1 - blink * 0.9);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(w * 0.4, h * 0.46),
            width: w * 0.08,
            height: eyeHeight),
        Radius.circular(w * 0.04),
      ),
      Paint()..color = eyeColor,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(w * 0.6, h * 0.46),
            width: w * 0.08,
            height: eyeHeight),
        Radius.circular(w * 0.04),
      ),
      Paint()..color = eyeColor,
    );

    final smilePath = Path();
    smilePath.moveTo(w * 0.42, h * 0.58);
    smilePath.quadraticBezierTo(
        w * 0.5, h * 0.63, w * 0.58, h * 0.58);
    canvas.drawPath(
      smilePath,
      Paint()
        ..color = mouthColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.025
        ..strokeCap = StrokeCap.round,
    );

    final dotPaint = Paint()..color = Colors.white.withOpacity(0.15);
    canvas.drawCircle(Offset(w * 0.35, h * 0.75), w * 0.03, dotPaint);
    canvas.drawCircle(Offset(w * 0.5, h * 0.78), w * 0.03, dotPaint);
    canvas.drawCircle(Offset(w * 0.65, h * 0.75), w * 0.03, dotPaint);

    final armPaint = Paint()..color = bodyColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.12, h * 0.42, w * 0.08, h * 0.25),
        Radius.circular(w * 0.04),
      ),
      armPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.8, h * 0.42, w * 0.08, h * 0.25),
        Radius.circular(w * 0.04),
      ),
      armPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RobotPainter oldDelegate) {
    return oldDelegate.blink != blink;
  }
}