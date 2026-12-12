/// 📚 مدل تکنیک مطالعه
class StudyTechnique {
  final String id;
  final String emoji;
  final String title;
  final String subtitle;
  final String category; // 'base', 'konkur', 'technical', 'advanced'
  final String goal;
  final String description;
  final List<String> benefits;
  final List<String> steps;
  final String tip;
  final String duration;
  final String level;

  const StudyTechnique({
    required this.id,
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.goal,
    required this.description,
    required this.benefits,
    required this.steps,
    required this.tip,
    required this.duration,
    required this.level,
  });
}