//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TestScoresUpcomingInner {
  /// Returns a new [TestScoresUpcomingInner] instance.
  TestScoresUpcomingInner({
    required this.testId,
    required this.courseId,
    required this.courseName,
    required this.moduleName,
    required this.testDate,
    required this.maxMarks,
  });

  String testId;

  String courseId;

  String? courseName;

  String moduleName;

  DateTime testDate;

  num maxMarks;

  @override
  bool operator ==(Object other) => identical(this, other) || other is TestScoresUpcomingInner &&
    other.testId == testId &&
    other.courseId == courseId &&
    other.courseName == courseName &&
    other.moduleName == moduleName &&
    other.testDate == testDate &&
    other.maxMarks == maxMarks;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (testId.hashCode) +
    (courseId.hashCode) +
    (courseName == null ? 0 : courseName!.hashCode) +
    (moduleName.hashCode) +
    (testDate.hashCode) +
    (maxMarks.hashCode);

  @override
  String toString() => 'TestScoresUpcomingInner[testId=$testId, courseId=$courseId, courseName=$courseName, moduleName=$moduleName, testDate=$testDate, maxMarks=$maxMarks]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'test_id'] = this.testId;
      json[r'course_id'] = this.courseId;
    if (this.courseName != null) {
      json[r'course_name'] = this.courseName;
    } else {
      json[r'course_name'] = null;
    }
      json[r'module_name'] = this.moduleName;
      json[r'test_date'] = _dateFormatter.format(this.testDate);
      json[r'max_marks'] = this.maxMarks;
    return json;
  }

  /// Returns a new [TestScoresUpcomingInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TestScoresUpcomingInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'test_id'), 'Required key "TestScoresUpcomingInner[test_id]" is missing from JSON.');
        assert(json[r'test_id'] != null, 'Required key "TestScoresUpcomingInner[test_id]" has a null value in JSON.');
        assert(json.containsKey(r'course_id'), 'Required key "TestScoresUpcomingInner[course_id]" is missing from JSON.');
        assert(json[r'course_id'] != null, 'Required key "TestScoresUpcomingInner[course_id]" has a null value in JSON.');
        assert(json.containsKey(r'course_name'), 'Required key "TestScoresUpcomingInner[course_name]" is missing from JSON.');
        assert(json.containsKey(r'module_name'), 'Required key "TestScoresUpcomingInner[module_name]" is missing from JSON.');
        assert(json[r'module_name'] != null, 'Required key "TestScoresUpcomingInner[module_name]" has a null value in JSON.');
        assert(json.containsKey(r'test_date'), 'Required key "TestScoresUpcomingInner[test_date]" is missing from JSON.');
        assert(json[r'test_date'] != null, 'Required key "TestScoresUpcomingInner[test_date]" has a null value in JSON.');
        assert(json.containsKey(r'max_marks'), 'Required key "TestScoresUpcomingInner[max_marks]" is missing from JSON.');
        assert(json[r'max_marks'] != null, 'Required key "TestScoresUpcomingInner[max_marks]" has a null value in JSON.');
        return true;
      }());

      return TestScoresUpcomingInner(
        testId: mapValueOfType<String>(json, r'test_id')!,
        courseId: mapValueOfType<String>(json, r'course_id')!,
        courseName: mapValueOfType<String>(json, r'course_name'),
        moduleName: mapValueOfType<String>(json, r'module_name')!,
        testDate: mapDateTime(json, r'test_date', r'')!,
        maxMarks: num.parse('${json[r'max_marks']}'),
      );
    }
    return null;
  }

  static List<TestScoresUpcomingInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <TestScoresUpcomingInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TestScoresUpcomingInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TestScoresUpcomingInner> mapFromJson(dynamic json) {
    final map = <String, TestScoresUpcomingInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TestScoresUpcomingInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TestScoresUpcomingInner-objects as value to a dart map
  static Map<String, List<TestScoresUpcomingInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<TestScoresUpcomingInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TestScoresUpcomingInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'test_id',
    'course_id',
    'course_name',
    'module_name',
    'test_date',
    'max_marks',
  };
}

