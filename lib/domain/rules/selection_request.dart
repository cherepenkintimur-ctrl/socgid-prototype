/// Контекст перехода в подбор.
class SelectionRequest {
  const SelectionRequest({
    required this.situationCode,
    required this.territoryCode,
    this.measureCode,
  });

  final String situationCode;
  final String territoryCode;
  final String? measureCode;

  SelectionRequest copyWith({
    String? situationCode,
    String? territoryCode,
    String? measureCode,
    bool clearMeasure = false,
  }) {
    return SelectionRequest(
      situationCode: situationCode ?? this.situationCode,
      territoryCode: territoryCode ?? this.territoryCode,
      measureCode: clearMeasure ? null : (measureCode ?? this.measureCode),
    );
  }
}
