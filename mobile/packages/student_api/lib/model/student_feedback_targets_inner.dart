//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StudentFeedbackTargetsInner {
  /// Returns a new [StudentFeedbackTargetsInner] instance.
  StudentFeedbackTargetsInner({
    required this.topic,
    required this.batchId,
    required this.batchName,
    required this.facultyName,
    this.courses = const [],
    required this.branchName,
    required this.mine,
  });

  StudentFeedbackTargetsInnerTopicEnum topic;

  String? batchId;

  String? batchName;

  String? facultyName;

  List<String>? courses;

  String? branchName;

  FeedbackMine? mine;

  @override
  bool operator ==(Object other) => identical(this, other) || other is StudentFeedbackTargetsInner &&
    other.topic == topic &&
    other.batchId == batchId &&
    other.batchName == batchName &&
    other.facultyName == facultyName &&
    _deepEquality.equals(other.courses, courses) &&
    other.branchName == branchName &&
    other.mine == mine;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (topic.hashCode) +
    (batchId == null ? 0 : batchId!.hashCode) +
    (batchName == null ? 0 : batchName!.hashCode) +
    (facultyName == null ? 0 : facultyName!.hashCode) +
    (courses == null ? 0 : courses!.hashCode) +
    (branchName == null ? 0 : branchName!.hashCode) +
    (mine == null ? 0 : mine!.hashCode);

  @override
  String toString() => 'StudentFeedbackTargetsInner[topic=$topic, batchId=$batchId, batchName=$batchName, facultyName=$facultyName, courses=$courses, branchName=$branchName, mine=$mine]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'topic'] = this.topic;
    if (this.batchId != null) {
      json[r'batch_id'] = this.batchId;
    } else {
      json[r'batch_id'] = null;
    }
    if (this.batchName != null) {
      json[r'batch_name'] = this.batchName;
    } else {
      json[r'batch_name'] = null;
    }
    if (this.facultyName != null) {
      json[r'faculty_name'] = this.facultyName;
    } else {
      json[r'faculty_name'] = null;
    }
    if (this.courses != null) {
      json[r'courses'] = this.courses;
    } else {
      json[r'courses'] = null;
    }
    if (this.branchName != null) {
      json[r'branch_name'] = this.branchName;
    } else {
      json[r'branch_name'] = null;
    }
    if (this.mine != null) {
      json[r'mine'] = this.mine;
    } else {
      json[r'mine'] = null;
    }
    return json;
  }

  /// Returns a new [StudentFeedbackTargetsInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StudentFeedbackTargetsInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'topic'), 'Required key "StudentFeedbackTargetsInner[topic]" is missing from JSON.');
        assert(json[r'topic'] != null, 'Required key "StudentFeedbackTargetsInner[topic]" has a null value in JSON.');
        assert(json.containsKey(r'batch_id'), 'Required key "StudentFeedbackTargetsInner[batch_id]" is missing from JSON.');
        assert(json.containsKey(r'batch_name'), 'Required key "StudentFeedbackTargetsInner[batch_name]" is missing from JSON.');
        assert(json.containsKey(r'faculty_name'), 'Required key "StudentFeedbackTargetsInner[faculty_name]" is missing from JSON.');
        assert(json.containsKey(r'courses'), 'Required key "StudentFeedbackTargetsInner[courses]" is missing from JSON.');
        assert(json.containsKey(r'branch_name'), 'Required key "StudentFeedbackTargetsInner[branch_name]" is missing from JSON.');
        assert(json.containsKey(r'mine'), 'Required key "StudentFeedbackTargetsInner[mine]" is missing from JSON.');
        return true;
      }());

      return StudentFeedbackTargetsInner(
        topic: StudentFeedbackTargetsInnerTopicEnum.fromJson(json[r'topic'])!,
        batchId: mapValueOfType<String>(json, r'batch_id'),
        batchName: mapValueOfType<String>(json, r'batch_name'),
        facultyName: mapValueOfType<String>(json, r'faculty_name'),
        courses: json[r'courses'] is Iterable
            ? (json[r'courses'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        branchName: mapValueOfType<String>(json, r'branch_name'),
        mine: FeedbackMine.fromJson(json[r'mine']),
      );
    }
    return null;
  }

  static List<StudentFeedbackTargetsInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <StudentFeedbackTargetsInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StudentFeedbackTargetsInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StudentFeedbackTargetsInner> mapFromJson(dynamic json) {
    final map = <String, StudentFeedbackTargetsInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StudentFeedbackTargetsInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StudentFeedbackTargetsInner-objects as value to a dart map
  static Map<String, List<StudentFeedbackTargetsInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<StudentFeedbackTargetsInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StudentFeedbackTargetsInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'topic',
    'batch_id',
    'batch_name',
    'faculty_name',
    'courses',
    'branch_name',
    'mine',
  };
}


enum StudentFeedbackTargetsInnerTopicEnum {
  faculty._(r'faculty'),
  course._(r'course'),
  centre._(r'centre'),
  app._(r'app'),
  ;

  /// Instantiate a new enum with the provided value.
  const StudentFeedbackTargetsInnerTopicEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [StudentFeedbackTargetsInnerTopicEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static StudentFeedbackTargetsInnerTopicEnum? fromJson(dynamic value) => StudentFeedbackTargetsInnerTopicEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [StudentFeedbackTargetsInnerTopicEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<StudentFeedbackTargetsInnerTopicEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <StudentFeedbackTargetsInnerTopicEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StudentFeedbackTargetsInnerTopicEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [StudentFeedbackTargetsInnerTopicEnum] to String,
/// and [decode] dynamic data back to [StudentFeedbackTargetsInnerTopicEnum].
class StudentFeedbackTargetsInnerTopicEnumTypeTransformer {
  factory StudentFeedbackTargetsInnerTopicEnumTypeTransformer() => _instance ??= const StudentFeedbackTargetsInnerTopicEnumTypeTransformer._();

  const StudentFeedbackTargetsInnerTopicEnumTypeTransformer._();

  String encode(StudentFeedbackTargetsInnerTopicEnum data) => data._value;

  /// Returns the instance of [StudentFeedbackTargetsInnerTopicEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  StudentFeedbackTargetsInnerTopicEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is StudentFeedbackTargetsInnerTopicEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'faculty': return StudentFeedbackTargetsInnerTopicEnum.faculty;
        case r'course': return StudentFeedbackTargetsInnerTopicEnum.course;
        case r'centre': return StudentFeedbackTargetsInnerTopicEnum.centre;
        case r'app': return StudentFeedbackTargetsInnerTopicEnum.app;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static StudentFeedbackTargetsInnerTopicEnumTypeTransformer? _instance;
}


