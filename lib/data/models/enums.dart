/// Перечисления предметной области «СоцГид».
///
/// В seed используются строковые коды (`snake_case`), в Dart — `camelCase`.
/// Преобразование выполняется только в `SeedMapper`.
library;

enum MeasureStatus {
  draft('draft'),
  published('published'),
  archived('archived');

  const MeasureStatus(this.code);

  final String code;

  static MeasureStatus? fromCode(String? code) {
    for (final value in values) {
      if (value.code == code) {
        return value;
      }
    }
    return null;
  }
}

enum VerificationStatus {
  verified('verified'),
  training('training'),
  unverified('unverified');

  const VerificationStatus(this.code);

  final String code;

  static VerificationStatus? fromCode(String? code) {
    for (final value in values) {
      if (value.code == code) {
        return value;
      }
    }
    return null;
  }
}

enum SeedStatus {
  draftSeed('draft_seed'),
  verified('verified');

  const SeedStatus(this.code);

  final String code;

  static SeedStatus? fromCode(String? code) {
    for (final value in values) {
      if (value.code == code) {
        return value;
      }
    }
    return null;
  }
}

enum TerritoryLevel {
  federal('federal'),
  regional('regional'),
  municipal('municipal');

  const TerritoryLevel(this.code);

  final String code;

  static TerritoryLevel? fromCode(String? code) {
    for (final value in values) {
      if (value.code == code) {
        return value;
      }
    }
    return null;
  }
}

enum RuleOperator {
  and('AND'),
  or('OR');

  const RuleOperator(this.code);

  final String code;

  static RuleOperator? fromCode(String? code) {
    for (final value in values) {
      if (value.code == code) {
        return value;
      }
    }
    return null;
  }
}

enum RuleField {
  childrenCount('children_count', 'Число детей'),
  ageGroup('age_group', 'Возраст заявителя'),
  beneficiaryCategory('beneficiary_category', 'Категория заявителя'),
  incomeBelowMinimum(
    'income_below_minimum',
    'Доход ниже прожиточного минимума',
  ),
  childHasDisabilityOrHiv(
    'child_has_disability_or_hiv',
    'Ребёнок с инвалидностью или ВИЧ',
  ),
  newbornUnder6Months('newborn_under_6_months', 'Ребёнку нет 6 месяцев'),
  difficultLifeSituation(
    'difficult_life_situation',
    'Трудная жизненная ситуация',
  ),
  housingCostsExceedLimit(
    'housing_costs_exceed_limit',
    'Расходы на ЖКУ выше допустимой доли',
  ),
  burialGroundExists(
    'burial_ground_exists',
    'Основание для пособия на погребение',
  ),
  burialApplicant('burial_applicant', 'Заявитель организует погребение'),
  specialMerit('special_merit', 'Особые заслуги по Закону № 8-ОЗ');

  const RuleField(this.code, this.label);

  final String code;
  final String label;

  static RuleField? fromCode(String? code) {
    for (final value in values) {
      if (value.code == code) {
        return value;
      }
    }
    return null;
  }
}

enum RuleOp {
  gte('>=', 'не меньше'),
  lte('<=', 'не больше'),
  eq('==', 'равно'),
  inList('in', 'одно из'),
  notIn('not_in', 'не входит в');

  const RuleOp(this.code, this.label);

  final String code;
  final String label;

  static RuleOp? fromCode(String? code) {
    for (final value in values) {
      if (value.code == code) {
        return value;
      }
    }
    return null;
  }
}

enum AgeGroup {
  under18('under_18', 'До 18 лет'),
  age18to59('18_59', '18–59 лет'),
  age60plus('60_plus', '60 лет и старше');

  const AgeGroup(this.code, this.label);

  final String code;
  final String label;

  static AgeGroup? fromCode(String? code) {
    for (final value in values) {
      if (value.code == code) {
        return value;
      }
    }
    return null;
  }
}

enum BeneficiaryCategory {
  none('none', 'Нет льготной категории'),
  disabled('disabled', 'Инвалидность'),
  veteran('veteran', 'Ветеран'),
  pensioner('pensioner', 'Пенсионер'),
  largeFamily('large_family', 'Многодетная семья'),
  militaryFamily('military_family', 'Семья военнослужащего'),
  other('other', 'Другая категория');

  const BeneficiaryCategory(this.code, this.label);

  final String code;
  final String label;

  static BeneficiaryCategory? fromCode(String? code) {
    for (final value in values) {
      if (value.code == code) {
        return value;
      }
    }
    return null;
  }
}

/// Итог подбора для конкретной меры.
enum EligibilityStatus {
  eligible('eligible', 'Подходит'),
  needsCheck('needs_check', 'Нужно уточнить'),
  notEligible('not_eligible', 'Не подходит');

  const EligibilityStatus(this.code, this.label);

  final String code;
  final String label;
}

/// Состояние меры при открытии по коду.
enum MeasureAccessState {
  visible,
  notFound,
  draft,
  archived,
  expired,
  future,
  unverified,
  training,
  validityUnknown,
  wrongTerritory,
}

const Set<String> beneficiaryCategoryCodes = {
  'none',
  'disabled',
  'veteran',
  'large_family',
  'military_family',
  'other',
};

const Set<String> ageGroupCodes = {'under_18', '18_59', '60_plus'};

const Set<String> ruleFieldCodes = {
  'children_count',
  'age_group',
  'beneficiary_category',
  'income_below_minimum',
  'child_has_disability_or_hiv',
  'newborn_under_6_months',
  'difficult_life_situation',
  'housing_costs_exceed_limit',
  'burial_ground_exists',
  'burial_applicant',
  'special_merit',
};

const Set<String> booleanRuleFieldCodes = {
  'income_below_minimum',
  'child_has_disability_or_hiv',
  'newborn_under_6_months',
  'difficult_life_situation',
  'housing_costs_exceed_limit',
  'burial_ground_exists',
  'burial_applicant',
  'special_merit',
};

const Set<String> ruleOpCodes = {'>=', '<=', '==', 'in', 'not_in'};
