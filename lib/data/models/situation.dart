/// Жизненная ситуация.
class LifeSituation {
  const LifeSituation({
    required this.code,
    required this.title,
    required this.description,
    required this.icon,
    required this.sortOrder,
  });

  final String code;
  final String title;
  final String description;
  final String icon;
  final int sortOrder;
}
