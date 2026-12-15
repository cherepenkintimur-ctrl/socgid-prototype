import '../../data/models/enums.dart';

/// Ответы пользователя на вопросы подбора.
///
/// `null` означает «Не знаю» и нормализуется в `UNKNOWN`.
/// Ответы живут только в оперативной памяти и никуда не сохраняются
/// (в профиль сохраняются только базовые ответы: дети, возраст, категория).
class SelectionProfile {
  const SelectionProfile({
    this.childrenCount,
    this.ageGroup,
    this.beneficiaryCategory,
    this.incomeBelowMinimum,
    this.childHasDisabilityOrHiv,
    this.newbornUnder6Months,
    this.difficultLifeSituation,
    this.housingCostsExceedLimit,
    this.burialGroundExists,
    this.burialApplicant,
    this.specialMerit,
  });

  final int? childrenCount;
  final AgeGroup? ageGroup;
  final BeneficiaryCategory? beneficiaryCategory;
  final bool? incomeBelowMinimum;
  final bool? childHasDisabilityOrHiv;
  final bool? newbornUnder6Months;
  final bool? difficultLifeSituation;
  final bool? housingCostsExceedLimit;
  final bool? burialGroundExists;
  final bool? burialApplicant;
  final bool? specialMerit;

  bool get isEmpty =>
      childrenCount == null &&
      ageGroup == null &&
      beneficiaryCategory == null &&
      incomeBelowMinimum == null &&
      childHasDisabilityOrHiv == null &&
      newbornUnder6Months == null &&
      difficultLifeSituation == null &&
      housingCostsExceedLimit == null &&
      burialGroundExists == null &&
      burialApplicant == null &&
      specialMerit == null;
}
