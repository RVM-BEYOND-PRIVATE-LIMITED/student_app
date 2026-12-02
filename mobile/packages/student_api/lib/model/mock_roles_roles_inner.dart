//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MockRolesRolesInner {
  /// Returns a new [MockRolesRolesInner] instance.
  MockRolesRolesInner({
    required this.id,
    required this.name,
    required this.questionCount,
    required this.minutes,
    required this.attempts,
    required this.lastAttempt,
  });

  String id;

  String name;

  /// Minimum value: 0
  int questionCount;

  /// Minimum value: 1
  int minutes;

  /// Minimum value: 0
  int attempts;

  MockRolesRolesInnerLastAttempt? lastAttempt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MockRolesRolesInner &&
    other.id == id &&
    other.name == name &&
    other.questionCount == questionCount &&
    other.minutes == minutes &&
    other.attempts == attempts &&
    other.lastAttempt == lastAttempt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (name.hashCode) +
    (questionCount.hashCode) +
    (minutes.hashCode) +
    (attempts.hashCode) +
    (lastAttempt == null ? 0 : lastAttempt!.hashCode);

  @override
  String toString() => 'MockRolesRolesInner[id=$id, name=$name, questionCount=$questionCount, minutes=$minutes, attempts=$attempts, lastAttempt=$lastAttempt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'name'] = this.name;
      json[r'question_count'] = this.questionCount;
      json[r'minutes'] = this.minutes;
      json[r'attempts'] = this.attempts;
    if (this.lastAttempt != null) {
      json[r'last_attempt'] = this.lastAttempt;
    } else {
      json[r'last_attempt'] = null;
    }
    return json;
  }

  /// Returns a new [MockRolesRolesInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MockRolesRolesInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "MockRolesRolesInner[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "MockRolesRolesInner[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "MockRolesRolesInner[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "MockRolesRolesInner[name]" has a null value in JSON.');
        assert(json.containsKey(r'question_count'), 'Required key "MockRolesRolesInner[question_count]" is missing from JSON.');
        assert(json[r'question_count'] != null, 'Required key "MockRolesRolesInner[question_count]" has a null value in JSON.');
        assert(json.containsKey(r'minutes'), 'Required key "MockRolesRolesInner[minutes]" is missing from JSON.');
        assert(json[r'minutes'] != null, 'Required key "MockRolesRolesInner[minutes]" has a null value in JSON.');
        assert(json.containsKey(r'attempts'), 'Required key "MockRolesRolesInner[attempts]" is missing from JSON.');
        assert(json[r'attempts'] != null, 'Required key "MockRolesRolesInner[attempts]" has a null value in JSON.');
        assert(json.containsKey(r'last_attempt'), 'Required key "MockRolesRolesInner[last_attempt]" is missing from JSON.');
        return true;
      }());

      return MockRolesRolesInner(
        id: mapValueOfType<String>(json, r'id')!,
        name: mapValueOfType<String>(json, r'name')!,
        questionCount: mapValueOfType<int>(json, r'question_count')!,
        minutes: mapValueOfType<int>(json, r'minutes')!,
        attempts: mapValueOfType<int>(json, r'attempts')!,
        lastAttempt: MockRolesRolesInnerLastAttempt.fromJson(json[r'last_attempt']),
      );
    }
    return null;
  }

  static List<MockRolesRolesInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MockRolesRolesInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MockRolesRolesInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MockRolesRolesInner> mapFromJson(dynamic json) {
    final map = <String, MockRolesRolesInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MockRolesRolesInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MockRolesRolesInner-objects as value to a dart map
  static Map<String, List<MockRolesRolesInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MockRolesRolesInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MockRolesRolesInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'name',
    'question_count',
    'minutes',
    'attempts',
    'last_attempt',
  };
}

