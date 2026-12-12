import 'package:flutter/material.dart';
import '../../app_colors.dart';
import '../../app_theme.dart';

class PercentageCalculatorScreen extends StatefulWidget {
  const PercentageCalculatorScreen({super.key});

  @override
  State<PercentageCalculatorScreen> createState() =>
      _PercentageCalculatorScreenState();
}

class _PercentageCalculatorScreenState
    extends State<PercentageCalculatorScreen> {
  final _totalCtrl = TextEditingController();
  final _correctCtrl = TextEditingController();
  final _wrongCtrl = TextEditingController();

  @override
  void dispose() {
    _totalCtrl.dispose();
    _correctCtrl.dispose();
    _wrongCtrl.dispose();
    super.dispose();
  }

  int _parse(String s) {
    if (s.isEmpty) return 0;
    final buf = StringBuffer();
    for (final ch in s.split('')) {
      final code = ch.codeUnitAt(0);
      if (code >= 0x06F0 && code <= 0x06F9) {
        buf.writeCharCode(code - 0x06F0 + 0x30);
      } else if (code >= 0x0660 && code <= 0x0669) {
        buf.writeCharCode(code - 0x0660 + 0x30);
      } else if (code >= 0x30 && code <= 0x39) {
        buf.write(ch);
      }
    }
    return int.tryParse(buf.toString()) ?? 0;
  }

  int get _total => _parse(_totalCtrl.text);
  int get _correct => _parse(_correctCtrl.text);
  int get _wrong => _parse(_wrongCtrl.text);
  int get _blank {
    final b = _total - _correct - _wrong;
    return b < 0 ? 0 : b;
  }

  double get _currentPercent {
    if (_total <= 0) return 0;
    final p = (3 * _correct - _wrong) / (3 * _total) * 100;
    return p.clamp(-100.0, 100.0);
  }

  double get _idealPercent {
    if (_total <= 0) return 0;
    return (_correct / _total) * 100;
  }

  double get _diff => _idealPercent - _currentPercent;

  String _toFa(String s) {
    const d = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    return s.split('').map((c) {
      final code = c.codeUnitAt(0);
      if (code >= 0x30 && code <= 0x39) return d[code - 0x30];
      return c;
    }).join();
  }

String _fmtPercent(double p) {
  final sign = p < 0 ? '−' : '';
  final absVal = p.abs().toStringAsFixed(1);   // ← ۱ رقم اعشار
  return '$sign${_toFa(absVal)}٪';
}

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasData = _total > 0;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.background,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_forward_rounded,
                color: colors.textPrimary),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'محاسبه‌گر درصد',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: colors.textPrimary,
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
          children: [
            _buildInputsCard(colors),
            const SizedBox(height: 16),
            _buildCurrentCard(colors, hasData),
            const SizedBox(height: 12),
            _buildIdealCard(colors, hasData),
            if (hasData && _diff.abs() >= 1) ...[
              const SizedBox(height: 12),
              _buildDiffCard(colors),
            ],
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  کارت ورودی‌ها
  // ═══════════════════════════════════════════
  Widget _buildInputsCard(AppColors colors) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.gradientStart.withOpacity(0.2),
          width: 1.1,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildNumField(
                  colors: colors,
                  label: 'کل',
                  controller: _totalCtrl,
                  accent: colors.gradientStart,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildNumField(
                  colors: colors,
                  label: 'درست',
                  controller: _correctCtrl,
                  accent: const Color(0xFF10B981),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildNumField(
                  colors: colors,
                  label: 'غلط',
                  controller: _wrongCtrl,
                  accent: const Color(0xFFEF4444),
                ),
              ),
            ],
          ),
          if (_total > 0) ...[
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'نزده: ',
                  style: TextStyle(
                    fontSize: 11,
                    color: colors.textTertiary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  _toFa(_blank.toString()),
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNumField({
    required AppColors colors,
    required String label,
    required TextEditingController controller,
    required Color accent,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: colors.textTertiary,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: colors.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: accent.withOpacity(0.25),
              width: 1.2,
            ),
          ),
          child: TextField(
            controller: controller,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: colors.textPrimary,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: '۰',
              hintStyle: TextStyle(
                color: colors.textTertiary.withOpacity(0.4),
                fontWeight: FontWeight.w800,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
              border: InputBorder.none,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════
  //  کارت درصد فعلی (رنگ سالید تم)
  // ═══════════════════════════════════════════
  Widget _buildCurrentCard(AppColors colors, bool hasData) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.gradientStart,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('📊', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 8),
              const Text(
                'درصدت با نمره منفی',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            hasData ? _fmtPercent(_currentPercent) : '—',
            style: const TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              height: 1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'فرمول: (۳×درست − غلط) ÷ (۳×کل) × ۱۰۰',
            style: TextStyle(
              fontSize: 10.5,
              color: Colors.white.withOpacity(0.85),
              height: 1.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  کارت حالت ایده‌آل (سبز سالید ملایم)
  // ═══════════════════════════════════════════
  Widget _buildIdealCard(AppColors colors, bool hasData) {
    const green = Color(0xFF10B981);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: green.withOpacity(0.3),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('💭', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'اگه غلط‌ها رو نزده بودی',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                hasData ? _fmtPercent(_idealPercent) : '—',
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: green,
                  height: 1,
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  'می‌شد',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: colors.textTertiary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  کارت اختلاف
  // ═══════════════════════════════════════════
  Widget _buildDiffCard(AppColors colors) {
    final isPositive = _diff > 0;
    final c = isPositive
        ? const Color(0xFF10B981)
        : const Color(0xFFEF4444);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: c.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: c.withOpacity(0.25),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isPositive
                ? Icons.trending_up_rounded
                : Icons.trending_down_rounded,
            size: 18,
            color: c,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isPositive
                  ? 'با نزدن غلط‌ها، ${_fmtPercent(_diff.abs())} بهتر می‌شدی'
                  : '${_fmtPercent(_diff.abs())} افت کردی',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: c,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}