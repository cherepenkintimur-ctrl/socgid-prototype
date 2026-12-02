/// Категория меры для фильтра каталога.
///
/// Это не категория получателя: категория получателя задаётся отдельным
/// перечислением `BeneficiaryCategory` и используется только в правилах.
class Category {
  const Category({
    required this.code,
    required this.name,
    required this.description,
    required this.sortOrder,
  });

  final String code;
  final String name;
  final String description;
  final int sortOrder;
}
