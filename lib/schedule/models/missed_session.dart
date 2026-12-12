import 'study_block.dart';

class MissedSession {
  final DateTime date;
  final String dayName;
  final StudyBlock block;
  final String originalKind;   // ⚡ جدید

  MissedSession({
    required this.date,
    required this.dayName,
    required this.block,
    String? originalKind,
  }) : originalKind = originalKind ?? block.kind;

  String get kindLabel {
    switch (block.kind) {
      case 'learning':
        if (block.partNumber > 0 && block.totalParts > 0) {
          return 'یادگیری ${_toPersian(block.partNumber)} از ${_toPersian(block.totalParts)}';
        } else if (block.partNumber > 0) {
          return 'یادگیری ${_toPersian(block.partNumber)}';
        }
        return 'یادگیری';
      case 'practice':
        return 'تمرین';
      case 'review':
        return 'مرور';
      default:
        return '';
    }
  }

  String _toPersian(int n) {
    const digits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    return n.toString().split('').map((d) => digits[int.parse(d)]).join();
  }
}