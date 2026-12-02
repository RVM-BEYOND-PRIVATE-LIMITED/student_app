//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CoinSummaryStreak {
  /// Returns a new [CoinSummaryStreak] instance.
  CoinSummaryStreak({
    required this.days,
    required this.todayAnswered,
    required this.todayCorrect,
  });

  /// Minimum value: 0
  int days;

  bool todayAnswered;

  bool todayCorrect;

  @override
  bool operator ==(Object other) => identical(this, other) || other is CoinSummaryStreak &&
    other.days == days &&
    other.todayAnswered == todayAnswered &&
    other.todayCorrect == todayCorrect;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (days.hashCode) +
    (todayAnswered.hashCode) +
    (todayCorrect.hashCode);

  @override
  String toString() => 'CoinSummaryStreak[days=$days, todayAnswered=$todayAnswered, todayCorrect=$todayCorrect]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'days'] = this.days;
      json[r'today_answered'] = this.todayAnswered;
      json[r'today_correct'] = this.todayCorrect;
    return json;
  }

  /// Returns a new [CoinSummaryStreak] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CoinSummaryStreak? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'days'), 'Required key "CoinSummaryStreak[days]" is missing from JSON.');
        assert(json[r'days'] != null, 'Required key "CoinSummaryStreak[days]" has a null value in JSON.');
        assert(json.containsKey(r'today_answered'), 'Required key "CoinSummaryStreak[today_answered]" is missing from JSON.');
        assert(json[r'today_answered'] != null, 'Required key "CoinSummaryStreak[today_answered]" has a null value in JSON.');
        assert(json.containsKey(r'today_correct'), 'Required key "CoinSummaryStreak[today_correct]" is missing from JSON.');
        assert(json[r'today_correct'] != null, 'Required key "CoinSummaryStreak[today_correct]" has a null value in JSON.');
        return true;
      }());

      return CoinSummaryStreak(
        days: mapValueOfType<int>(json, r'days')!,
        todayAnswered: mapValueOfType<bool>(json, r'today_answered')!,
        todayCorrect: mapValueOfType<bool>(json, r'today_correct')!,
      );
    }
    return null;
  }

  static List<CoinSummaryStreak> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CoinSummaryStreak>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CoinSummaryStreak.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CoinSummaryStreak> mapFromJson(dynamic json) {
    final map = <String, CoinSummaryStreak>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CoinSummaryStreak.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CoinSummaryStreak-objects as value to a dart map
  static Map<String, List<CoinSummaryStreak>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<CoinSummaryStreak>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CoinSummaryStreak.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'days',
    'today_answered',
    'today_correct',
  };
}

