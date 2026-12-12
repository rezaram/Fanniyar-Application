import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'account_screen.dart';
import 'user_data_notifier.dart';
import 'app_theme.dart';
import 'theme_provider.dart';
import 'services/notification_service.dart';
import 'package:flutter/services.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}
  String _userName = '';
  String _userField = '';
  String _userGrade = '';
class _SettingsScreenState extends State<SettingsScreen> {
  bool _darkMode = false;
  bool _notificationsEnabled = true;
  bool _missedDayEnabled = true;
  String _reminderTime = '20:00';

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();

    // ⚡ گوش دادن به تغییرات کاربر
    UserDataNotifier.name.addListener(_onUserDataChanged);
    UserDataNotifier.field.addListener(_onUserDataChanged);
    UserDataNotifier.grade.addListener(_onUserDataChanged);
  }

  void _onUserDataChanged() {
    if (!mounted) return;
    setState(() {
      _userName = UserDataNotifier.name.value;
      _userField = UserDataNotifier.field.value;
      _userGrade = UserDataNotifier.grade.value;
    });
  }

  @override
  void dispose() {
    UserDataNotifier.name.removeListener(_onUserDataChanged);
    UserDataNotifier.field.removeListener(_onUserDataChanged);
    UserDataNotifier.grade.removeListener(_onUserDataChanged);
    super.dispose();
  }

  // ============ خوندن تنظیمات ============
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _darkMode = ThemeProvider.isDarkMode.value;
      _notificationsEnabled =
          prefs.getBool('notificationsEnabled') ?? true;
      _missedDayEnabled =
          prefs.getBool('missedDayReminderEnabled') ?? true;
      _reminderTime = prefs.getString('reminderTime') ?? '20:00';

      // ⚡ اطلاعات کاربر
      _userName = prefs.getString('name') ?? '';
      _userField = prefs.getString('field') ?? '';
      _userGrade = prefs.getString('grade') ?? '';

      _isLoading = false;
    });
  }

  // ============ ذخیره‌ی حالت شب ============
  Future<void> _toggleDarkMode(bool value) async {
    setState(() => _darkMode = value);
    await ThemeProvider.setDarkMode(value);
  }

  // ============ ذخیره‌ی اعلان‌ها ============
  Future<void> _toggleNotifications(bool value) async {
    setState(() => _notificationsEnabled = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notificationsEnabled', value);

    if (value) {
      final parts = _reminderTime.split(':');
      final h = int.tryParse(parts[0]) ?? 20;
      final m = int.tryParse(parts[1]) ?? 0;
      await NotificationService.scheduleStudyReminder(
        hour: h,
        minute: m,
      );
    } else {
      await NotificationService.cancel(1001);
    }
  }

  // ============ یادآوری شبانه ============
  Future<void> _toggleMissedDay(bool value) async {
    setState(() => _missedDayEnabled = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('missedDayReminderEnabled', value);

    await NotificationService.checkAndScheduleMissedDayReminder();
  }

  // ============ انتخاب ساعت یادآوری ============
  Future<void> _pickReminderTime() async {
    final parts = _reminderTime.split(':');
    final initialTime = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 20,
      minute: int.tryParse(parts[1]) ?? 0,
    );

    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            timePickerTheme: TimePickerThemeData(
              backgroundColor: context.colors.cardBackground,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked == null) return;

    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';

    setState(() => _reminderTime = formatted);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('reminderTime', formatted);

    if (_notificationsEnabled) {
      await NotificationService.scheduleStudyReminder(
        hour: picked.hour,
        minute: picked.minute,
      );

      if (!mounted) return;
      final remaining = _timeUntilReminder(picked.hour, picked.minute);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Directionality(
            textDirection: TextDirection.rtl,
            child: Text(
              '⏰ اعلان $remaining دیگه به صدا در میاد',
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          backgroundColor: context.colors.gradientStart,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  // ============ محاسبه‌ی زمان باقی‌مونده ============
  String _timeUntilReminder(int hour, int minute) {
    final now = DateTime.now();
    var target = DateTime(now.year, now.month, now.day, hour, minute);
    if (target.isBefore(now)) {
      target = target.add(const Duration(days: 1));
    }
    final diff = target.difference(now);

    final hours = diff.inHours;
    final minutes = diff.inMinutes % 60;

    if (hours == 0) {
      return '$minutes دقیقه';
    } else if (minutes == 0) {
      return '$hours ساعت';
    } else {
      return '$hours ساعت و $minutes دقیقه';
    }
  }

  // ============ نمایش ساعت به فارسی ============
  String _formatTimeForDisplay(String time) {
    final parts = time.split(':');
    final hour = int.tryParse(parts[0]) ?? 20;
    final minute = parts[1];

    final period = hour >= 12 ? 'عصر' : 'صبح';
    int displayHour = hour % 12;
    if (displayHour == 0) displayHour = 12;

    return '$displayHour:$minute $period';
  }

  // ============ درباره‌ی اپ ============
  void _showAboutDialog() {
    final colors = context.colors;
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          backgroundColor: colors.cardBackground,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  color: colors.cardBackground,
                  boxShadow: [
                    BoxShadow(
                      color: colors.gradientStart.withOpacity(0.25),
                      blurRadius: 25,
                      offset: const Offset(0, 10),
                      spreadRadius: -3,
                    ),
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 15,
                      offset: const Offset(0, 6),
                      spreadRadius: -3,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Transform.scale(
                    scale: 1.25,
                    child: Image.asset(
                      'assets/images/logo.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'اپلیکیشن فنی یار',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'نسخه ۱.۰.۰',
                style: TextStyle(
                  fontSize: 13,
                  color: colors.textTertiary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'دستیار درسی برای دانش‌آموزان فنی و حرفه‌ای\nشبکه و نرم‌افزار • حسابداری',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: colors.textSecondary,
                  height: 1.8,
                ),
              ),
                            const SizedBox(height: 18),
              // ⚡ کارت کانال تلگرام (وسط‌چین)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF0088CC).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFF0088CC).withOpacity(0.25),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // آیکون
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0088CC).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.send_rounded,
                        color: Color(0xFF0088CC),
                        size: 20,
                      ),
                    ),
                    const SizedBox(height: 10),
                    // عنوان
                    Text(
                      'کانال تلگرام',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    // متن توضیح
                    Text(
                      'پشت صحنه‌ی فنی‌یار\nخبرهای جدید و آپدیت‌ها',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: colors.textTertiary,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // آیدی کانال (کلیک → کپی)
                    GestureDetector(
                      onTap: () async {
                        await Clipboard.setData(
                          const ClipboardData(
                            text: 'https://t.me/FanniyarApp',
                          ),
                        );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Directionality(
                              textDirection: TextDirection.rtl,
                              child: Row(
                                children: [
                                  Icon(Icons.check_circle_rounded,
                                      color: Colors.white, size: 18),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'آیدی کانال کپی شد — توی تلگرام پیست کن',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            backgroundColor:
                                const Color(0xFF0088CC),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color:
                              const Color(0xFF0088CC).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFF0088CC)
                                .withOpacity(0.25),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'FanniyarApp',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: colors.gradientStart,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.alternate_email_rounded,
                              size: 14,
                              color: Color(0xFF0088CC),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              width: 1,
                              height: 14,
                              color: const Color(0xFF0088CC)
                                  .withOpacity(0.3),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.copy_rounded,
                              size: 13,
                              color: Color(0xFF0088CC),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'باشه',
                style: TextStyle(
                  color: colors.gradientStart,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: CircularProgressIndicator(
            color: context.colors.gradientStart,
          ),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),

                // ============ لوگو ============
                Center(
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: Image.asset(
                        'assets/images/logo.png',
                        fit: BoxFit.cover,
                        width: 100,
                        height: 100,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // ============ هدر ============
                Text(
                  'تنظیمات',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: context.colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'اپ رو دلخواه خودت کن',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: context.colors.textTertiary,
                  ),
                ),
                const SizedBox(height: 24),
                // ============ حساب کاربری ============
_buildSectionTitle('حساب کاربری'),
const SizedBox(height: 10),
_buildAccountCard(),
const SizedBox(height: 24),

// ============ ظاهر ============
_buildSectionTitle('ظاهر'),
const SizedBox(height: 10),
_buildCard(
  children: [
    _buildSwitchTile(
      icon: Icons.dark_mode_outlined,
      iconColor: const Color(0xFF6366F1),
      iconBg: const Color(0xFFE0E7FF),
      title: 'حالت شب',
      subtitle: 'ظاهر تیره برای چشم راحت تره :)',
      value: _darkMode,
      onChanged: _toggleDarkMode,
    ),
  ],
),
const SizedBox(height: 24),

                // ============ اعلان‌ها ============
                _buildSectionTitle('اعلان‌ها'),
                const SizedBox(height: 10),
                _buildCard(
                  children: [
                    _buildSwitchTile(
                      icon: Icons.notifications_outlined,
                      iconColor: const Color(0xFFF59E0B),
                      iconBg: const Color(0xFFFEF3C7),
                      title: 'یادآوری مطالعه',
                      subtitle: 'یادت بندازه که درس بخونی',
                      value: _notificationsEnabled,
                      onChanged: _toggleNotifications,
                    ),
                    _buildDivider(),
                    _buildNavTile(
                      icon: Icons.access_time_rounded,
                      iconColor: const Color(0xFF10B981),
                      iconBg: const Color(0xFFD1FAE5),
                      title: 'اعلان یادآوری برای زمان خاص',
                      subtitle: _notificationsEnabled
                          ? '${_timeUntilReminder(
                              int.tryParse(_reminderTime.split(':')[0]) ?? 20,
                              int.tryParse(_reminderTime.split(':')[1]) ?? 0,
                            )} دیگه'
                          : null,
                      trailingText: _formatTimeForDisplay(_reminderTime),
                      onTap: _pickReminderTime,
                    ),
                    _buildDivider(),
                    _buildSwitchTile(
                      icon: Icons.nightlight_round,
                      iconColor: const Color(0xFF8B5CF6),
                      iconBg: const Color(0xFFEDE9FE),
                      title: 'یادآوری شبانه',
                      subtitle: 'اگه تیک نزدی، ساعت ۱۰ شب خبرت می‌دم',
                      value: _missedDayEnabled,
                      onChanged: _toggleMissedDay,
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // ============ درباره ============
                _buildSectionTitle('درباره'),
                const SizedBox(height: 10),
                _buildCard(
  children: [
    _buildNavTile(
      icon: Icons.info_outline_rounded,
      iconColor: const Color(0xFFA855F7),
      iconBg: const Color(0xFFF3E8FF),
      title: 'درباره‌ی اپ',
      onTap: _showAboutDialog,
    ),
    _buildDivider(),
    _buildNavTile(
      icon: Icons.school_outlined,
      iconColor: const Color(0xFF3B82F6),
      iconBg: const Color(0xFFDBEAFE),
      title: 'راهنمای اپ',
      subtitle: 'تور آشنایی رو دوباره ببین',
      onTap: () async {
        final p = await SharedPreferences.getInstance();
        await p.setBool('hasSeenTour', false);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('راهنما فعال شد — دفعه‌ی بعد اپ رو باز کن'),
            backgroundColor: context.colors.gradientStart,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      },
    ),
  ],
),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============ تیتر بخش ============
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: context.colors.textSecondary,
        ),
      ),
    );
  }
  // ============ کارت حساب کاربری ============
  Widget _buildAccountCard() {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const AccountScreen(),
          ),
        );
        // ⚡ بعد از برگشت، اطلاعات رو دوباره لود کن
        final prefs = await SharedPreferences.getInstance();
        if (!mounted) return;
        setState(() {
          _userName = prefs.getString('name') ?? '';
          _userField = prefs.getString('field') ?? '';
          _userGrade = prefs.getString('grade') ?? '';
        });
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: colors.border.withOpacity(0.8),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 15,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // آواتار
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [colors.gradientStart, colors.gradientEnd],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: colors.gradientStart.withOpacity(0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  _userName.isNotEmpty ? _userName[0] : '?',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            // اطلاعات
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _userName.isNotEmpty ? _userName : 'کاربر',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${_userGrade} • ${_userField}',
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.textTertiary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            // فلش
            Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 14,
              color: colors.iconInactive,
            ),
          ],
        ),
      ),
    );
  }
  // ============ کارت ============
  Widget _buildCard({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  // ============ خط جداکننده ============
  Widget _buildDivider() {
    return Padding(
      padding: const EdgeInsets.only(right: 68),
      child: Divider(
        height: 1,
        thickness: 1,
        color: context.colors.divider,
      ),
    );
  }

  // ============ آیتم سوییچ ============
  Widget _buildSwitchTile({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          _buildIconBox(icon, iconColor, iconBg),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: context.colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: context.colors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: Colors.white,
            activeTrackColor: context.colors.gradientStart,
          ),
        ],
      ),
    );
  }

  // ============ آیتم ناوبری ============
  Widget _buildNavTile({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    String? subtitle,
    String? trailingText,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            _buildIconBox(icon, iconColor, iconBg),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.colors.textTertiary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailingText != null) ...[
              Text(
                trailingText,
                style: TextStyle(
                  fontSize: 14,
                  color: context.colors.gradientStart,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 14,
              color: context.colors.iconInactive,
            ),
          ],
        ),
      ),
    );
  }

  // ============ آیکون‌باکس ============
  Widget _buildIconBox(IconData icon, Color iconColor, Color bgColor) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: iconColor, size: 20),
    );
  }
}