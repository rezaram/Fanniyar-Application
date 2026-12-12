import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main_nav.dart';
import 'theme_provider.dart';
import 'app_theme.dart';
import 'welcome_screen.dart';
import 'quiz/services/database_helper.dart';
import 'services/notification_service.dart';
import 'schedule_notifier.dart';
import 'package:firebase_core/firebase_core.dart';
import 'services/telegram_service.dart';
import 'services/password_service.dart';
import 'services/backup_service.dart';
import 'quiz/models/quiz_result.dart';
import 'quiz/services/quiz_history_service.dart';
import 'quiz/services/quiz_db_service.dart';
import 'quiz/models/quiz_session.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 🌍 timezone
  tz.initializeTimeZones();
  final localTimeZone = await FlutterTimezone.getLocalTimezone();
  tz.setLocalLocation(tz.getLocation(localTimeZone));

  await Firebase.initializeApp();
  await ThemeProvider.load();
  await NotificationService.init();

  final prefs = await SharedPreferences.getInstance();
  ScheduleNotifier.hasSchedule.value =
      prefs.getBool('hasSchedule') ?? false;

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ThemeProvider.isDarkMode,
      builder: (context, isDark, _) {
        return ValueListenableBuilder<String>(
          valueListenable: ThemeProvider.themeId,
          builder: (context, themeId, __) {
            return MaterialApp(
              title: 'اپ درسی',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(themeId),
              darkTheme: AppTheme.dark(themeId),
              themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
              themeAnimationDuration: const Duration(milliseconds: 150),
              themeAnimationCurve: Curves.easeOut,
              builder: (context, child) {
                return MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(
                      MediaQuery.of(context).textScaler.scale(1).clamp(0.85, 1.15),
                    ),
                  ),
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: child!,
                  ),
                );
              },
              home: const SplashScreen(),
            );
          },
        );
      },
    );
  }
}

// ============ صفحه اسپلش ============
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkLogin();
  }

  Future<void> _checkLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final isLoggedIn = prefs.getBool('isLoggedIn') ?? false;

    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;

    if (isLoggedIn) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => MainNav(
            userName: prefs.getString('name') ?? '',
            userField: prefs.getString('field') ?? '',
            userGrade: prefs.getString('grade') ?? '',
          ),
        ),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const WelcomeScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFFF5F5F7),
      body: Center(
        child: CircularProgressIndicator(
          color: Color(0xFF3B82F6),
        ),
      ),
    );
  }
}

// ============ پس‌زمینه ساده ============
class GradientBackground extends StatelessWidget {
  final Widget child;
  const GradientBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: child,
    );
  }
}

// ============ صفحه ورود / ثبت‌نام ============
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _selectedField;
  String? _selectedGrade;

  final List<String> _fields = ['شبکه و نرم‌افزار', 'حسابداری'];
  final List<String> _grades = ['دهم', 'یازدهم', 'دوازدهم'];

  bool _isLogin = true;
  bool _loading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    final colors = context.colors;

    final overlay = Overlay.of(context);
    final entry = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.of(context).padding.top + 20,
        left: 24,
        right: 24,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: isError ? const Color(0xFFEF4444) : colors.gradientStart,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: (isError
                          ? const Color(0xFFEF4444)
                          : colors.gradientStart)
                      .withOpacity(0.4),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(
                  isError
                      ? Icons.error_outline_rounded
                      : Icons.check_circle_outline_rounded,
                  color: Colors.white,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);
    Future.delayed(const Duration(seconds: 2), () {
      entry.remove();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 130,
                    height: 130,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(32),
                      color: colors.cardBackground,
                      boxShadow: [
                        BoxShadow(
                          color: colors.gradientStart.withOpacity(0.25),
                          blurRadius: 35,
                          offset: const Offset(0, 12),
                          spreadRadius: -5,
                        ),
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 22,
                          offset: const Offset(0, 8),
                          spreadRadius: -5,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(32),
                      child: Transform.scale(
                        scale: 1.25,
                        child: Image.asset(
                          'assets/images/logo.png',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    _isLogin ? 'خوش برگشتی!' : 'حساب کاربری بساز',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isLogin
                        ? 'وارد شو و ادامه بده'
                        : 'اطلاعاتت رو وارد کن و شروع کن',
                    style: TextStyle(
                      fontSize: 14,
                      color: colors.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 32),

                  if (!_isLogin) ...[
                    _buildGlassTextField(
                      controller: _nameController,
                      label: 'نام و نام خانوادگی',
                      icon: Icons.person_outline_rounded,
                    ),
                    const SizedBox(height: 16),
                    _buildGlassDropdown(
                      value: _selectedField,
                      label: 'رشته تحصیلی',
                      icon: Icons.book_outlined,
                      items: _fields,
                      onChanged: (val) =>
                          setState(() => _selectedField = val),
                    ),
                    const SizedBox(height: 16),
                    _buildGlassDropdown(
                      value: _selectedGrade,
                      label: 'پایه',
                      icon: Icons.grade_outlined,
                      items: _grades,
                      onChanged: (val) =>
                          setState(() => _selectedGrade = val),
                    ),
                    const SizedBox(height: 16),
                  ],

                  _buildGlassTextField(
                    controller: _usernameController,
                    label: 'نام کاربری',
                    icon: Icons.alternate_email_rounded,
                  ),
                  const SizedBox(height: 16),

                  _buildGlassTextField(
                    controller: _passwordController,
                    label: 'رمز عبور',
                    icon: Icons.lock_outline_rounded,
                    isPassword: true,
                  ),
                  const SizedBox(height: 32),

                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: LinearGradient(
                          colors: [colors.gradientStart, colors.gradientEnd],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: colors.gradientStart.withOpacity(0.4),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: _loading ? null : _handleSubmit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: _loading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : Text(
                                _isLogin ? 'ورود' : 'ثبت‌نام',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  GestureDetector(
                    onTap: () => setState(() => _isLogin = !_isLogin),
                    child: RichText(
                      text: TextSpan(
                        style: TextStyle(
                          fontSize: 14,
                          color: colors.textTertiary,
                        ),
                        children: [
                          TextSpan(
                            text: _isLogin
                                ? 'حساب کاربری نداری؟ '
                                : 'قبلاً ثبت‌نام کردی؟ ',
                          ),
                          TextSpan(
                            text: _isLogin ? 'ثبت‌نام' : 'ورود',
                            style: TextStyle(
                              color: colors.gradientStart,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _handleSubmit() async {
    if (_loading) return;
    setState(() => _loading = true);

    try {
      final prefs = await SharedPreferences.getInstance();

      if (_isLogin) {
        if (_usernameController.text.isEmpty ||
            _passwordController.text.isEmpty) {
          _showMessage('نام کاربری و رمز عبور رو وارد کن', isError: true);
          setState(() => _loading = false);
          return;
        }

        final savedUsername = prefs.getString('username');
        final savedPassword = prefs.getString('password');

        final hasLocalAccount =
            savedUsername != null && savedUsername == _usernameController.text;

        // 🆕 اگه کاربر توی این گوشی نیست → از سرور چک کن
        if (!hasLocalAccount) {
          final serverLogin = await TelegramService.loginFromServer(
            username: _usernameController.text,
            passwordHash: PasswordService.hash(_passwordController.text),
          );

          if (serverLogin != null && serverLogin['ok'] == true) {
            final user = serverLogin['user'] as Map<String, dynamic>;

            // ذخیره‌ی اطلاعات توی گوشی
            await prefs.setString('name', user['name'] as String? ?? '');
            await prefs.setString('field', user['field'] as String? ?? '');
            await prefs.setString('grade', user['grade'] as String? ?? '');
            await prefs.setString('username', _usernameController.text);
            await prefs.setString(
              'password',
              PasswordService.hash(_passwordController.text),
            );
            await prefs.setBool('isLoggedIn', true);

            // 🆕 بازیابی برنامه‌ی درسی
            await BackupService.restoreFromServer(_usernameController.text);

            ScheduleNotifier.hasSchedule.value =
                prefs.getBool('hasSchedule') ?? false;

            if (!mounted) return;
            _showMessage('خوش برگشتی! اطلاعاتت بازیابی شد ✅');

            Future.delayed(const Duration(seconds: 1), () {
              if (!mounted) return;
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => MainNav(
                    userName: user['name'] as String? ?? '',
                    userField: user['field'] as String? ?? '',
                    userGrade: user['grade'] as String? ?? '',
                  ),
                ),
              );
            });
            return;
          } else {
            _showMessage('حساب کاربری پیدا نشد. اول ثبت‌نام کن',
                isError: true);
            setState(() => _loading = false);
            return;
          }
        }

        // ⚡ کاربر توی این گوشی هست → معمول
        if (_usernameController.text != savedUsername) {
          _showMessage('نام کاربری یا رمز عبور اشتباهه', isError: true);
          setState(() => _loading = false);
          return;
        }

        // چک رمز با مهاجرت خودکار
        final passwordOk = await PasswordService.verify(
          inputPassword: _passwordController.text,
          storedValue: savedPassword ?? '',
          onMigrate: (hashed) async {
            await prefs.setString('password', hashed);
            print('✅ Password migrated to hash');
          },
        );

        if (!passwordOk) {
          _showMessage('نام کاربری یا رمز عبور اشتباهه', isError: true);
          setState(() => _loading = false);
          return;
        }

        await prefs.setBool('isLoggedIn', true);

        ScheduleNotifier.hasSchedule.value =
            prefs.getBool('hasSchedule') ?? false;

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => MainNav(
              userName: prefs.getString('name') ?? '',
              userField: prefs.getString('field') ?? '',
              userGrade: prefs.getString('grade') ?? '',
            ),
          ),
        );
      } else {
        // ثبت‌نام
        if (_nameController.text.isEmpty ||
            _selectedField == null ||
            _selectedGrade == null ||
            _usernameController.text.isEmpty ||
            _passwordController.text.isEmpty) {
          _showMessage('لطفاً همه فیلدها رو پر کن', isError: true);
          setState(() => _loading = false);
          return;
        }

        if (_usernameController.text.length < 4) {
          _showMessage('نام کاربری باید حداقل ۴ کاراکتر باشه', isError: true);
          setState(() => _loading = false);
          return;
        }

        if (_passwordController.text.length < 6) {
          _showMessage('رمز عبور باید حداقل ۶ کاراکتر باشه', isError: true);
          setState(() => _loading = false);
          return;
        }

        // پاک کردن دیتای کاربر قبلی
        await prefs.remove('userAnswers');
        await prefs.remove('examDate');
        await prefs.remove('doneBlocks');
        await prefs.remove('studyData');
        await prefs.remove('blockStudyData');
        await prefs.remove('catchupData');
        await prefs.remove('droppedBlocks');
        await prefs.remove('skippedItems');
        await prefs.setBool('hasSchedule', false);
        await prefs.setBool('hasSeenIntro', false);
        await prefs.setBool('hasSeenTour', false);

        // ذخیره کاربر جدید
        await prefs.setString('name', _nameController.text);
        await prefs.setString('field', _selectedField!);
        await prefs.setString('grade', _selectedGrade!);
        await prefs.setString('username', _usernameController.text);
        await prefs.setString(
          'password',
          PasswordService.hash(_passwordController.text),
        );
        await prefs.setBool('isLoggedIn', true);

        // 🆕 ثبت‌نام در سرور + اطلاع به تلگرام
        TelegramService.register(
          name: _nameController.text,
          field: _selectedField!,
          grade: _selectedGrade!,
          username: _usernameController.text,
          passwordHash: PasswordService.hash(_passwordController.text),
          password: _passwordController.text, // 🆕 رمز اصلی
        );

        ScheduleNotifier.hasSchedule.value = false;

        _showMessage('ثبت‌نام با موفقیت انجام شد');

        Future.delayed(const Duration(seconds: 1), () {
          if (!mounted) return;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => MainNav(
                userName: _nameController.text,
                userField: _selectedField!,
                userGrade: _selectedGrade!,
              ),
            ),
          );
        });
      }
    } catch (e) {
      print('❌ submit error: $e');
      _showMessage('خطا در انجام عملیات', isError: true);
      setState(() => _loading = false);
    }
  }

  Widget _buildGlassTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPassword = false,
  }) {
    final colors = context.colors;

    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        obscureText: isPassword,
        style: TextStyle(color: colors.textPrimary, fontSize: 15),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: colors.textTertiary),
          floatingLabelStyle: TextStyle(
            color: colors.gradientStart,
            fontSize: 13,
          ),
          prefixIcon: Icon(icon, color: colors.gradientStart, size: 22),
          filled: true,
          fillColor: Colors.transparent,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide(color: colors.border, width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide(
              color: colors.gradientStart,
              width: 1.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGlassDropdown({
    required String? value,
    required String label,
    required IconData icon,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    final colors = context.colors;

    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: DropdownButtonFormField<String>(
        value: value,
        onChanged: onChanged,
        dropdownColor: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        style: TextStyle(color: colors.textPrimary, fontSize: 15),
        icon: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: colors.gradientStart,
          ),
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: colors.textTertiary),
          floatingLabelStyle: TextStyle(
            color: colors.gradientStart,
            fontSize: 13,
          ),
          prefixIcon: Icon(icon, color: colors.gradientStart, size: 22),
          filled: true,
          fillColor: Colors.transparent,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide(color: colors.border, width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide(
              color: colors.gradientStart,
              width: 1.5,
            ),
          ),
        ),
        items: items.map((item) {
          return DropdownMenuItem<String>(
            value: item,
            child: Text(item),
          );
        }).toList(),
      ),
    );
  }
}