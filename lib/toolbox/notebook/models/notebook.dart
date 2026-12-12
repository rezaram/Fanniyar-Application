import 'package:flutter/material.dart';

class Notebook {
  final int? id;
  final String name;
  final String emoji;
  final int colorValue;
  final bool isDefault;
  final int sortOrder;
  final DateTime createdAt;

  Notebook({
    this.id,
    required this.name,
    required this.emoji,
    required this.colorValue,
    this.isDefault = false,
    this.sortOrder = 0,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Color get color => Color(colorValue);

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'emoji': emoji,
        'colorValue': colorValue,
        'isDefault': isDefault ? 1 : 0,
        'sortOrder': sortOrder,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Notebook.fromMap(Map<String, dynamic> m) => Notebook(
        id: m['id'] as int?,
        name: m['name'] as String,
        emoji: m['emoji'] as String,
        colorValue: m['colorValue'] as int,
        isDefault: (m['isDefault'] as int? ?? 0) == 1,
        sortOrder: m['sortOrder'] as int? ?? 0,
        createdAt: DateTime.parse(m['createdAt'] as String),
      );

  Notebook copyWith({
    int? id,
    String? name,
    String? emoji,
    int? colorValue,
    bool? isDefault,
    int? sortOrder,
  }) =>
      Notebook(
        id: id ?? this.id,
        name: name ?? this.name,
        emoji: emoji ?? this.emoji,
        colorValue: colorValue ?? this.colorValue,
        isDefault: isDefault ?? this.isDefault,
        sortOrder: sortOrder ?? this.sortOrder,
        createdAt: createdAt,
      );
}