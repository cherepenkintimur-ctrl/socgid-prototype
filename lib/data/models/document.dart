/// Документ, который может потребоваться по мере.
class Document {
  const Document({
    required this.code,
    required this.name,
    required this.description,
  });

  final String code;
  final String name;
  final String description;
}
