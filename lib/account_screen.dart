import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_theme.dart';
import 'main.dart';
import 'user_data_notifier.dart';
import 'app_colors.dart';      // ← این
import 'app_theme.dart';
import 'welcome_screen.dart';
import 'schedule_notifier.dart';
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  // اطلاعات کاربر
  String _name = '';
  String _field = '';
  String _grade = '';
  String _username = '';
  String _password = '';

  // حالت ویرایش هر فیلد
  bool _editingName = false;
  bool _editingField = false;
  bool _editingGrade = false;
  bool _showPassword = false; // 🆕 نمایش/مخفی رمز

  // کنترلرها
  late TextEditingController _nameController;

  // گزینه‌های dropdown
  final List<String> _fields = ['شبکه و نرم‌افزار', 'حسابداری'];
  final List<String> _grades = ['دهم', 'یازدهم', 'دوازدهم'];

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _loadUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  // ============ خوندن اطلاعات از SharedPreferences ============
  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _name = prefs.getString('name') ?? '';
      _field = prefs.getString('field') ?? '';
      _grade = prefs.getString('grade') ?? '';
      _username = prefs.getString('username') ?? '';
      _password = prefs.getString('password') ?? '';
      _nameController.text = _name;
      _isLoading = false;
    });
  }

  // ============ آیا چیزی توی حالت ویرایشه؟ ============
  bool get _hasChanges =>
      _editingName || _editingField || _editingGrade;

  // ============ ذخیره تغییرات ============
  Future<void> _saveChanges() async {
    final prefs = await SharedPreferences.getInstance();

    final newName = _nameController.text.trim();
    final newField = _field;
    final newGrade = _grade;

    if (newName.isEmpty) {
      _showMessage('نام نمی‌تونه خالی باشه', isError: true);
      return;
    }

    await prefs.setString('name', newName);
    await prefs.setString('field', newField);
    await prefs.setString('grade', newGrade);

    UserDataNotifier.name.value = newName;
    UserDataNotifier.field.value = newField;
    UserDataNotifier.grade.value = newGrade;

    if (!mounted) return;

    setState(() {
      _name = newName;
      _editingName = false;
      _editingField = false;
      _editingGrade = false;
    });

    _showMessage('تغییرات ذخیره شد ✅');
  }

  // ============ لغو تغییرات ============
  void _cancelChanges() {
    setState(() {
      _nameController.text = _name;
      _editingName = false;
      _editingField = false;
      _editingGrade = false;
    });
  }

  // ============ خروج از حساب ============
  Future<void> _logout() async {
    final colors = context.colors;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        backgroundColor: colors.cardBackground,
        title: Text(
          'خروج از حساب',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: colors.textPrimary,
          ),
        ),
        content: Text(
          'مطمئنی می‌خوای خارج بشی؟\nاطلاعاتت محفوظ می‌مونه.',
          style: TextStyle(
            color: colors.textSecondary,
            height: 1.6,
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
              'خروج',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', false);

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const WelcomeScreen()),
      (route) => false,
    );
  }

  // ============ پیام ============
  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isError ? const Color(0xFFEF4444) : const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ============ هندل دکمه برگشت ============
  Future<bool> _onWillPop() async {
    if (!_hasChanges) return true;

    final colors = context.colors;

    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        backgroundColor: colors.cardBackground,
        title: Text(
          'تغییرات ذخیره نشده',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: colors.textPrimary,
          ),
        ),
        content: Text(
          'می‌خوای از صفحه خارج بشی؟ تغییرات از بین می‌ره.',
          style: TextStyle(
            color: colors.textSecondary,
            height: 1.6,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'بمون',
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
              'خروج',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    return leave ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldLeave = await _onWillPop();
        if (shouldLeave && mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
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
            onPressed: () async {
              final shouldLeave = await _onWillPop();
              if (shouldLeave && mounted) {
                Navigator.pop(context);
              }
            },
          ),
          title: Text(
            'حساب کاربری',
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
            : Stack(
                children: [
                  SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                    child: Column(
                      children: [
                        const SizedBox(height: 8),
                        _buildAvatar(colors),
                        const SizedBox(height: 24),
                        _buildFieldCard(
                          colors: colors,
                          label: 'نام و نام خانوادگی',
                          icon: Icons.person_outline_rounded,
                          isEditing: _editingName,
                          onEditToggle: () {
                            setState(() => _editingName = !_editingName);
                          },
                          child: _editingName
                              ? _buildTextField(colors, _nameController)
                              : _buildTextValue(colors, _name),
                        ),
                        const SizedBox(height: 12),
                        _buildFieldCard(
                          colors: colors,
                          label: 'رشته تحصیلی',
                          icon: Icons.book_outlined,
                          isEditing: false,
                          onEditToggle: null,   // ⚡ بدون دکمه ویرایش
                          child: _buildTextValue(colors, _field),
                        ),
                        const SizedBox(height: 12),
                        _buildFieldCard(
                          colors: colors,
                          label: 'پایه',
                          icon: Icons.grade_outlined,
                          isEditing: _editingGrade,
                          onEditToggle: () {
                            setState(
                                () => _editingGrade = !_editingGrade);
                          },
                          child: _editingGrade
                              ? _buildDropdown(
                                  colors: colors,
                                  value: _grade,
                                  items: _grades,
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() => _grade = val);
                                    }
                                  },
                                )
                              : _buildTextValue(colors, _grade),
                        ),
                        const SizedBox(height: 12),
                        _buildFieldCard(
                          colors: colors,
                          label: 'نام کاربری',
                          icon: Icons.alternate_email_rounded,
                          isEditing: false,
                          onEditToggle: null,
                          child: _buildTextValue(colors, _username),
                        ),
                        const SizedBox(height: 12),
                        _buildPasswordFieldCard(colors),
                        const SizedBox(height: 24),
                        _buildLogoutButton(colors),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),

                  // FAB اعمال تغییرات
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    bottom: _hasChanges ? 20 : -100,
                    left: 20,
                    right: 20,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 250),
                      opacity: _hasChanges ? 1 : 0,
                      child: _buildApplyFab(colors),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
  // ============ کارت رمز عبور با قابلیت نمایش ============
  Widget _buildPasswordFieldCard(AppColors colors) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.border,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 18,
                color: colors.gradientStart,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'رمز عبور',
                  style: TextStyle(
                    fontSize: 13,
                    color: colors.textTertiary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              // 🆕 دکمه‌ی نمایش/مخفی
              GestureDetector(
                onTap: () {
                  setState(() => _showPassword = !_showPassword);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: _showPassword
                        ? colors.gradientStart.withOpacity(0.1)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _showPassword
                        ? Icons.visibility_rounded
                        : Icons.visibility_off_rounded,
                    size: 18,
                    color: _showPassword
                        ? colors.gradientStart
                        : colors.iconInactive,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // 🆕 نمایش رمز واقعی یا نقطه
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              _showPassword ? _password : '••••••••',
              style: TextStyle(
                fontSize: _showPassword ? 15 : 16,
                color: colors.textPrimary,
                fontWeight: _showPassword ? FontWeight.w600 : FontWeight.w500,
                letterSpacing: _showPassword ? 0 : 2,
                fontFamily: _showPassword ? 'monospace' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
  // ============ آواتار بزرگ ============
  Widget _buildAvatar(AppColors colors) {
    return Hero(
      tag: 'user_avatar',
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 110,
          height: 110,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [colors.gradientStart, colors.gradientEnd],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: colors.gradientStart.withOpacity(0.35),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Center(
            child: Text(
              _name.isNotEmpty ? _name[0] : '?',
              style: const TextStyle(
                fontSize: 44,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ============ کارت هر فیلد ============
  Widget _buildFieldCard({
    required AppColors colors,
    required String label,
    required IconData icon,
    required bool isEditing,
    required VoidCallback? onEditToggle,
    required Widget child,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isEditing
              ? colors.gradientStart.withOpacity(0.5)
              : colors.border,
          width: isEditing ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: colors.gradientStart),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: colors.textTertiary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (onEditToggle != null)
                GestureDetector(
                  onTap: onEditToggle,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: isEditing
                          ? colors.gradientStart.withOpacity(0.1)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isEditing
                          ? Icons.close_rounded
                          : Icons.edit_outlined,
                      size: 18,
                      color: isEditing
                          ? colors.gradientStart
                          : colors.iconInactive,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  // ============ نمایش متن ============
  Widget _buildTextValue(AppColors colors, String value) {
    return Text(
      value.isEmpty ? '—' : value,
      style: TextStyle(
        fontSize: 16,
        color: colors.textPrimary,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  // ============ تکست‌فیلد ============
  Widget _buildTextField(
      AppColors colors, TextEditingController controller) {
    return TextField(
      controller: controller,
      autofocus: true,
      style: TextStyle(
        fontSize: 16,
        color: colors.textPrimary,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        filled: true,
        fillColor: colors.divider,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: colors.gradientStart,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  // ============ دراپ‌داون ============
  Widget _buildDropdown({
    required AppColors colors,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: colors.divider,
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: items.contains(value) ? value : null,
          onChanged: onChanged,
          isExpanded: true,
          dropdownColor: colors.cardBackground,
          borderRadius: BorderRadius.circular(12),
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: colors.gradientStart,
          ),
          style: TextStyle(
            fontSize: 16,
            color: colors.textPrimary,
            fontWeight: FontWeight.w500,
          ),
          items: items
              .map(
                (item) => DropdownMenuItem<String>(
                  value: item,
                  child: Text(item),
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  // ============ دکمه خروج ============
  Widget _buildLogoutButton(AppColors colors) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: OutlinedButton.icon(
        onPressed: _logout,
        icon: const Icon(
          Icons.logout_rounded,
          color: Color(0xFFEF4444),
        ),
        label: const Text(
          'خروج از حساب کاربری',
          style: TextStyle(
            color: Color(0xFFEF4444),
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: BorderSide(
            color: const Color(0xFFEF4444).withOpacity(0.3),
            width: 1.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          backgroundColor: colors.cardBackground,
        ),
      ),
    );
  }

  // ============ FAB اعمال تغییرات ============
  Widget _buildApplyFab(AppColors colors) {
    return Row(
      children: [
        // دکمه لغو
        Expanded(
          flex: 1,
          child: SizedBox(
            height: 56,
            child: OutlinedButton(
              onPressed: _cancelChanges,
              style: OutlinedButton.styleFrom(
                backgroundColor: colors.cardBackground,
                side: BorderSide(
                  color: colors.border,
                  width: 1.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: Text(
                'لغو',
                style: TextStyle(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        // دکمه اعمال
        Expanded(
          flex: 2,
          child: Container(
            height: 56,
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
            child: ElevatedButton.icon(
              onPressed: _saveChanges,
              icon: const Icon(Icons.check_rounded, color: Colors.white),
              label: const Text(
                'اعمال تغییرات',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}