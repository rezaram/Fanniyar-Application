import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../services/notification_service.dart';

enum PomodoroPhase { idle, focus, shortBreak, longBreak, done }

class PomodoroService {
  PomodoroService._();
  static final PomodoroService instance = PomodoroService._();

  int focusMinutes = 25;
  int shortBreakMinutes = 5;
  int longBreakMinutes = 15;
  int cyclesPerSet = 4;

  // ── وضعیت ──
  final ValueNotifier<PomodoroPhase> phase =
      ValueNotifier(PomodoroPhase.idle);
  final ValueNotifier<int> totalSeconds = ValueNotifier(0);
  final ValueNotifier<int> remainingSeconds = ValueNotifier(0);
  final ValueNotifier<int> completedCycles = ValueNotifier(0);
  final ValueNotifier<int> totalFocusSeconds = ValueNotifier(0);
  final ValueNotifier<bool> isRunning = ValueNotifier(false);

  Timer? _ticker;
  DateTime? _endTime;
  int _savedRemaining = 0;

  // ── شروع اولیه ──
  void start() {
    if (phase.value == PomodoroPhase.focus ||
        phase.value == PomodoroPhase.shortBreak ||
        phase.value == PomodoroPhase.longBreak) {
      if (!isRunning.value) resume();
      return;
    }
    completedCycles.value = 0;
    totalFocusSeconds.value = 0;
    // ✅ بار اول schedule کن
    _startPhase(PomodoroPhase.focus, focusMinutes * 60, reschedule: true);
  }

  /// ⚠️ پارامتر `reschedule`:
  /// true → اعلان‌های کل جلسه از الآن schedule می‌شن (start، resume)
  /// false → فقط ticker شروع می‌شه، اعلان‌ها دست‌نخورده می‌مونن (_onComplete)
  void _startPhase(PomodoroPhase p, int seconds,
      {bool reschedule = false}) {
    phase.value = p;
    totalSeconds.value = seconds;
    remainingSeconds.value = seconds;
    isRunning.value = true;
    _endTime = DateTime.now().add(Duration(seconds: seconds));
    _startTicker();
    if (reschedule) _scheduleWholeSession();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (!isRunning.value || _endTime == null) return;
    final remain = _endTime!.difference(DateTime.now()).inSeconds;
    if (remain <= 0) {
      remainingSeconds.value = 0;
      _onComplete();
    } else {
      remainingSeconds.value = remain;
    }
  }

  void _onComplete() {
    _ticker?.cancel();
    final current = phase.value;

    if (current == PomodoroPhase.focus) {
      totalFocusSeconds.value += focusMinutes * 60;
      completedCycles.value += 1;
      final isLong = completedCycles.value % cyclesPerSet == 0;
      final next =
          isLong ? PomodoroPhase.longBreak : PomodoroPhase.shortBreak;
      final nextSec =
          isLong ? longBreakMinutes * 60 : shortBreakMinutes * 60;
      // ✅ بدون reschedule — اعلان‌ها از قبل schedule شدن
      _startPhase(next, nextSec);
    } else if (current == PomodoroPhase.shortBreak) {
      _startPhase(PomodoroPhase.focus, focusMinutes * 60);
    } else if (current == PomodoroPhase.longBreak) {
      phase.value = PomodoroPhase.done;
      isRunning.value = false;
      _endTime = null;
      NotificationService.cancelAllPomodoro();
    }
  }

  void pause() {
    if (!isRunning.value) return;
    _savedRemaining = remainingSeconds.value;
    isRunning.value = false;
    _ticker?.cancel();
    _endTime = null;
    NotificationService.cancelAllPomodoro();
  }

  void resume() {
    if (isRunning.value || _savedRemaining <= 0) return;
    isRunning.value = true;
    _endTime = DateTime.now().add(Duration(seconds: _savedRemaining));
    _startTicker();
    // ✅ از الآن همه‌چیز رو از نو schedule کن
    _scheduleWholeSession();
  }

  void skip() {
    _ticker?.cancel();
    NotificationService.cancelAllPomodoro();
    _onComplete();
    // ✅ بعد از skip، اعلان‌های باقی‌مونده رو از نو schedule کن
    _scheduleWholeSession();
  }

  void reset() {
    _ticker?.cancel();
    NotificationService.cancelAllPomodoro();
    phase.value = PomodoroPhase.idle;
    isRunning.value = false;
    remainingSeconds.value = 0;
    totalSeconds.value = 0;
    completedCycles.value = 0;
    totalFocusSeconds.value = 0;
    _endTime = null;
    _savedRemaining = 0;
  }

  void forceSync() {
    if (isRunning.value && _endTime != null) _tick();
  }

  // ═══════════════════════════════════════════
  //  ⏰ زمان‌بندی همه‌ی اعلان‌های جلسه
  // ═══════════════════════════════════════════
  Future<void> _scheduleWholeSession() async {
    // اول همه‌ی اعلان‌های قدیمی پومودورو رو پاک کن
    await NotificationService.cancelAllPomodoro();

    var cursor = DateTime.now();
    var currentPhase = phase.value;
    var cycleCount = completedCycles.value;

    // مدت فاز فعلی = زمان باقی‌مونده
    var currentDuration = Duration(seconds: remainingSeconds.value);

    var notifIndex = 0;

    while (notifIndex < 50) {
      cursor = cursor.add(currentDuration);

      // متن اعلان برای پایان این فاز
      String title;
      String body;

      switch (currentPhase) {
        case PomodoroPhase.focus:
          title = '🍅 وقت استراحته!';
          body = '$focusMinutes دقیقه تمرکز تموم شد — استراحت کن';
          break;
        case PomodoroPhase.shortBreak:
          title = '☕ برگرد سر درس';
          body = 'استراحت کوتاه تموم شد — دور بعد شروع شد';
          break;
        case PomodoroPhase.longBreak:
          title = '🌿 وقت ادامه‌ست';
          body = 'استراحت طولانی تموم شد — آماده‌ی دور جدید';
          break;
        default:
          return;
      }

      final after = cursor.difference(DateTime.now());
      if (after.inSeconds <= 0) break;

      NotificationService.schedulePomodoro(
        id: NotificationService.pomodoroBaseId + notifIndex,
        title: title,
        body: body,
        after: after,
      );
      notifIndex++;

      // فاز بعدی و مدت آن
      if (currentPhase == PomodoroPhase.focus) {
        cycleCount++;
        if (cycleCount % cyclesPerSet == 0) {
          currentPhase = PomodoroPhase.longBreak;
          currentDuration = Duration(minutes: longBreakMinutes);
        } else {
          currentPhase = PomodoroPhase.shortBreak;
          currentDuration = Duration(minutes: shortBreakMinutes);
        }
      } else if (currentPhase == PomodoroPhase.shortBreak) {
        currentPhase = PomodoroPhase.focus;
        currentDuration = Duration(minutes: focusMinutes);
      } else if (currentPhase == PomodoroPhase.longBreak) {
        break; // آخرین اعلان، تموم شد
      }
    }

    debugPrint('🔔 Scheduled $notifIndex pomodoro notifications');
  }
}