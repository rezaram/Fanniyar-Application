enum CatchupDecisionType { restore, drop }

class CatchupDecision {
  final String unitId;
  final String lessonName;
  final String unitName;
  final int partNumber;
  final int durationMinutes;
  final CatchupDecisionType type;

  // اگه restore بود
  final String? missedBlockId;
  final DateTime? missedOriginalDate;
  final DateTime? targetDate;

  // اگه drop بود
  final String? droppedBlockId;
  final DateTime? droppedOriginalDate;

  const CatchupDecision({
    required this.unitId,
    required this.lessonName,
    required this.unitName,
    required this.partNumber,
    required this.durationMinutes,
    required this.type,
    this.missedBlockId,
    this.missedOriginalDate,
    this.targetDate,
    this.droppedBlockId,
    this.droppedOriginalDate,
  });
}

class CatchupAnalysis {
  final List<CatchupDecision> restores;
  final List<CatchupDecision> drops;
  final List<CatchupDecision> pending; // missed هایی که نه restore نه drop

  const CatchupAnalysis({
    required this.restores,
    required this.drops,
    required this.pending,
  });

  int get totalRestoreMinutes =>
      restores.fold(0, (s, d) => s + d.durationMinutes);
  int get totalDropMinutes =>
      drops.fold(0, (s, d) => s + d.durationMinutes);
  int get pendingMinutes =>
      pending.fold(0, (s, d) => s + d.durationMinutes);

  bool get isEmpty => restores.isEmpty && drops.isEmpty && pending.isEmpty;

  /// تعداد unitهایی که تحت تأثیر قرار گرفتن
  Set<String> get affectedUnits => {
        ...restores.map((d) => d.unitId),
        ...drops.map((d) => d.unitId),
      };
}