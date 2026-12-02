//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PublicBatchFeedDemandValue {
  /// Returns a new [PublicBatchFeedDemandValue] instance.
  PublicBatchFeedDemandValue({
    required this.askedToday,
    required this.admissionsThisWeek,
    required this.admissionsLastWeek,
  });

  /// Enquiries naming the courses of the family today (IST); null under 3.
  ///
  /// Minimum value: 0
  int? askedToday;

  /// Minimum value: 0
  int admissionsThisWeek;

  /// Minimum value: 0
  int admissionsLastWeek;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PublicBatchFeedDemandValue &&
    other.askedToday == askedToday &&
    other.admissionsThisWeek == admissionsThisWeek &&
    other.admissionsLastWeek == admissionsLastWeek;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (askedToday == null ? 0 : askedToday!.hashCode) +
    (admissionsThisWeek.hashCode) +
    (admissionsLastWeek.hashCode);

  @override
  String toString() => 'PublicBatchFeedDemandValue[askedToday=$askedToday, admissionsThisWeek=$admissionsThisWeek, admissionsLastWeek=$admissionsLastWeek]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.askedToday != null) {
      json[r'asked_today'] = this.askedToday;
    } else {
      json[r'asked_today'] = null;
    }
      json[r'admissions_this_week'] = this.admissionsThisWeek;
      json[r'admissions_last_week'] = this.admissionsLastWeek;
    return json;
  }

  /// Returns a new [PublicBatchFeedDemandValue] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PublicBatchFeedDemandValue? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'asked_today'), 'Required key "PublicBatchFeedDemandValue[asked_today]" is missing from JSON.');
        assert(json.containsKey(r'admissions_this_week'), 'Required key "PublicBatchFeedDemandValue[admissions_this_week]" is missing from JSON.');
        assert(json[r'admissions_this_week'] != null, 'Required key "PublicBatchFeedDemandValue[admissions_this_week]" has a null value in JSON.');
        assert(json.containsKey(r'admissions_last_week'), 'Required key "PublicBatchFeedDemandValue[admissions_last_week]" is missing from JSON.');
        assert(json[r'admissions_last_week'] != null, 'Required key "PublicBatchFeedDemandValue[admissions_last_week]" has a null value in JSON.');
        return true;
      }());

      return PublicBatchFeedDemandValue(
        askedToday: mapValueOfType<int>(json, r'asked_today'),
        admissionsThisWeek: mapValueOfType<int>(json, r'admissions_this_week')!,
        admissionsLastWeek: mapValueOfType<int>(json, r'admissions_last_week')!,
      );
    }
    return null;
  }

  static List<PublicBatchFeedDemandValue> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PublicBatchFeedDemandValue>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PublicBatchFeedDemandValue.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PublicBatchFeedDemandValue> mapFromJson(dynamic json) {
    final map = <String, PublicBatchFeedDemandValue>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PublicBatchFeedDemandValue.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PublicBatchFeedDemandValue-objects as value to a dart map
  static Map<String, List<PublicBatchFeedDemandValue>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PublicBatchFeedDemandValue>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PublicBatchFeedDemandValue.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'asked_today',
    'admissions_this_week',
    'admissions_last_week',
  };
}

