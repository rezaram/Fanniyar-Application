import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_theme.dart';
import 'theme_provider.dart';

class ThemeOption {
  final String id;
  final String name;
  final Color color1;
  final Color color2;

  const ThemeOption({
    required this.id,
    required this.name,
    required this.color1,
    required this.color2,
  });
}

class ThemesScreen extends StatefulWidget {
  const ThemesScreen({super.key});

  @override
  State<ThemesScreen> createState() => _ThemesScreenState();
}

class _ThemesScreenState extends State<ThemesScreen> {
  final List<ThemeOption> _themes = const [
    ThemeOption(
      id: 'blue',
      name: 'آبی',
      color1: Color(0xFF3B82F6),
      color2: Color(0xFFA855F7),
    ),
    ThemeOption(
      id: 'purple',
      name: 'بنفش',
      color1: Color(0xFFA855F7),
      color2: Color(0xFFEC4899),
    ),
    ThemeOption(
      id: 'green',
      name: 'سبز',
      color1: Color(0xFF10B981),
      color2: Color(0xFF06B6D4),
    ),
    ThemeOption(
      id: 'orange',
      name: 'نارنجی',
      color1: Color(0xFFF59E0B),
      color2: Color(0xFFEF4444),
    ),
    ThemeOption(
      id: 'pink',
      name: 'صورتی',
      color1: Color(0xFFEC4899),
      color2: Color(0xFF8B5CF6),
    ),
  ];

  String _selectedThemeId = 'blue';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSelectedTheme();
  }

  Future<void> _loadSelectedTheme() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _selectedThemeId = prefs.getString('themeId') ?? 'blue';
      _isLoading = false;
    });
  }

  Future<void> _selectTheme(String id) async {
    if (_selectedThemeId == id) return;

    setState(() => _selectedThemeId = id);

    // هم توی SharedPreferences ذخیره کن
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('themeId', id);

    // هم ThemeProvider رو آپدیت کن (تا کل اپ عوض بشه)
    await ThemeProvider.setTheme(id);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: colors.textPrimary,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'تم برنامه',
          style: TextStyle(
            color: colors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                color: colors.gradientStart,
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'یه تم رو انتخاب کن',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'رنگ‌بندی کل اپ بر اساس انتخاب تو عوض میشه',
                    style: TextStyle(
                      fontSize: 13,
                      color: colors.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ..._themes.map(
                    (theme) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _buildThemeCard(theme),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildThemeCard(ThemeOption theme) {
    final isSelected = _selectedThemeId == theme.id;

    return GestureDetector(
      onTap: () => _selectTheme(theme.id),
      child: AnimatedScale(
        scale: isSelected ? 1.0 : 0.98,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          height: 90,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              colors: [theme.color1, theme.color2],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: theme.color1.withOpacity(isSelected ? 0.45 : 0.2),
                blurRadius: isSelected ? 20 : 10,
                offset: const Offset(0, 8),
              ),
            ],
            border: isSelected
                ? Border.all(color: Colors.white, width: 2.5)
                : null,
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        theme.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    AnimatedScale(
                      scale: isSelected ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutBack,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          color: theme.color1,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}