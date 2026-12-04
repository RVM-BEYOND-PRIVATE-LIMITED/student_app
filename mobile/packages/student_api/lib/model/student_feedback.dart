//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StudentFeedback {
  /// Returns a new [StudentFeedback] instance.
  StudentFeedback({
    required this.period,
    this.targets = const [],
    this.earlier = const [],
  });

  String period;

  List<StudentFeedbackTargetsInner> targets;

  List<StudentFeedbackEarlierInner> earlier;

  @override
  bool operator ==(Object other) => identical(this, other) || other is StudentFeedback &&
    other.period == period &&
    _deepEquality.equals(other.targets, targets) &&
    _deepEquality.equals(other.earlier, earlier);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (period.hashCode) +
    (targets.hashCode) +
    (earlier.hashCode);

  @override
  String toString() => 'StudentFeedback[period=$period, targets=$targets, earlier=$earlier]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'period'] = this.period;
      json[r'targets'] = this.targets;
      json[r'earlier'] = this.earlier;
    return json;
  }

  /// Returns a new [StudentFeedback] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StudentFeedback? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'period'), 'Required key "StudentFeedback[period]" is missing from JSON.');
        assert(json[r'period'] != null, 'Required key "StudentFeedback[period]" has a null value in JSON.');
        assert(json.containsKey(r'targets'), 'Required key "StudentFeedback[targets]" is missing from JSON.');
        assert(json[r'targets'] != null, 'Required key "StudentFeedback[targets]" has a null value in JSON.');
        assert(json.containsKey(r'earlier'), 'Required key "StudentFeedback[earlier]" is missing from JSON.');
        assert(json[r'earlier'] != null, 'Required key "StudentFeedback[earlier]" has a null value in JSON.');
        return true;
      }());

      return StudentFeedback(
        period: mapValueOfType<String>(json, r'period')!,
        targets: StudentFeedbackTargetsInner.listFromJson(json[r'targets']),
        earlier: StudentFeedbackEarlierInner.listFromJson(json[r'earlier']),
      );
    }
    return null;
  }

  static List<StudentFeedback> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <StudentFeedback>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StudentFeedback.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StudentFeedback> mapFromJson(dynamic json) {
    final map = <String, StudentFeedback>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StudentFeedback.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StudentFeedback-objects as value to a dart map
  static Map<String, List<StudentFeedback>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<StudentFeedback>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StudentFeedback.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'period',
    'targets',
    'earlier',
  };
}

