import 'dart:convert';

import 'models/authority.dart';
import 'models/category.dart';
import 'models/document.dart';
import 'models/enums.dart';
import 'models/measure.dart';
import 'models/rule.dart';
import 'models/seed_data.dart';
import 'models/seed_meta.dart';
import 'models/situation.dart';
import 'models/source.dart';
import 'models/territory.dart';

/// Единственное место преобразования `snake_case` seed в `camelCase` моделей.
class SeedMapper {
  const SeedMapper._();

  static SeedData fromJsonString(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Корень seed должен быть объектом JSON.');
    }
    return fromMap(decoded);
  }

  static SeedData fromMap(Map<String, dynamic> json) {
    final meta = _parseMeta(_requiredMap(json, '_meta', 'seed'));
    final territories = _parseList(
      json,
      'territories',
      'seed',
      (item, path) => _parseTerritory(item, path),
    );
    final categories = _parseList(
      json,
      'categories',
      'seed',
      (item, path) => _parseCategory(item, path),
    );
    final situations = _parseList(
      json,
      'situations',
      'seed',
      (item, path) => _parseSituation(item, path),
    );
    final documents = _parseList(
      json,
      'documents',
      'seed',
      (item, path) => _parseDocument(item, path),
    );
    final measures = _parseList(
      json,
      'measures',
      'seed',
      (item, path) => _parseMeasure(item, path),
    );
    final authorities = _parseOptionalList(
      json,
      'authorities',
      'seed',
      (item, path) => _parseAuthority(item, path),
    );

    return SeedData(
      meta: meta,
      territories: territories,
      categories: categories,
      situations: situations,
      documents: documents,
      measures: measures,
      authorities: authorities,
    );
  }

  static SeedMeta _parseMeta(Map<String, dynamic> json) {
    const path = 'seed/_meta';
    final contacts = _parseContacts(_requiredMap(json, 'contacts', path));
    return SeedMeta(
      version: _requiredString(json, 'version', path),
      createdAt: _requiredCalendarDate(json, 'created_at', path),
      status: _requiredSeedStatus(json, 'status', path),
      warning: _requiredString(json, 'warning', path),
      region: _requiredString(json, 'region', path),
      municipality: _requiredString(json, 'municipality', path),
      authors: _requiredStringList(json, 'authors', path),
      schema: _requiredString(json, 'schema', path),
      verificationNote: _requiredString(json, 'verification_note', path),
      demoNote: _stringOrEmpty(json, 'demo_note', path),
      publicationRule: _requiredString(json, 'publication_rule', path),
      updatedAt: _requiredIsoUtc(json, 'updated_at', path),
      ruleCount: _requiredInt(json, 'rule_count', path),
      groupCount: _requiredInt(json, 'group_count', path),
      measureCount: _requiredInt(json, 'measure_count', path),
      sourceCount: _requiredInt(json, 'source_count', path),
      contacts: contacts,
    );
  }

  static SeedContacts _parseContacts(Map<String, dynamic> json) {
    const path = 'seed/_meta/contacts';
    return SeedContacts(
      name: _requiredString(json, 'name', path),
      phone: _requiredString(json, 'phone', path),
      address: _requiredString(json, 'address', path),
      mode: _requiredString(json, 'mode', path),
      sourceUrl: _optionalString(json, 'source_url', path),
      accessedAt: _optionalCalendarDate(json, 'accessed_at', path),
    );
  }

  static Territory _parseTerritory(Map<String, dynamic> json, String path) {
    return Territory(
      code: _requiredString(json, 'code', path),
      name: _requiredString(json, 'name', path),
      level: _requiredTerritoryLevel(json, 'level', path),
      parentCode: _optionalString(json, 'parent_code', path),
    );
  }

  static Category _parseCategory(Map<String, dynamic> json, String path) {
    return Category(
      code: _requiredString(json, 'code', path),
      name: _requiredString(json, 'name', path),
      description: _requiredString(json, 'description', path),
      sortOrder: _requiredInt(json, 'sort_order', path),
    );
  }

  static LifeSituation _parseSituation(Map<String, dynamic> json, String path) {
    return LifeSituation(
      code: _requiredString(json, 'code', path),
      title: _requiredString(json, 'title', path),
      description: _requiredString(json, 'description', path),
      icon: _requiredString(json, 'icon', path),
      sortOrder: _requiredInt(json, 'sort_order', path),
    );
  }

  static Document _parseDocument(Map<String, dynamic> json, String path) {
    return Document(
      code: _requiredString(json, 'code', path),
      name: _requiredString(json, 'name', path),
      description: _requiredString(json, 'description', path),
    );
  }

  static Authority _parseAuthority(Map<String, dynamic> json, String path) {
    return Authority(
      code: _requiredString(json, 'code', path),
      name: _requiredString(json, 'name', path),
      shortName: _requiredString(json, 'short_name', path),
      kind: AuthorityKind.fromCode(_optionalString(json, 'kind', path)),
      territoryCode: _requiredString(json, 'territory', path),
      address: _requiredString(json, 'address', path),
      phone: _stringOrEmpty(json, 'phone', path),
      email: _stringOrEmpty(json, 'email', path),
      website: _stringOrEmpty(json, 'website', path),
      hours: _requiredString(json, 'hours', path),
      latitude: _requiredDouble(json, 'latitude', path),
      longitude: _requiredDouble(json, 'longitude', path),
      coordinatesNote: _requiredString(json, 'coordinates_note', path),
      sourceUrl: _optionalString(json, 'source_url', path),
      accessedAt: _optionalCalendarDate(json, 'accessed_at', path),
      sortOrder: _requiredInt(json, 'sort_order', path),
      aliases: _stringListOrEmpty(json, 'aliases', path),
    );
  }

  static Measure _parseMeasure(Map<String, dynamic> json, String path) {
    final situations = _parseObjectList<SituationLink>(
      json,
      'situations',
      path,
      _parseSituationLink,
    );
    final documents = _parseObjectList<MeasureDocument>(
      json,
      'documents',
      path,
      _parseMeasureDocument,
    );
    final sources = _parseObjectList<Source>(
      json,
      'sources',
      path,
      _parseSource,
    );
    final groups = _parseObjectList<RuleGroup>(
      json,
      'rule_groups',
      path,
      _parseRuleGroup,
    );

    return Measure(
      code: _requiredString(json, 'code', path),
      title: _requiredString(json, 'title', path),
      categoryCode: _requiredString(json, 'category', path),
      territoryCode: _requiredString(json, 'territory', path),
      level: _requiredTerritoryLevel(json, 'level', path),
      situations: situations,
      shortDescription: _requiredString(json, 'short_description', path),
      fullDescription: _requiredString(json, 'full_description', path),
      whoIsEligible: _requiredString(json, 'who_is_eligible', path),
      applicationChannel: _requiredString(json, 'application_channel', path),
      authority: _requiredString(json, 'authority', path),
      deadlineText: _requiredString(json, 'deadline_text', path),
      processingText: _requiredString(json, 'processing_text', path),
      legalBasis: _requiredString(json, 'legal_basis', path),
      incomeDependent: _requiredBool(json, 'income_dependent', path),
      documents: documents,
      sources: sources,
      ruleGroups: groups,
      status: _requiredMeasureStatus(json, 'status', path),
      verifiedAt: _optionalCalendarDate(json, 'verified_at', path),
      verifiedBy: _optionalString(json, 'verified_by', path),
      verificationStatus: _requiredVerificationStatus(
        json,
        'verification_status',
        path,
      ),
      validFrom: _optionalCalendarDate(json, 'valid_from', path),
      validTo: _optionalCalendarDate(json, 'valid_to', path),
      manualCheckRequired: _requiredBool(json, 'manual_check_required', path),
      manualCheckNote: _optionalString(json, 'manual_check_note', path),
      validityConfirmed: _requiredBool(json, 'validity_confirmed', path),
      validityConfirmedAt: _optionalCalendarDate(
        json,
        'validity_confirmed_at',
        path,
      ),
      createdAt: _requiredIsoUtc(json, 'created_at', path),
      updatedAt: _requiredIsoUtc(json, 'updated_at', path),
    );
  }

  static SituationLink _parseSituationLink(
    Map<String, dynamic> json,
    String path,
  ) {
    return SituationLink(
      situationCode: _requiredString(json, 'code', path),
      relevanceNote: _requiredString(json, 'relevance_note', path),
      sortOrder: _requiredInt(json, 'sort_order', path),
    );
  }

  static MeasureDocument _parseMeasureDocument(
    Map<String, dynamic> json,
    String path,
  ) {
    return MeasureDocument(
      documentCode: _requiredString(json, 'code', path),
      required: _requiredBool(json, 'required', path),
      copies: _requiredInt(json, 'copies', path),
      validityText: _requiredString(json, 'validity_text', path),
      note: _stringOrEmpty(json, 'note', path),
      sortOrder: _requiredInt(json, 'sort_order', path),
    );
  }

  static Source _parseSource(Map<String, dynamic> json, String path) {
    return Source(
      code: _requiredString(json, 'code', path),
      title: _requiredString(json, 'title', path),
      url: _requiredString(json, 'url', path),
      accessedAt: _requiredCalendarDate(json, 'accessed_at', path),
      isPrimary: _requiredBool(json, 'is_primary', path),
      note: _stringOrEmpty(json, 'note', path),
      sortOrder: _requiredInt(json, 'sort_order', path),
    );
  }

  static RuleGroup _parseRuleGroup(Map<String, dynamic> json, String path) {
    final code = _requiredString(json, 'code', path);
    final rules = _parseObjectList<Rule>(json, 'rules', path, _parseRule);
    return RuleGroup(
      code: code,
      operator: _requiredRuleOperator(json, 'operator', path),
      sortOrder: _requiredInt(json, 'sort_order', path),
      rules: rules,
    );
  }

  static Rule _parseRule(Map<String, dynamic> json, String path) {
    final value = json['value'];
    if (value is! int && value is! String && value is! bool && value is! List) {
      throw FormatException(
        '$path/value: ожидалось целое число, строка, логическое значение '
        'или список.',
      );
    }
    final normalizedValue = value is List ? List<Object>.from(value) : value;
    return Rule(
      field: _requiredRuleField(json, 'field', path),
      op: _requiredRuleOp(json, 'op', path),
      value: normalizedValue,
      description: _requiredString(json, 'description', path),
      sortOrder: _requiredInt(json, 'sort_order', path),
      groupCode: _requiredString(json, 'group_code', path),
    );
  }

  static List<T> _parseObjectList<T>(
    Map<String, dynamic> json,
    String key,
    String path,
    T Function(Map<String, dynamic> item, String itemPath) parse,
  ) {
    final raw = _requiredMapList(json, key, path);
    return [
      for (var index = 0; index < raw.length; index++)
        parse(raw[index], '$path/$key[$index]'),
    ];
  }

  static List<T> _parseList<T>(
    Map<String, dynamic> json,
    String key,
    String path,
    T Function(Map<String, dynamic> item, String itemPath) parse,
  ) {
    final raw = json[key];
    if (raw is! List) {
      throw FormatException('$path/$key: ожидался массив.');
    }
    final result = <T>[];
    for (var index = 0; index < raw.length; index++) {
      final item = raw[index];
      if (item is! Map<String, dynamic>) {
        throw FormatException('$path/$key[$index]: ожидался объект.');
      }
      result.add(parse(item, '$path/$key[$index]'));
    }
    return result;
  }

  /// Необязательный список объектов: отсутствие ключа означает пустой список.
  static List<T> _parseOptionalList<T>(
    Map<String, dynamic> json,
    String key,
    String path,
    T Function(Map<String, dynamic> item, String itemPath) parse,
  ) {
    if (!json.containsKey(key) || json[key] == null) {
      return const [];
    }
    return _parseList(json, key, path, parse);
  }

  static List<Map<String, dynamic>> _requiredMapList(
    Map<String, dynamic> json,
    String key,
    String path,
  ) {
    final raw = json[key];
    if (raw is! List) {
      throw FormatException('$path/$key: ожидался массив.');
    }
    final result = <Map<String, dynamic>>[];
    for (var index = 0; index < raw.length; index++) {
      final item = raw[index];
      if (item is! Map<String, dynamic>) {
        throw FormatException('$path/$key[$index]: ожидался объект.');
      }
      result.add(item);
    }
    return result;
  }

  static Map<String, dynamic> _requiredMap(
    Map<String, dynamic> json,
    String key,
    String path,
  ) {
    final value = json[key];
    if (value is! Map<String, dynamic>) {
      throw FormatException('$path/$key: ожидался объект.');
    }
    return value;
  }

  static String _requiredString(
    Map<String, dynamic> json,
    String key,
    String path,
  ) {
    final value = json[key];
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('$path/$key: ожидалась непустая строка.');
    }
    return value;
  }

  static String _stringOrEmpty(
    Map<String, dynamic> json,
    String key,
    String path,
  ) {
    final value = json[key];
    if (value == null) {
      return '';
    }
    if (value is! String) {
      throw FormatException('$path/$key: ожидалась строка.');
    }
    return value;
  }

  static String? _optionalString(
    Map<String, dynamic> json,
    String key,
    String path,
  ) {
    final value = json[key];
    if (value == null) {
      return null;
    }
    if (value is! String) {
      throw FormatException('$path/$key: ожидалась строка или null.');
    }
    return value;
  }

  static int _requiredInt(Map<String, dynamic> json, String key, String path) {
    final value = json[key];
    if (value is! int) {
      throw FormatException('$path/$key: ожидалось целое число.');
    }
    return value;
  }

  static double _requiredDouble(
    Map<String, dynamic> json,
    String key,
    String path,
  ) {
    final value = json[key];
    if (value is num) {
      return value.toDouble();
    }
    throw FormatException('$path/$key: ожидалось число.');
  }

  static bool _requiredBool(
    Map<String, dynamic> json,
    String key,
    String path,
  ) {
    final value = json[key];
    if (value is! bool) {
      throw FormatException('$path/$key: ожидалось true/false.');
    }
    return value;
  }

  static List<String> _requiredStringList(
    Map<String, dynamic> json,
    String key,
    String path,
  ) {
    final value = json[key];
    if (value is! List || value.any((item) => item is! String)) {
      throw FormatException('$path/$key: ожидался массив строк.');
    }
    return value.cast<String>();
  }

  static List<String> _stringListOrEmpty(
    Map<String, dynamic> json,
    String key,
    String path,
  ) {
    final value = json[key];
    if (value == null) {
      return const [];
    }
    if (value is! List || value.any((item) => item is! String)) {
      throw FormatException('$path/$key: ожидался массив строк.');
    }
    return value.cast<String>();
  }

  static DateTime _requiredCalendarDate(
    Map<String, dynamic> json,
    String key,
    String path,
  ) {
    final value = _requiredString(json, key, path);
    final parsed = parseCalendarDate(value);
    if (parsed == null) {
      throw FormatException(
        '$path/$key: ожидалась дата YYYY-MM-DD, получено "$value".',
      );
    }
    return parsed;
  }

  static DateTime? _optionalCalendarDate(
    Map<String, dynamic> json,
    String key,
    String path,
  ) {
    final value = json[key];
    if (value == null) {
      return null;
    }
    if (value is! String) {
      throw FormatException('$path/$key: ожидалась дата или null.');
    }
    final parsed = parseCalendarDate(value);
    if (parsed == null) {
      throw FormatException(
        '$path/$key: ожидалась дата YYYY-MM-DD, получено "$value".',
      );
    }
    return parsed;
  }

  static DateTime _requiredIsoUtc(
    Map<String, dynamic> json,
    String key,
    String path,
  ) {
    final value = _requiredString(json, key, path);
    final parsed = parseIsoUtc(value);
    if (parsed == null) {
      throw FormatException(
        '$path/$key: ожидалась метка ISO 8601 UTC, получено "$value".',
      );
    }
    return parsed;
  }

  static SeedStatus _requiredSeedStatus(
    Map<String, dynamic> json,
    String key,
    String path,
  ) {
    final value = SeedStatus.fromCode(json[key] as String?);
    if (value == null) {
      throw FormatException('$path/$key: неизвестный статус seed.');
    }
    return value;
  }

  static TerritoryLevel _requiredTerritoryLevel(
    Map<String, dynamic> json,
    String key,
    String path,
  ) {
    final value = TerritoryLevel.fromCode(json[key] as String?);
    if (value == null) {
      throw FormatException('$path/$key: неизвестный уровень территории.');
    }
    return value;
  }

  static MeasureStatus _requiredMeasureStatus(
    Map<String, dynamic> json,
    String key,
    String path,
  ) {
    final value = MeasureStatus.fromCode(json[key] as String?);
    if (value == null) {
      throw FormatException('$path/$key: неизвестный статус меры.');
    }
    return value;
  }

  static VerificationStatus _requiredVerificationStatus(
    Map<String, dynamic> json,
    String key,
    String path,
  ) {
    final value = VerificationStatus.fromCode(json[key] as String?);
    if (value == null) {
      throw FormatException('$path/$key: неизвестный статус проверки.');
    }
    return value;
  }

  static RuleOperator _requiredRuleOperator(
    Map<String, dynamic> json,
    String key,
    String path,
  ) {
    final value = RuleOperator.fromCode(json[key] as String?);
    if (value == null) {
      throw FormatException('$path/$key: неизвестный оператор группы.');
    }
    return value;
  }

  static RuleField _requiredRuleField(
    Map<String, dynamic> json,
    String key,
    String path,
  ) {
    final value = RuleField.fromCode(json[key] as String?);
    if (value == null) {
      throw FormatException('$path/$key: неизвестное поле правила.');
    }
    return value;
  }

  static RuleOp _requiredRuleOp(
    Map<String, dynamic> json,
    String key,
    String path,
  ) {
    final value = RuleOp.fromCode(json[key] as String?);
    if (value == null) {
      throw FormatException('$path/$key: неизвестный оператор правила.');
    }
    return value;
  }
}

final RegExp _calendarDatePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final RegExp _isoUtcPattern = RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$');

/// Разбирает календарную дату `YYYY-MM-DD` в локальную полночь.
DateTime? parseCalendarDate(String value) {
  if (!_calendarDatePattern.hasMatch(value)) {
    return null;
  }
  final parsed = DateTime.tryParse(value);
  if (parsed == null) {
    return null;
  }
  final normalized = DateTime(parsed.year, parsed.month, parsed.day);
  if (normalized.year != parsed.year ||
      normalized.month != parsed.month ||
      normalized.day != parsed.day) {
    return null;
  }
  return normalized;
}

/// Разбирает служебную метку `YYYY-MM-DDTHH:MM:SSZ`.
DateTime? parseIsoUtc(String value) {
  if (!_isoUtcPattern.hasMatch(value)) {
    return null;
  }
  return DateTime.tryParse(value)?.toUtc();
}
