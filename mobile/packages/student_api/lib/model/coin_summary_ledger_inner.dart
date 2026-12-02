//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CoinSummaryLedgerInner {
  /// Returns a new [CoinSummaryLedgerInner] instance.
  CoinSummaryLedgerInner({
    required this.id,
    required this.reason,
    required this.points,
    required this.createdAt,
  });

  String id;

  CoinSummaryLedgerInnerReasonEnum reason;

  /// Minimum value: 1
  int points;

  DateTime createdAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is CoinSummaryLedgerInner &&
    other.id == id &&
    other.reason == reason &&
    other.points == points &&
    other.createdAt == createdAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (reason.hashCode) +
    (points.hashCode) +
    (createdAt.hashCode);

  @override
  String toString() => 'CoinSummaryLedgerInner[id=$id, reason=$reason, points=$points, createdAt=$createdAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'reason'] = this.reason;
      json[r'points'] = this.points;
      json[r'created_at'] = this.createdAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [CoinSummaryLedgerInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CoinSummaryLedgerInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "CoinSummaryLedgerInner[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "CoinSummaryLedgerInner[id]" has a null value in JSON.');
        assert(json.containsKey(r'reason'), 'Required key "CoinSummaryLedgerInner[reason]" is missing from JSON.');
        assert(json[r'reason'] != null, 'Required key "CoinSummaryLedgerInner[reason]" has a null value in JSON.');
        assert(json.containsKey(r'points'), 'Required key "CoinSummaryLedgerInner[points]" is missing from JSON.');
        assert(json[r'points'] != null, 'Required key "CoinSummaryLedgerInner[points]" has a null value in JSON.');
        assert(json.containsKey(r'created_at'), 'Required key "CoinSummaryLedgerInner[created_at]" is missing from JSON.');
        assert(json[r'created_at'] != null, 'Required key "CoinSummaryLedgerInner[created_at]" has a null value in JSON.');
        return true;
      }());

      return CoinSummaryLedgerInner(
        id: mapValueOfType<String>(json, r'id')!,
        reason: CoinSummaryLedgerInnerReasonEnum.fromJson(json[r'reason'])!,
        points: mapValueOfType<int>(json, r'points')!,
        createdAt: mapDateTime(json, r'created_at', r'')!,
      );
    }
    return null;
  }

  static List<CoinSummaryLedgerInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CoinSummaryLedgerInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CoinSummaryLedgerInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CoinSummaryLedgerInner> mapFromJson(dynamic json) {
    final map = <String, CoinSummaryLedgerInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CoinSummaryLedgerInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CoinSummaryLedgerInner-objects as value to a dart map
  static Map<String, List<CoinSummaryLedgerInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<CoinSummaryLedgerInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CoinSummaryLedgerInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'reason',
    'points',
    'created_at',
  };
}


enum CoinSummaryLedgerInnerReasonEnum {
  dailyQuiz._(r'daily_quiz'),
  mockQuiz._(r'mock_quiz'),
  attendance._(r'attendance'),
  bestAnswer._(r'best_answer'),
  referral._(r'referral'),
  ;

  /// Instantiate a new enum with the provided value.
  const CoinSummaryLedgerInnerReasonEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [CoinSummaryLedgerInnerReasonEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static CoinSummaryLedgerInnerReasonEnum? fromJson(dynamic value) => CoinSummaryLedgerInnerReasonEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [CoinSummaryLedgerInnerReasonEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<CoinSummaryLedgerInnerReasonEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CoinSummaryLedgerInnerReasonEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CoinSummaryLedgerInnerReasonEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [CoinSummaryLedgerInnerReasonEnum] to String,
/// and [decode] dynamic data back to [CoinSummaryLedgerInnerReasonEnum].
class CoinSummaryLedgerInnerReasonEnumTypeTransformer {
  factory CoinSummaryLedgerInnerReasonEnumTypeTransformer() => _instance ??= const CoinSummaryLedgerInnerReasonEnumTypeTransformer._();

  const CoinSummaryLedgerInnerReasonEnumTypeTransformer._();

  String encode(CoinSummaryLedgerInnerReasonEnum data) => data._value;

  /// Returns the instance of [CoinSummaryLedgerInnerReasonEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  CoinSummaryLedgerInnerReasonEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is CoinSummaryLedgerInnerReasonEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'daily_quiz': return CoinSummaryLedgerInnerReasonEnum.dailyQuiz;
        case r'mock_quiz': return CoinSummaryLedgerInnerReasonEnum.mockQuiz;
        case r'attendance': return CoinSummaryLedgerInnerReasonEnum.attendance;
        case r'best_answer': return CoinSummaryLedgerInnerReasonEnum.bestAnswer;
        case r'referral': return CoinSummaryLedgerInnerReasonEnum.referral;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static CoinSummaryLedgerInnerReasonEnumTypeTransformer? _instance;
}


