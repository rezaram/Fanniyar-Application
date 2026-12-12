class Note {
  final int? id;
  final int notebookId;
  final String title;
  final String content;
  final bool isPinned;
  final DateTime createdAt;
  final DateTime updatedAt;

  Note({
    this.id,
    required this.notebookId,
    required this.title,
    required this.content,
    this.isPinned = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'notebookId': notebookId,
        'title': title,
        'content': content,
        'isPinned': isPinned ? 1 : 0,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Note.fromMap(Map<String, dynamic> m) => Note(
        id: m['id'] as int?,
        notebookId: m['notebookId'] as int,
        title: m['title'] as String,
        content: m['content'] as String,
        isPinned: (m['isPinned'] as int? ?? 0) == 1,
        createdAt: DateTime.parse(m['createdAt'] as String),
        updatedAt: DateTime.parse(m['updatedAt'] as String),
      );

  Note copyWith({
    int? id,
    int? notebookId,
    String? title,
    String? content,
    bool? isPinned,
    DateTime? updatedAt,
  }) =>
      Note(
        id: id ?? this.id,
        notebookId: notebookId ?? this.notebookId,
        title: title ?? this.title,
        content: content ?? this.content,
        isPinned: isPinned ?? this.isPinned,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}