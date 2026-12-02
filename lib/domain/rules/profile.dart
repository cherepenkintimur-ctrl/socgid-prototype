import '../../data/models/enums.dart';

/// Ответы пользователя на вопросы подбора.
///
/// `null` означает «Не знаю» и нормализуется в `UNKNOWN`.
/// Ответы живут только в оперативной памяти и никуда не сохраняются.
class SelectionProfile {
  const SelectionProfile({
    this.childrenCount,
    this.ageGroup,
    this.beneficiaryCategory,
  });

  final int? childrenCount;
  final AgeGroup? ageGroup;
  final BeneficiaryCategory? beneficiaryCategory;

  bool get isEmpty =>
      childrenCount == null && ageGroup == null && beneficiaryCategory == null;
}
