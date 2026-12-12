import 'package:flutter/material.dart';
import '../../../app_theme.dart';
import '../models/note.dart';
import '../services/notebook_db.dart';

class NoteEditScreen extends StatefulWidget {
  final int notebookId;
  final Note? note;

  const NoteEditScreen({
    super.key,
    required this.notebookId,
    this.note,
  });

  @override
  State<NoteEditScreen> createState() => _NoteEditScreenState();
}

class _NoteEditScreenState extends State<NoteEditScreen> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _contentCtrl;
  late bool _isPinned;
  bool _isNew = false;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _isNew = widget.note == null;
    _titleCtrl = TextEditingController(text: widget.note?.title ?? '');
    _contentCtrl = TextEditingController(text: widget.note?.content ?? '');
    _isPinned = widget.note?.isPinned ?? false;

    // گوش دادن به تغییرات
    _titleCtrl.addListener(_onChanged);
    _contentCtrl.addListener(_onChanged);
  }

  void _onChanged() {
    if (!_hasChanges) {
      setState(() => _hasChanges = true);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  Future<void> _save({bool pop = true}) async {
    final title = _titleCtrl.text.trim();
    final content = _contentCtrl.text.trim();

    if (title.isEmpty && content.isEmpty) {
      if (pop) Navigator.pop(context);
      return;
    }

    if (_isNew) {
      final n = Note(
        notebookId: widget.notebookId,
        title: title,
        content: content,
        isPinned: _isPinned,
      );
      await NotebookDb.instance.addNote(n);
    } else {
      final updated = widget.note!.copyWith(
        title: title,
        content: content,
        isPinned: _isPinned,
      );
      await NotebookDb.instance.updateNote(updated);
    }

    if (!mounted) return;
    if (pop) {
      Navigator.pop(context);
    } else {
      setState(() => _hasChanges = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('✅ ذخیره شد'),
          backgroundColor: context.colors.gradientStart,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  Future<bool> _onBackPressed() async {
    if (!_hasChanges) return true;

    final colors = context.colors;
    final result = await showDialog<String>(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: colors.cardBackground,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'تغییرات ذخیره نشده',
            style: TextStyle(color: colors.textPrimary, fontSize: 15),
          ),
          content: Text(
            'می‌خوای تغییراتت رو ذخیره کنی؟',
            style: TextStyle(color: colors.textSecondary, height: 1.6),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, 'cancel'),
              child: Text('لغو',
                  style: TextStyle(color: colors.textTertiary)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, 'discard'),
              child: const Text('ذخیره نکن',
                  style: TextStyle(color: Color(0xFFEF4444))),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, 'save'),
              child: Text('ذخیره',
                  style: TextStyle(
                    color: colors.gradientStart,
                    fontWeight: FontWeight.w700,
                  )),
            ),
          ],
        ),
      ),
    );

    if (result == 'save') {
      await _save(pop: false);
      return true;
    } else if (result == 'discard') {
      return true;
    }
    return false;
  }

  Future<void> _delete() async {
    if (_isNew) {
      Navigator.pop(context);
      return;
    }
    final colors = context.colors;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: colors.cardBackground,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('حذف یادداشت',
              style: TextStyle(color: colors.textPrimary)),
          content: Text('این یادداشت پاک می‌شه. مطمئنی؟',
              style: TextStyle(color: colors.textSecondary)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('لغو',
                  style: TextStyle(color: colors.textTertiary)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('حذف',
                  style: TextStyle(color: Color(0xFFEF4444))),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await NotebookDb.instance.deleteNote(widget.note!.id!);
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: PopScope(
        canPop: false,
        onPopInvoked: (didPop) async {
          if (didPop) return;
          final ok = await _onBackPressed();
          if (ok && mounted) Navigator.pop(context);
        },
        child: Scaffold(
          backgroundColor: colors.background,
          appBar: AppBar(
            backgroundColor: colors.background,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_forward_rounded,
                  color: colors.textPrimary),
              onPressed: () async {
                final ok = await _onBackPressed();
                if (ok && mounted) Navigator.pop(context);
              },
            ),
            actions: [
              // ⚡ دکمه پین
              IconButton(
                icon: Icon(
                  _isPinned
                      ? Icons.push_pin_rounded
                      : Icons.push_pin_outlined,
                  color: _isPinned
                      ? colors.gradientStart
                      : colors.iconInactive,
                ),
                onPressed: () {
                  setState(() {
                    _isPinned = !_isPinned;
                    _hasChanges = true;
                  });
                },
              ),
              // ⚡ دکمه حذف
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded,
                    color: Color(0xFFEF4444)),
                onPressed: _delete,
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // عنوان
                TextField(
                  controller: _titleCtrl,
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: colors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: 'عنوان یادداشت...',
                    hintStyle: TextStyle(
                      color: colors.textTertiary,
                      fontWeight: FontWeight.w500,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                Container(
                  height: 1,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  color: colors.border.withOpacity(0.4),
                ),
                // متن
                Expanded(
                  child: TextField(
                    controller: _contentCtrl,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontSize: 14,
                      color: colors.textPrimary,
                      height: 1.8,
                    ),
                    decoration: InputDecoration(
                      hintText: 'متن یادداشت رو اینجا بنویس...',
                      hintStyle: TextStyle(color: colors.textTertiary),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // ⚡ دکمه ذخیره (پایین صفحه)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _hasChanges ? () => _save() : null,
                    icon: const Icon(Icons.check_rounded,
                        color: Colors.white, size: 20),
                    label: const Text(
                      'ذخیره یادداشت',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.gradientStart,
                      disabledBackgroundColor:
                          colors.gradientStart.withOpacity(0.3),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}