import 'models/enums.dart';
import 'models/measure.dart' show oneYearBefore;
import 'seed_mapper.dart' show parseCalendarDate, parseIsoUtc;

/// Результат проверки seed.
class SeedValidationReport {
  const SeedValidationReport({
    required this.errors,
    required this.warnings,
    required this.stats,
    required this.metaVersion,
    required this.metaStatus,
    required this.releaseMode,
  });

  final List<String> errors;
  final List<String> warnings;
  final Map<String, int> stats;
  final String? metaVersion;
  final String? metaStatus;
  final bool releaseMode;

  bool get hasErrors => errors.isNotEmpty;
  bool get isValid => errors.isEmpty;

  String toText() {
    final buffer = StringBuffer()
      ..writeln('SEED VALIDATION')
      ..writeln(
        'territories=${stats['territories']} categories=${stats['categories']} '
        'situations=${stats['situations']} documents=${stats['documents']} '
        'measures=${stats['measures']} authorities=${stats['authorities'] ?? 0} '
        'rule_groups=${stats['ruleGroups']} '
        'rules=${stats['rules']} sources=${stats['sources']}',
      )
      ..writeln(
        'meta version=${metaVersion ?? '?'} status=${metaStatus ?? '?'}',
      )
      ..writeln(
        'published=${stats['published']} training=${stats['training']} '
        'manual-check=${stats['manualCheck']} income-dependent=${stats['incomeDependent']}',
      );

    if (warnings.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('WARNINGS');
      for (final warning in warnings) {
        buffer.writeln('- $warning');
      }
    }

    if (errors.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('ERRORS');
      for (final error in errors) {
        buffer.writeln('- $error');
      }
      if (releaseMode) {
        buffer.writeln();
        buffer.writeln('RELEASE BLOCKED');
      }
    } else {
      buffer
        ..writeln()
        ..writeln(releaseMode ? 'OK: release seed is valid' : 'OK: no errors');
    }

    return buffer.toString();
  }
}

/// Проверка целостности seed. Тот же набор правил используется приложением
/// и CLI `tool/validate_seed.dart`.
class SeedValidator {
  const SeedValidator._();

  static const String expectedVersion = '2.5';

  static SeedValidationReport validate(
    Object? json, {
    DateTime? today,
    bool release = false,
  }) {
    final normalizedToday = _dateOnly(today ?? DateTime.now());
    final validator = _Validator(json, normalizedToday, release);
    return validator.run();
  }
}

class _Validator {
  _Validator(this.raw, this.today, this.release);

  final Object? raw;
  final DateTime today;
  final bool release;

  final List<String> errors = [];
  final List<String> warnings = [];
  final Map<String, int> stats = {};

  Map<String, dynamic> data = const {};
  Map<String, Map<String, dynamic>> territories = {};
  Map<String, Map<String, dynamic>> categories = {};
  Map<String, Map<String, dynamic>> situations = {};
  Map<String, Map<String, dynamic>> documents = {};
  Map<String, Map<String, dynamic>> measures = {};
  Map<String, Map<String, dynamic>> authorities = {};

  final Set<String> allSourceCodes = {};
  final Set<String> allGroupCodes = {};
  final Map<String, int> publishedBySituation = {};
  final Set<String> usedCategories = {};
  final List<String> trainingMeasures = [];

  String? metaStatus;

  SeedValidationReport run() {
    if (raw is! Map<String, dynamic>) {
      _error('Корень seed должен быть объектом JSON.');
      return _report();
    }
    data = raw as Map<String, dynamic>;
    final rawMeta = data['_meta'];
    if (rawMeta is Map<String, dynamic>) {
      metaStatus = rawMeta['status'] as String?;
    }
    _checkTextCorruption(data, 'seed');

    for (final key in const [
      'territories',
      'categories',
      'situations',
      'documents',
      'measures',
    ]) {
      if (data[key] is! List) {
        _error('top-level $key must be a list');
      }
    }
    if (data['authorities'] != null && data['authorities'] is! List) {
      _error('top-level authorities must be a list');
    }

    territories = _indexByCode(data['territories'], 'territory');
    categories = _indexByCode(data['categories'], 'category');
    situations = _indexByCode(data['situations'], 'situation');
    documents = _indexByCode(data['documents'], 'document');
    measures = _indexByCode(data['measures'], 'measure');
    authorities = _indexByCode(data['authorities'], 'authority');

    stats['territories'] = territories.length;
    stats['categories'] = categories.length;
    stats['situations'] = situations.length;
    stats['documents'] = documents.length;
    stats['measures'] = measures.length;
    stats['authorities'] = authorities.length;

    for (final code in situations.keys) {
      publishedBySituation[code] = 0;
    }

    _validateTerritories();
    _validateCategories();
    _validateSituations();
    _validateDocuments();
    _validateAuthorities();
    _validateMeasures();
    _validateCrossEntityCodes();
    _validateDemoMeasures();
    _validateCoverage();
    _validateMeta();
    _validateReleaseGate();

    return _report();
  }

  SeedValidationReport _report() {
    return SeedValidationReport(
      errors: List.unmodifiable(errors),
      warnings: List.unmodifiable(warnings),
      stats: Map.unmodifiable(stats),
      metaVersion: _string(
        data['_meta'] is Map ? (data['_meta'] as Map)['version'] : null,
      ),
      metaStatus: metaStatus,
      releaseMode: release,
    );
  }

  void _validateTerritories() {
    for (final entry in territories.entries) {
      final code = entry.key;
      final item = entry.value;
      if (!_nonEmpty(item['name'])) {
        _error('territory $code: empty name');
      }
      final level = item['level'];
      if (level is! String ||
          !const {'federal', 'regional', 'municipal'}.contains(level)) {
        _error('territory $code: bad level ${_quote(level)}');
      }
      final parent = item['parent_code'];
      if (parent != null) {
        if (parent is! String || !territories.containsKey(parent)) {
          _error('territory $code: unknown parent_code ${_quote(parent)}');
        } else if (level == 'regional' &&
            territories[parent]?['level'] != 'federal') {
          _error('territory $code: regional parent must be federal');
        } else if (level == 'municipal' &&
            territories[parent]?['level'] != 'regional') {
          _error('territory $code: municipal parent must be regional');
        }
      }
    }
  }

  void _validateCategories() {
    for (final entry in categories.entries) {
      final code = entry.key;
      final item = entry.value;
      if (!_nonEmpty(item['name'])) {
        _error('category $code: empty name');
      }
      if (!_isInt(item['sort_order'])) {
        _error('category $code: sort_order must be integer');
      }
    }
  }

  void _validateSituations() {
    for (final entry in situations.entries) {
      final code = entry.key;
      final item = entry.value;
      if (!_nonEmpty(item['title'])) {
        _error('situation $code: empty title');
      }
      if (!_nonEmpty(item['description'])) {
        _warning('situation $code: empty description');
      }
      if (!_isInt(item['sort_order'])) {
        _error('situation $code: sort_order must be integer');
      }
    }
  }

  void _validateDocuments() {
    for (final entry in documents.entries) {
      final code = entry.key;
      if (!_nonEmpty(entry.value['name'])) {
        _error('document $code: empty name');
      }
    }
  }

  void _validateAuthorities() {
    const kinds = {'kszn', 'mfc', 'sfr', 'kcson', 'administration', 'other'};
    for (final entry in authorities.entries) {
      final code = entry.key;
      final item = entry.value;
      if (!_nonEmpty(item['name'])) {
        _error('authority $code: empty name');
      }
      if (!_nonEmpty(item['short_name'])) {
        _error('authority $code: empty short_name');
      }
      final kind = item['kind'];
      if (kind is! String || !kinds.contains(kind)) {
        _error('authority $code: bad kind ${_quote(kind)}');
      }
      final territory = item['territory'];
      if (territory is! String || !territories.containsKey(territory)) {
        _error('authority $code: unknown territory ${_quote(territory)}');
      }
      if (!_nonEmpty(item['address'])) {
        _error('authority $code: empty address');
      }
      if (!_nonEmpty(item['hours'])) {
        _warning('authority $code: empty hours');
      }
      if (!_isInt(item['sort_order'])) {
        _error('authority $code: sort_order must be integer');
      }
      final latitude = item['latitude'];
      final longitude = item['longitude'];
      if (latitude is! num || latitude < -90 || latitude > 90) {
        _error('authority $code: latitude must be a number from -90 to 90');
      }
      if (longitude is! num || longitude < -180 || longitude > 180) {
        _error('authority $code: longitude must be a number from -180 to 180');
      }
      if (!_nonEmpty(item['coordinates_note'])) {
        _warning('authority $code: empty coordinates_note');
      }
      if (item['aliases'] != null) {
        final aliases = item['aliases'];
        if (aliases is! List || aliases.any((alias) => !_nonEmpty(alias))) {
          _error(
            'authority $code: aliases must be a list of non-empty strings',
          );
        }
      }
      for (final field in const ['source_url', 'website']) {
        final value = item[field];
        if (value != null && !_nonEmpty(value)) {
          _warning('authority $code: empty $field');
        }
      }
      if (item['accessed_at'] != null) {
        _parseCalendarField(item['accessed_at'], 'authority $code/accessed_at');
      }
    }
  }

  void _validateMeasures() {
    for (final entry in measures.entries) {
      final code = entry.key;
      final measure = entry.value;
      _validateMeasureText(code, measure);
      _validateMeasureTerritory(code, measure);
      _validateMeasureTimestamps(code, measure);
      _validateMeasureSituations(code, measure);
      _validateMeasureDocuments(code, measure);
      final primaryCount = _validateMeasureSources(code, measure);
      _validateMeasureRules(code, measure);
      _validateMeasureStatus(code, measure, primaryCount);
      _validateMeasureVerification(code, measure);
      _validateMeasureDates(code, measure);
      _validateManualCheck(code, measure);
    }
  }

  void _validateMeasureText(String code, Map<String, dynamic> measure) {
    for (final field in const [
      'title',
      'short_description',
      'full_description',
      'who_is_eligible',
      'application_channel',
      'authority',
      'deadline_text',
      'processing_text',
      'legal_basis',
    ]) {
      if (!_nonEmpty(measure[field])) {
        _error('$code: empty $field');
      }
    }

    final category = measure['category'];
    if (category is! String || !categories.containsKey(category)) {
      _error('$code: unknown category ${_quote(category)}');
    } else {
      usedCategories.add(category);
    }
  }

  void _validateMeasureTerritory(String code, Map<String, dynamic> measure) {
    final territoryCode = measure['territory'];
    if (territoryCode is! String || !territories.containsKey(territoryCode)) {
      _error('$code: unknown territory ${_quote(territoryCode)}');
      return;
    }
    final territory = territories[territoryCode]!;
    if (measure['level'] != territory['level']) {
      _error(
        '$code: level ${_quote(measure['level'])} != territory level '
        '${_quote(territory['level'])}',
      );
    }
  }

  void _validateMeasureTimestamps(String code, Map<String, dynamic> measure) {
    final created = _parseIsoField(measure['created_at'], '$code/created_at');
    final updated = _parseIsoField(measure['updated_at'], '$code/updated_at');
    if (created != null && updated != null && updated.isBefore(created)) {
      _error('$code: updated_at earlier than created_at');
    }
  }

  void _validateMeasureSituations(String code, Map<String, dynamic> measure) {
    final rawLinks = measure['situations'];
    if (rawLinks is! List || rawLinks.isEmpty) {
      _error('$code: no situations');
      return;
    }
    final seen = <String>{};
    final orders = <int>{};
    for (var index = 0; index < rawLinks.length; index++) {
      final link = rawLinks[index];
      if (link is! Map<String, dynamic>) {
        _error('$code: situation link must be an object');
        continue;
      }
      final situationCode = link['code'];
      if (situationCode is! String || !situations.containsKey(situationCode)) {
        _error('$code: unknown situation ${_quote(situationCode)}');
      }
      if (situationCode is String) {
        if (!seen.add(situationCode)) {
          _error('$code: duplicate situation link ${_quote(situationCode)}');
        }
      }
      if (!_nonEmpty(link['relevance_note'])) {
        _warning('$code/${_quote(situationCode)}: empty relevance_note');
      }
      final order = link['sort_order'];
      if (!_isInt(order)) {
        _error(
          '$code/${_quote(situationCode)}: situation sort_order must be integer',
        );
      } else if (!orders.add(order as int)) {
        _error('$code: duplicate situation sort_order $order');
      }
    }
  }

  void _validateMeasureDocuments(String code, Map<String, dynamic> measure) {
    final rawLinks = measure['documents'];
    if (rawLinks is! List || rawLinks.isEmpty) {
      _error('$code: no documents');
      return;
    }
    final seen = <String>{};
    final orders = <int>{};
    for (var index = 0; index < rawLinks.length; index++) {
      final link = rawLinks[index];
      if (link is! Map<String, dynamic>) {
        _error('$code: document link must be an object');
        continue;
      }
      final documentCode = link['code'];
      if (documentCode is! String || !documents.containsKey(documentCode)) {
        _error('$code: unknown document ${_quote(documentCode)}');
      }
      if (documentCode is String) {
        if (!seen.add(documentCode)) {
          _error('$code: duplicate document link ${_quote(documentCode)}');
        }
      }
      if (link['required'] is! bool) {
        _error('$code/${_quote(documentCode)}: required must be boolean');
      }
      final copies = link['copies'];
      if (!_isInt(copies) || (copies as int) < 1) {
        _error(
          '$code/${_quote(documentCode)}: copies must be positive integer',
        );
      }
      if (!link.containsKey('validity_text')) {
        _error('$code/${_quote(documentCode)}: validity_text missing');
      } else if (!_nonEmpty(link['validity_text'])) {
        _warning('$code/${_quote(documentCode)}: empty validity_text');
      }
      final order = link['sort_order'];
      if (!_isInt(order)) {
        _error(
          '$code/${_quote(documentCode)}: document sort_order must be integer',
        );
      } else if (!orders.add(order as int)) {
        _error('$code: duplicate document sort_order $order');
      }
    }
  }

  int _validateMeasureSources(String code, Map<String, dynamic> measure) {
    final rawLinks = measure['sources'];
    if (rawLinks is! List || rawLinks.isEmpty) {
      _error('$code: no sources');
      return 0;
    }
    final seen = <String>{};
    final orders = <int>{};
    var primaryCount = 0;
    for (var index = 0; index < rawLinks.length; index++) {
      final link = rawLinks[index];
      if (link is! Map<String, dynamic>) {
        _error('$code: source link must be an object');
        continue;
      }
      final sourceCode = link['code'];
      if (!_nonEmpty(sourceCode)) {
        _error('$code: source without code');
        continue;
      }
      final source = sourceCode as String;
      if (!seen.add(source)) {
        _error('$code: duplicate source link ${_quote(source)}');
      }
      if (!allSourceCodes.add(source)) {
        _error('duplicate Source.code across measures: ${_quote(source)}');
      }
      if (!_nonEmpty(link['title'])) {
        _error('$code/$source: source without title');
      }
      if (!_nonEmpty(link['url'])) {
        _error('$code/$source: source without url');
      }
      if (!_nonEmpty(link['accessed_at'])) {
        _error('$code/$source: source without accessed_at');
      } else {
        _parseCalendarField(link['accessed_at'], '$code/$source/accessed_at');
      }
      if (link['is_primary'] is! bool) {
        _error('$code/$source: is_primary must be boolean');
      } else if (link['is_primary'] == true) {
        primaryCount++;
      }
      final order = link['sort_order'];
      if (!_isInt(order)) {
        _error('$code/$source: source sort_order must be integer');
      } else if (!orders.add(order as int)) {
        _error('$code: duplicate source sort_order $order');
      }
    }
    if (primaryCount > 1) {
      _error('$code: more than one primary source');
    }
    return primaryCount;
  }

  void _validateMeasureRules(String code, Map<String, dynamic> measure) {
    final rawGroups = measure['rule_groups'];
    if (rawGroups is! List) {
      _error('$code: rule_groups must be a list');
      return;
    }
    final seenGroups = <String>{};
    final groupOrders = <int>{};
    var ruleCount = 0;

    for (var groupIndex = 0; groupIndex < rawGroups.length; groupIndex++) {
      final group = rawGroups[groupIndex];
      if (group is! Map<String, dynamic>) {
        _error('$code: rule group must be an object');
        continue;
      }
      final groupCode = group['code'];
      if (!_nonEmpty(groupCode)) {
        _error('$code: rule group without code');
        continue;
      }
      final codeValue = groupCode as String;
      if (!seenGroups.add(codeValue)) {
        _error('$code: duplicate RuleGroup.code ${_quote(codeValue)}');
      }
      if (!allGroupCodes.add(codeValue)) {
        _error(
          'duplicate RuleGroup.code across measures: ${_quote(codeValue)}',
        );
      }
      if (group['operator'] != 'AND' && group['operator'] != 'OR') {
        _error('$code/$codeValue: bad operator ${_quote(group['operator'])}');
      }
      final rawRules = group['rules'];
      if (rawRules is! List || rawRules.isEmpty) {
        _error('$code/$codeValue: empty group');
      }
      final groupOrder = group['sort_order'];
      if (!_isInt(groupOrder)) {
        _error('$code/$codeValue: group sort_order must be integer');
      } else if (!groupOrders.add(groupOrder as int)) {
        _error('$code: duplicate group sort_order $groupOrder');
      }

      final ruleOrders = <int>{};
      if (rawRules is List) {
        for (var ruleIndex = 0; ruleIndex < rawRules.length; ruleIndex++) {
          final rule = rawRules[ruleIndex];
          if (rule is! Map<String, dynamic>) {
            _error('$code/$codeValue: rule must be an object');
            continue;
          }
          ruleCount++;
          final field = rule['field'];
          final op = rule['op'];
          final validField = field is String && ruleFieldCodes.contains(field);
          final validOp = op is String && ruleOpCodes.contains(op);
          if (!validField) {
            _error('$code/$codeValue: bad field ${_quote(field)}');
          }
          if (!validOp) {
            _error('$code/$codeValue: bad op ${_quote(op)}');
          }
          if (validField && validOp) {
            _validateRuleOperator(codeValue, field, op);
            _validateRuleValue(codeValue, field, op, rule['value']);
          }
          if (rule['group_code'] != codeValue) {
            _error('$code/$codeValue: Rule.group_code mismatch');
          }
          if (!_nonEmpty(rule['description'])) {
            _warning('$code/$codeValue: rule without description');
          }
          final order = rule['sort_order'];
          if (!_isInt(order)) {
            _error('$code/$codeValue: rule sort_order must be integer');
          } else if (!ruleOrders.add(order as int)) {
            _error('$code/$codeValue: duplicate rule sort_order $order');
          }
        }
      }
    }

    final published = measure['status'] == 'published';
    final manualCheck = measure['manual_check_required'] == true;
    if (published && ruleCount == 0 && !manualCheck) {
      _error(
        '$code: published measure has no rules and no manual_check_required',
      );
    }

    if (published && measure['income_dependent'] == true && !manualCheck) {
      final hasIncomeRule = _hasRuleField(rawGroups, const {
        'income_below_minimum',
        'housing_costs_exceed_limit',
      });
      if (!hasIncomeRule) {
        _error('$code: income_dependent without income rule or manual check');
      }
    }

    stats['ruleGroups'] = (stats['ruleGroups'] ?? 0) + rawGroups.length;
    stats['rules'] = (stats['rules'] ?? 0) + ruleCount;
  }

  bool _hasRuleField(Object? rawGroups, Set<String> fields) {
    if (rawGroups is! List) {
      return false;
    }
    for (final group in rawGroups) {
      if (group is! Map<String, dynamic>) {
        continue;
      }
      final rules = group['rules'];
      if (rules is! List) {
        continue;
      }
      for (final rule in rules) {
        if (rule is Map<String, dynamic> && fields.contains(rule['field'])) {
          return true;
        }
      }
    }
    return false;
  }

  void _validateRuleOperator(String groupCode, String field, String op) {
    const countOps = {'>=', '<=', '==', 'in', 'not_in'};
    const codeOps = {'==', 'in', 'not_in'};
    const boolOps = {'=='};
    final allowed = switch (field) {
      'children_count' => countOps,
      'age_group' || 'beneficiary_category' => codeOps,
      _ when booleanRuleFieldCodes.contains(field) => boolOps,
      _ => const <String>{},
    };
    if (!allowed.contains(op)) {
      _error('$groupCode: op ${_quote(op)} not allowed for $field');
    }
  }

  void _validateRuleValue(
    String groupCode,
    String field,
    String op,
    Object? value,
  ) {
    if (booleanRuleFieldCodes.contains(field)) {
      if (op != '==' || value is! bool) {
        _error('$groupCode: $field requires == and true/false');
      }
      return;
    }
    final isListOp = op == 'in' || op == 'not_in';
    if (field == 'children_count') {
      if (isListOp) {
        if (value is! List || value.isEmpty) {
          _error('$groupCode: $op requires a non-empty list');
          return;
        }
        final seen = <int>{};
        for (final item in value) {
          if (item is! int || item < 0 || item > 99) {
            _error('$groupCode: child count must be integer 0..99');
          } else if (!seen.add(item)) {
            _error('$groupCode: duplicate values in $op');
          }
        }
      } else {
        if (value is! int || value < 0 || value > 99) {
          _error('$groupCode: child count must be integer 0..99');
        }
      }
      return;
    }

    final allowed = field == 'age_group'
        ? ageGroupCodes
        : beneficiaryCategoryCodes;
    if (isListOp) {
      if (value is! List || value.isEmpty) {
        _error('$groupCode: $op requires a non-empty list');
        return;
      }
      final seen = <String>{};
      for (final item in value) {
        if (item is! String || !allowed.contains(item)) {
          _error('$groupCode: unknown value ${_quote(item)}');
        } else if (!seen.add(item)) {
          _error('$groupCode: duplicate values in $op');
        }
      }
    } else {
      if (value is! String || !allowed.contains(value)) {
        _error('$groupCode: unknown value ${_quote(value)}');
      }
    }
  }

  void _validateMeasureStatus(
    String code,
    Map<String, dynamic> measure,
    int primaryCount,
  ) {
    final status = measure['status'];
    if (status is! String ||
        !const {'draft', 'published', 'archived'}.contains(status)) {
      _error('$code: bad status ${_quote(status)}');
      return;
    }
    for (final field in const [
      'income_dependent',
      'manual_check_required',
      'validity_confirmed',
    ]) {
      if (measure[field] is! bool) {
        _error('$code: $field must be boolean');
      }
    }

    if (status == 'published') {
      stats['published'] = (stats['published'] ?? 0) + 1;
      if (!_nonEmpty(measure['verified_at'])) {
        _error('$code: published without verified_at');
      }
      if (!_nonEmpty(measure['verified_by'])) {
        _error('$code: published without verified_by');
      }
      if (primaryCount != 1) {
        _error('$code: published without exactly one primary source');
      }
      final validityConfirmed = measure['validity_confirmed'] == true;
      final hasNullDate =
          measure['valid_from'] == null || measure['valid_to'] == null;
      if (hasNullDate && !validityConfirmed) {
        _error('$code: published with NULL date without validity_confirmed');
      }
      final rawSituations = measure['situations'];
      if (rawSituations is List) {
        for (final link in rawSituations) {
          if (link is Map && link['code'] is String) {
            final situationCode = link['code'] as String;
            publishedBySituation[situationCode] =
                (publishedBySituation[situationCode] ?? 0) + 1;
          }
        }
      }
    }
  }

  void _validateMeasureVerification(String code, Map<String, dynamic> measure) {
    final status = measure['verification_status'];
    if (status is! String ||
        !const {'verified', 'training', 'unverified'}.contains(status)) {
      _error('$code: bad verification_status ${_quote(status)}');
      return;
    }
    if (status == 'training') {
      trainingMeasures.add(code);
      stats['training'] = (stats['training'] ?? 0) + 1;
      if (metaStatus == 'verified') {
        _error('$code: training measure in a verified seed');
      }
    }
    if (status == 'unverified' && measure['status'] == 'published') {
      _error('$code: unverified measure must not be published');
    }
    if (measure['status'] == 'published' &&
        status != 'verified' &&
        !(metaStatus == 'draft_seed' && status == 'training')) {
      _error('$code: published without verified verification_status');
    }

    final verifiedBy = measure['verified_by'];
    if (_nonEmpty(verifiedBy) &&
        (verifiedBy as String).toLowerCase().contains('учебный пример') &&
        metaStatus == 'verified') {
      _error('$code: verified seed still contains training verified_by');
    }

    if (measure['manual_check_required'] == true) {
      stats['manualCheck'] = (stats['manualCheck'] ?? 0) + 1;
    }
    if (measure['income_dependent'] == true) {
      stats['incomeDependent'] = (stats['incomeDependent'] ?? 0) + 1;
    }
  }

  void _validateMeasureDates(String code, Map<String, dynamic> measure) {
    final validityConfirmedAt = _parseCalendarField(
      measure['validity_confirmed_at'],
      '$code/validity_confirmed_at',
    );
    if (measure['validity_confirmed'] == true) {
      if (validityConfirmedAt == null) {
        _error('$code: validity_confirmed without validity_confirmed_at');
      } else if (validityConfirmedAt.isAfter(today)) {
        _error('$code: validity_confirmed_at is in the future');
      } else if (validityConfirmedAt.isBefore(oneYearBefore(today))) {
        _warning('$code: validity confirmation older than 12 months');
      }
    } else if (validityConfirmedAt != null) {
      _warning(
        '$code: validity_confirmed_at set while validity_confirmed=false',
      );
    }

    final validFrom = _parseCalendarField(
      measure['valid_from'],
      '$code/valid_from',
    );
    final validTo = _parseCalendarField(measure['valid_to'], '$code/valid_to');
    final verifiedAt = _parseCalendarField(
      measure['verified_at'],
      '$code/verified_at',
    );
    if (validFrom != null && validTo != null && validFrom.isAfter(validTo)) {
      _error('$code: valid_from > valid_to');
    }
    if (verifiedAt != null && verifiedAt.isAfter(today)) {
      _error('$code: verified_at is in the future');
    }
  }

  void _validateManualCheck(String code, Map<String, dynamic> measure) {
    final note = measure['manual_check_note'];
    if (measure['manual_check_required'] == true) {
      if (!_nonEmpty(note)) {
        _error('$code: manual_check_required without manual_check_note');
      } else if ((note as String).trim().length < 15) {
        _warning('$code: manual_check_note too short to explain the check');
      }
    } else if (_nonEmpty(note)) {
      _warning(
        '$code: manual_check_note present while manual_check_required=false',
      );
    }
  }

  void _validateCrossEntityCodes() {
    stats['sources'] = allSourceCodes.length;
    stats['ruleGroups'] = allGroupCodes.length;
    stats['rules'] = 0;
    for (final measure in measures.values) {
      final groups = measure['rule_groups'];
      if (groups is List) {
        for (final group in groups) {
          if (group is Map && group['rules'] is List) {
            stats['rules'] = stats['rules']! + (group['rules'] as List).length;
          }
        }
      }
    }
  }

  void _validateDemoMeasures() {
    final archived = measures['demo_archived'];
    if (archived != null && archived['status'] != 'archived') {
      _error('demo_archived must have status=archived');
    }
    final expired = measures['demo_expired'];
    if (expired != null) {
      final validTo = _parseCalendarField(
        expired['valid_to'],
        'demo_expired/valid_to',
      );
      if (expired['status'] != 'published' ||
          validTo == null ||
          !validTo.isBefore(today)) {
        _error('demo_expired must be published with valid_to in the past');
      }
    }
  }

  void _validateCoverage() {
    for (final code in situations.keys) {
      if ((publishedBySituation[code] ?? 0) == 0) {
        _warning('situation $code: no published measures');
      }
    }
    for (final code in categories.keys) {
      if (!usedCategories.contains(code)) {
        _warning('category $code: no measures (hidden in catalog filter)');
      }
    }
    if (measures.length < 10) {
      _error('fewer than 10 measures');
    }
    if (situations.length != 6) {
      _error('expected 6 situations, got ${situations.length}');
    }
    if (documents.length < 25) {
      _error('fewer than 25 documents');
    }
    final ruleCount = stats['rules'] ?? 0;
    final groupCount = stats['ruleGroups'] ?? 0;
    if (ruleCount < 12) {
      _error('fewer than 12 rules ($ruleCount)');
    }
    if (groupCount < 8) {
      _error('fewer than 8 non-empty groups ($groupCount)');
    }
    if (trainingMeasures.isNotEmpty) {
      _warning(
        'training verification_status in ${trainingMeasures.length} measures: '
        '${trainingMeasures.toList()..sort()}',
      );
    }
  }

  void _validateMeta() {
    final meta = data['_meta'];
    if (meta is! Map<String, dynamic>) {
      _error('_meta must be an object');
      return;
    }
    metaStatus = meta['status'] as String?;
    if (meta['version'] != SeedValidator.expectedVersion) {
      _error('meta.version must be ${SeedValidator.expectedVersion}');
    }
    if (metaStatus != 'draft_seed' && metaStatus != 'verified') {
      _error(
        'meta.status must be draft_seed or verified, got ${_quote(metaStatus)}',
      );
    }
    _parseCalendarField(meta['created_at'], '_meta/created_at');
    _parseIsoField(meta['updated_at'], '_meta/updated_at');

    for (final key in const [
      'measure_count',
      'group_count',
      'rule_count',
      'source_count',
    ]) {
      final actual = switch (key) {
        'measure_count' => measures.length,
        'group_count' => stats['ruleGroups'] ?? 0,
        'rule_count' => stats['rules'] ?? 0,
        'source_count' => allSourceCodes.length,
        _ => 0,
      };
      if (meta.containsKey(key) && meta[key] != actual) {
        _error('meta.$key=${meta[key]} does not match actual $actual');
      }
    }

    final contacts = meta['contacts'];
    if (contacts is! Map<String, dynamic>) {
      _warning('meta.contacts missing; P0 contact block will have no data');
    } else {
      for (final field in const ['name', 'phone', 'address']) {
        if (!_nonEmpty(contacts[field])) {
          _warning('meta.contacts.$field is empty');
        }
      }
      final hasUnconfirmed = ['phone', 'address', 'mode'].any(
        (field) =>
            contacts[field] is String &&
            (contacts[field] as String).toLowerCase().contains('уточняется'),
      );
      if (hasUnconfirmed) {
        _warning('meta.contacts contains unconfirmed values');
      }
      if (!_nonEmpty(contacts['source_url'])) {
        _warning('meta.contacts.source_url is empty');
      }
      if (contacts['accessed_at'] != null) {
        _parseCalendarField(
          contacts['accessed_at'],
          'meta.contacts.accessed_at',
        );
      }
    }
  }

  void _validateReleaseGate() {
    if (!release) {
      return;
    }
    if (metaStatus != 'verified') {
      _error(
        'release: _meta.status must be verified, got ${_quote(metaStatus)}',
      );
    }
    for (final code in trainingMeasures) {
      _error('release: training verification_status in $code');
    }
    for (final entry in measures.entries) {
      if (entry.value['status'] == 'published' &&
          entry.value['verification_status'] != 'verified') {
        _error('release: published measure ${entry.key} is not verified');
      }
    }
  }

  Map<String, Map<String, dynamic>> _indexByCode(
    Object? rawList,
    String entity,
  ) {
    if (rawList is! List) {
      return {};
    }
    final result = <String, Map<String, dynamic>>{};
    for (var index = 0; index < rawList.length; index++) {
      final item = rawList[index];
      if (item is! Map<String, dynamic>) {
        _error('$entity entry must be an object');
        continue;
      }
      final code = item['code'];
      if (!_nonEmpty(code)) {
        _error('$entity: empty or missing code');
        continue;
      }
      final value = code as String;
      if (result.containsKey(value)) {
        _error('duplicate $entity codes: ${_quote(value)}');
      }
      result[value] = item;
    }
    return result;
  }

  DateTime? _parseCalendarField(Object? value, String label) {
    if (value == null) {
      return null;
    }
    if (value is! String) {
      _error('$label: date must be a string');
      return null;
    }
    final parsed = parseCalendarDate(value);
    if (parsed == null) {
      _error('$label: invalid calendar date ${_quote(value)}');
    }
    return parsed;
  }

  DateTime? _parseIsoField(Object? value, String label) {
    if (value == null) {
      return null;
    }
    if (value is! String) {
      _error('$label: expected ISO 8601 UTC YYYY-MM-DDTHH:MM:SSZ');
      return null;
    }
    final parsed = parseIsoUtc(value);
    if (parsed == null) {
      _error(
        '$label: expected ISO 8601 UTC YYYY-MM-DDTHH:MM:SSZ, got ${_quote(value)}',
      );
    }
    return parsed;
  }

  void _checkTextCorruption(Object? value, String path) {
    if (value is String) {
      if (value.contains('???') || value.contains('\uFFFD')) {
        _error(
          '$path: text looks corrupted (question marks or replacement character)',
        );
      }
      return;
    }
    if (value is Map) {
      for (final entry in value.entries) {
        _checkTextCorruption(entry.value, '$path/${entry.key}');
      }
      return;
    }
    if (value is List) {
      for (var index = 0; index < value.length; index++) {
        _checkTextCorruption(value[index], '$path[$index]');
      }
    }
  }

  void _error(String message) => errors.add(message);

  void _warning(String message) => warnings.add(message);

  bool _nonEmpty(Object? value) => value is String && value.trim().isNotEmpty;

  bool _isInt(Object? value) => value is int;

  String _quote(Object? value) {
    if (value == null) {
      return 'null';
    }
    final text = value.toString();
    return text.length > 80 ? '${text.substring(0, 77)}...' : text;
  }
}

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

String? _string(Object? value) => value is String ? value : null;
