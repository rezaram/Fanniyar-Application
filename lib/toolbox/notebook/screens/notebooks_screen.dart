import 'package:flutter/material.dart';
import '../../../app_theme.dart';
import '../models/notebook.dart';
import '../services/notebook_db.dart';
import '../widgets/notebook_card.dart';
import '../widgets/create_notebook_sheet.dart';
import 'notes_screen.dart';

class NotebooksScreen extends StatefulWidget {
  const NotebooksScreen({super.key});

  @override
  State<NotebooksScreen> createState() => _NotebooksScreenState();
}

class _NotebooksScreenState extends State<NotebooksScreen> {
  List<Notebook> _notebooks = [];
  Map<int, int> _counts = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await NotebookDb.instance.getNotebooks();
    final counts = <int, int>{};
    for (final n in list) {
      counts[n.id!] = await NotebookDb.instance.countNotes(n.id!);
    }
    if (!mounted) return;
    setState(() {
      _notebooks = list;
      _counts = counts;
      _loading = false;
    });
  }

  Future<void> _createNotebook() async {
    final result = await showModalBottomSheet<Notebook>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CreateNotebookSheet(),
    );
    if (result != null) {
      await NotebookDb.instance.addNotebook(result);
      _load();
    }
  }

  Future<void> _openNotebook(Notebook nb) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NotesScreen(notebook: nb),
      ),
    );
    _load();
  }

  Future<void> _reorder(int oldIdx, int newIdx) async {
    if (newIdx > oldIdx) newIdx -= 1;
    final item = _notebooks.removeAt(oldIdx);
    _notebooks.insert(newIdx, item);
    setState(() {});
    await NotebookDb.instance
        .updateNotebookOrder(_notebooks.map((e) => e.id!).toList());
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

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
            '📓 دفترچه‌ها',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: colors.textPrimary,
            ),
          ),
          actions: [
            IconButton(
              icon: Icon(Icons.add_rounded, color: colors.gradientStart),
              onPressed: _createNotebook,
            ),
          ],
        ),
        body: _loading
            ? Center(
                child: CircularProgressIndicator(
                  color: colors.gradientStart,
                ),
              )
            : _notebooks.isEmpty
                ? _buildEmpty()
                : ReorderableListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: _notebooks.length,
                    onReorder: _reorder,
                    proxyDecorator: (child, index, animation) => Material(
                      color: Colors.transparent,
                      child: child,
                    ),
                    itemBuilder: (context, i) {
                      final nb = _notebooks[i];
                      return Padding(
                        key: ValueKey(nb.id),
                        padding: const EdgeInsets.only(bottom: 12),
                        child: NotebookCard(
                          notebook: nb,
                          noteCount: _counts[nb.id] ?? 0,
                          onTap: () => _openNotebook(nb),
                          onDelete: nb.isDefault
                              ? null
                              : () async {
                                  final ok = await _confirmDelete(nb);
                                  if (ok) {
                                    await NotebookDb.instance
                                        .deleteNotebook(nb.id!);
                                    _load();
                                  }
                                },
                        ),
                      );
                    },
                  ),
      ),
    );
  }

  Widget _buildEmpty() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('📓', style: TextStyle(fontSize: 60)),
            const SizedBox(height: 16),
            Text(
              'هنوز دفترچه‌ای نداری',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: context.colors.textPrimary,
              ),
            ),
          ],
        ),
      );

  Future<bool> _confirmDelete(Notebook nb) async {
    final colors = context.colors;
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: colors.cardBackground,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('حذف دفترچه', style: TextStyle(color: colors.textPrimary)),
          content: Text(
            'دفترچه‌ی «${nb.name}» و همه‌ی یادداشت‌هاش پاک می‌شن. مطمئنی؟',
            style: TextStyle(color: colors.textSecondary, height: 1.6),
          ),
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
    return result ?? false;
  }
}