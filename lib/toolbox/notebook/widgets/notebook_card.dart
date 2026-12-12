import 'package:flutter/material.dart';
import '../../../app_theme.dart';
import '../models/notebook.dart';

class NotebookCard extends StatelessWidget {
  final Notebook notebook;
  final int noteCount;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const NotebookCard({
    super.key,
    required this.notebook,
    required this.noteCount,
    required this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final nbColor = notebook.color;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: nbColor.withOpacity(0.25),
            width: 1.2,
          ),
        ),
        child: Row(
          children: [
            // آیکون دفترچه
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: nbColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Center(
                child: Text(notebook.emoji,
                    style: const TextStyle(fontSize: 26)),
              ),
            ),
            const SizedBox(width: 14),
            // متن
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notebook.name,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$noteCount یادداشت',
                    style: TextStyle(
                      fontSize: 11,
                      color: colors.textTertiary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            // منوی حذف
            if (onDelete != null)
              IconButton(
                icon: Icon(Icons.more_vert_rounded,
                    size: 20, color: colors.iconInactive),
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    backgroundColor: colors.cardBackground,
                    shape: const RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    builder: (_) => Directionality(
                      textDirection: TextDirection.rtl,
                      child: SafeArea(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(height: 8),
                            ListTile(
                              leading: const Icon(Icons.delete_outline_rounded,
                                  color: Color(0xFFEF4444)),
                              title: const Text('حذف دفترچه',
                                  style: TextStyle(color: Color(0xFFEF4444))),
                              onTap: () {
                                Navigator.pop(context);
                                onDelete!();
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              )
            else
              Icon(
                Icons.drag_handle_rounded,
                color: colors.iconInactive,
                size: 22,
              ),
          ],
        ),
      ),
    );
  }
}