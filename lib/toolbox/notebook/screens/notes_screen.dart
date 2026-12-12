import 'package:flutter/material.dart';
import '../../../app_theme.dart';
import '../models/notebook.dart';
import '../models/note.dart';
import '../services/notebook_db.dart';
import 'note_edit_screen.dart';
import '../../../app_colors.dart';
class NotesScreen extends StatefulWidget {
  final Notebook notebook;
  const NotesScreen({super.key, required this.notebook});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  List<Note> _notes = [];
  bool _loading = true;
  bool _searching = false;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({String? query}) async {
    final list = await NotebookDb.instance
        .getNotes(widget.notebook.id!, query: query);
    if (!mounted) return;
    setState(() {
      _notes = list;
      _loading = false;
    });
  }

  Future<void> _addNote() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditScreen(notebookId: widget.notebook.id!),
      ),
    );
    _load(query: _searchCtrl.text);
  }

  Future<void> _openNote(Note n) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditScreen(
          notebookId: widget.notebook.id!,
          note: n,
        ),
      ),
    );
    _load(query: _searchCtrl.text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final nbColor = widget.notebook.color;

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
          title: _searching
              ? TextField(
                  controller: _searchCtrl,
                  autofocus: true,
                  textAlign: TextAlign.right,
                  style: TextStyle(color: colors.textPrimary),
                  onChanged: (v) => _load(query: v),
                  decoration: InputDecoration(
                    hintText: 'جستجو در یادداشت‌ها...',
                    hintStyle: TextStyle(color: colors.textTertiary),
                    border: InputBorder.none,
                  ),
                )
              : Text(
                  '${widget.notebook.emoji}  ${widget.notebook.name}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    color: colors.textPrimary,
                  ),
                ),
          actions: [
            IconButton(
              icon: Icon(
                _searching ? Icons.close_rounded : Icons.search_rounded,
                color: colors.textPrimary,
              ),
              onPressed: () {
                setState(() {
                  _searching = !_searching;
                  if (!_searching) {
                    _searchCtrl.clear();
                    _load();
                  }
                });
              },
            ),
            if (!_searching)
              IconButton(
                icon: Icon(Icons.add_rounded, color: nbColor),
                onPressed: _addNote,
              ),
          ],
        ),
        body: _loading
            ? Center(
                child:
                    CircularProgressIndicator(color: colors.gradientStart))
            : _notes.isEmpty
                ? _buildEmpty()
                : ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: _notes.length,
                    itemBuilder: (_, i) =>
                        _buildNoteCard(_notes[i], nbColor, colors),
                  ),
      ),
    );
  }

  Widget _buildNoteCard(Note n, Color nbColor, AppColors colors) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: () => _openNote(n),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.cardBackground,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: nbColor.withOpacity(0.2),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (n.isPinned)
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Icon(Icons.push_pin_rounded,
                          size: 14, color: nbColor),
                    ),
                  Expanded(
                    child: Text(
                      n.title.isEmpty ? 'بدون عنوان' : n.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: colors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (n.content.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(
                  n.content,
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.textSecondary,
                    height: 1.6,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 8),
              Text(
                _relativeDate(n.updatedAt),
                style: TextStyle(
                  fontSize: 10,
                  color: colors.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _relativeDate(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'همین الان';
    if (diff.inHours < 1) return '${diff.inMinutes} دقیقه پیش';
    if (diff.inDays < 1) return '${diff.inHours} ساعت پیش';
    if (diff.inDays < 7) return '${diff.inDays} روز پیش';
    return '${d.year}/${d.month}/${d.day}';
  }

  Widget _buildEmpty() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('📝', style: TextStyle(fontSize: 60)),
            const SizedBox(height: 16),
            Text(
              _searchCtrl.text.isEmpty
                  ? 'هنوز یادداشتی نداری'
                  : 'یادداشتی پیدا نشد',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: context.colors.textPrimary,
              ),
            ),
          ],
        ),
      );
}