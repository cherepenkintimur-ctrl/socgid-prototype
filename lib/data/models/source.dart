/// Источник сведений о мере. В seed встроен в меру.
class Source {
  const Source({
    required this.code,
    required this.title,
    required this.url,
    required this.accessedAt,
    required this.isPrimary,
    required this.note,
    required this.sortOrder,
  });

  final String code;
  final String title;
  final String url;
  final DateTime accessedAt;
  final bool isPrimary;
  final String note;
  final int sortOrder;
}
