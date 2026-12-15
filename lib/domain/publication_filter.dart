import '../data/models/enums.dart';
import '../data/models/measure.dart';

/// Результат проверки публикации и актуальности меры.
class PublicationCheck {
  const PublicationCheck({
    required this.state,
    required this.visibleInLists,
    required this.verificationStale,
    required this.validityConfirmationStale,
    this.message,
    this.badge,
  });

  final MeasureAccessState state;
  final bool visibleInLists;
  final bool verificationStale;
  final bool validityConfirmationStale;
  final String? message;
  final String? badge;

  bool get canUseActions =>
      state == MeasureAccessState.visible ||
      state == MeasureAccessState.training;

  bool get isBlocked => !canUseActions;

  bool get hasStaleWarning => verificationStale || validityConfirmationStale;
}

/// Единое правило публикации для каталога, ситуаций, подбора и поиска.
class PublicationFilter {
  const PublicationFilter({required this.seedStatus, required this.today});

  final SeedStatus seedStatus;
  final DateTime today;

  PublicationCheck check(Measure measure) {
    final current = DateTime(today.year, today.month, today.day);
    if (measure.status == MeasureStatus.draft) {
      return _blocked(MeasureAccessState.draft, 'Мера не найдена');
    }
    if (measure.status == MeasureStatus.archived) {
      return _blocked(
        MeasureAccessState.archived,
        'Информация временно недоступна или снята с публикации',
      );
    }

    final validFrom = measure.validFrom;
    final validTo = measure.validTo;
    if (validTo != null && validTo.isBefore(current)) {
      return _blocked(MeasureAccessState.expired, 'Мера утратила силу');
    }
    if (validFrom != null && validFrom.isAfter(current)) {
      return _blocked(MeasureAccessState.future, 'Мера ещё не вступила в силу');
    }

    if (measure.verificationStatus == VerificationStatus.unverified ||
        measure.verifiedAt == null ||
        (measure.verifiedBy?.trim().isEmpty ?? true)) {
      return _blocked(MeasureAccessState.unverified, 'Сведения не проверены');
    }

    if (measure.verificationStatus == VerificationStatus.training &&
        seedStatus != SeedStatus.draftSeed) {
      return _blocked(MeasureAccessState.unverified, 'Сведения не проверены');
    }

    if (measure.validityConfirmed && measure.validityConfirmedAt == null) {
      return _blocked(
        MeasureAccessState.validityUnknown,
        'Сведения о сроке действия требуют уточнения',
      );
    }
    if (measure.hasNullValidityDate && !measure.validityConfirmed) {
      return _blocked(
        MeasureAccessState.validityUnknown,
        'Сведения о сроке действия требуют уточнения',
      );
    }
    if (measure.validityConfirmedAt != null &&
        measure.validityConfirmedAt!.isAfter(current)) {
      return _blocked(
        MeasureAccessState.validityUnknown,
        'Сведения о сроке действия требуют уточнения',
      );
    }

    final verificationStale = measure.verificationStale(current);
    final validityStale = measure.validityConfirmationStale(current);

    if (measure.verificationStatus == VerificationStatus.training) {
      return PublicationCheck(
        state: MeasureAccessState.training,
        visibleInLists: true,
        verificationStale: verificationStale,
        validityConfirmationStale: validityStale,
        message: 'Учебный пример, не проверено',
        badge: 'Учебный пример',
      );
    }

    return PublicationCheck(
      state: MeasureAccessState.visible,
      visibleInLists: true,
      verificationStale: verificationStale,
      validityConfirmationStale: validityStale,
      badge: verificationStale || validityStale
          ? null
          : 'Проверено командой проекта по официальным источникам',
    );
  }

  PublicationCheck _blocked(MeasureAccessState state, String message) {
    return PublicationCheck(
      state: state,
      visibleInLists: false,
      verificationStale: false,
      validityConfirmationStale: false,
      message: message,
    );
  }
}
