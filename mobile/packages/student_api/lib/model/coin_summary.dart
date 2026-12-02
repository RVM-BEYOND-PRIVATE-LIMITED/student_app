//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CoinSummary {
  /// Returns a new [CoinSummary] instance.
  CoinSummary({
    required this.balance,
    required this.level,
    required this.levelName,
    required this.nextLevelPoints,
    required this.streak,
    this.ledger = const [],
  });

  /// Minimum value: 0
  int balance;

  /// Minimum value: 1
  int level;

  CoinSummaryLevelNameEnum levelName;

  /// Minimum value: 0
  int? nextLevelPoints;

  CoinSummaryStreak streak;

  List<CoinSummaryLedgerInner> ledger;

  @override
  bool operator ==(Object other) => identical(this, other) || other is CoinSummary &&
    other.balance == balance &&
    other.level == level &&
    other.levelName == levelName &&
    other.nextLevelPoints == nextLevelPoints &&
    other.streak == streak &&
    _deepEquality.equals(other.ledger, ledger);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (balance.hashCode) +
    (level.hashCode) +
    (levelName.hashCode) +
    (nextLevelPoints == null ? 0 : nextLevelPoints!.hashCode) +
    (streak.hashCode) +
    (ledger.hashCode);

  @override
  String toString() => 'CoinSummary[balance=$balance, level=$level, levelName=$levelName, nextLevelPoints=$nextLevelPoints, streak=$streak, ledger=$ledger]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'balance'] = this.balance;
      json[r'level'] = this.level;
      json[r'level_name'] = this.levelName;
    if (this.nextLevelPoints != null) {
      json[r'next_level_points'] = this.nextLevelPoints;
    } else {
      json[r'next_level_points'] = null;
    }
      json[r'streak'] = this.streak;
      json[r'ledger'] = this.ledger;
    return json;
  }

  /// Returns a new [CoinSummary] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CoinSummary? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'balance'), 'Required key "CoinSummary[balance]" is missing from JSON.');
        assert(json[r'balance'] != null, 'Required key "CoinSummary[balance]" has a null value in JSON.');
        assert(json.containsKey(r'level'), 'Required key "CoinSummary[level]" is missing from JSON.');
        assert(json[r'level'] != null, 'Required key "CoinSummary[level]" has a null value in JSON.');
        assert(json.containsKey(r'level_name'), 'Required key "CoinSummary[level_name]" is missing from JSON.');
        assert(json[r'level_name'] != null, 'Required key "CoinSummary[level_name]" has a null value in JSON.');
        assert(json.containsKey(r'next_level_points'), 'Required key "CoinSummary[next_level_points]" is missing from JSON.');
        assert(json.containsKey(r'streak'), 'Required key "CoinSummary[streak]" is missing from JSON.');
        assert(json[r'streak'] != null, 'Required key "CoinSummary[streak]" has a null value in JSON.');
        assert(json.containsKey(r'ledger'), 'Required key "CoinSummary[ledger]" is missing from JSON.');
        assert(json[r'ledger'] != null, 'Required key "CoinSummary[ledger]" has a null value in JSON.');
        return true;
      }());

      return CoinSummary(
        balance: mapValueOfType<int>(json, r'balance')!,
        level: mapValueOfType<int>(json, r'level')!,
        levelName: CoinSummaryLevelNameEnum.fromJson(json[r'level_name'])!,
        nextLevelPoints: mapValueOfType<int>(json, r'next_level_points'),
        streak: CoinSummaryStreak.fromJson(json[r'streak'])!,
        ledger: CoinSummaryLedgerInner.listFromJson(json[r'ledger']),
      );
    }
    return null;
  }

  static List<CoinSummary> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CoinSummary>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CoinSummary.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CoinSummary> mapFromJson(dynamic json) {
    final map = <String, CoinSummary>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CoinSummary.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CoinSummary-objects as value to a dart map
  static Map<String, List<CoinSummary>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<CoinSummary>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CoinSummary.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'balance',
    'level',
    'level_name',
    'next_level_points',
    'streak',
    'ledger',
  };
}


enum CoinSummaryLevelNameEnum {
  bronze._(r'Bronze'),
  silver._(r'Silver'),
  gold._(r'Gold'),
  platinum._(r'Platinum'),
  diamond._(r'Diamond'),
  ;

  /// Instantiate a new enum with the provided value.
  const CoinSummaryLevelNameEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [CoinSummaryLevelNameEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static CoinSummaryLevelNameEnum? fromJson(dynamic value) => CoinSummaryLevelNameEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [CoinSummaryLevelNameEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<CoinSummaryLevelNameEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CoinSummaryLevelNameEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CoinSummaryLevelNameEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [CoinSummaryLevelNameEnum] to String,
/// and [decode] dynamic data back to [CoinSummaryLevelNameEnum].
class CoinSummaryLevelNameEnumTypeTransformer {
  factory CoinSummaryLevelNameEnumTypeTransformer() => _instance ??= const CoinSummaryLevelNameEnumTypeTransformer._();

  const CoinSummaryLevelNameEnumTypeTransformer._();

  String encode(CoinSummaryLevelNameEnum data) => data._value;

  /// Returns the instance of [CoinSummaryLevelNameEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  CoinSummaryLevelNameEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is CoinSummaryLevelNameEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'Bronze': return CoinSummaryLevelNameEnum.bronze;
        case r'Silver': return CoinSummaryLevelNameEnum.silver;
        case r'Gold': return CoinSummaryLevelNameEnum.gold;
        case r'Platinum': return CoinSummaryLevelNameEnum.platinum;
        case r'Diamond': return CoinSummaryLevelNameEnum.diamond;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static CoinSummaryLevelNameEnumTypeTransformer? _instance;
}


