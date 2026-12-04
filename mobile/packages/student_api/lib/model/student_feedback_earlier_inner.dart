//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StudentFeedbackEarlierInner {
  /// Returns a new [StudentFeedbackEarlierInner] instance.
  StudentFeedbackEarlierInner({
    required this.period,
    required this.topic,
    required this.batchName,
    required this.facultyName,
    required this.rating,
    required this.comment,
    required this.reply,
    required this.repliedAt,
  });

  String period;

  StudentFeedbackEarlierInnerTopicEnum topic;

  String? batchName;

  String? facultyName;

  /// Minimum value: 1
  /// Maximum value: 5
  int rating;

  String? comment;

  String? reply;

  DateTime? repliedAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is StudentFeedbackEarlierInner &&
    other.period == period &&
    other.topic == topic &&
    other.batchName == batchName &&
    other.facultyName == facultyName &&
    other.rating == rating &&
    other.comment == comment &&
    other.reply == reply &&
    other.repliedAt == repliedAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (period.hashCode) +
    (topic.hashCode) +
    (batchName == null ? 0 : batchName!.hashCode) +
    (facultyName == null ? 0 : facultyName!.hashCode) +
    (rating.hashCode) +
    (comment == null ? 0 : comment!.hashCode) +
    (reply == null ? 0 : reply!.hashCode) +
    (repliedAt == null ? 0 : repliedAt!.hashCode);

  @override
  String toString() => 'StudentFeedbackEarlierInner[period=$period, topic=$topic, batchName=$batchName, facultyName=$facultyName, rating=$rating, comment=$comment, reply=$reply, repliedAt=$repliedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'period'] = this.period;
      json[r'topic'] = this.topic;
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
      json[r'rating'] = this.rating;
    if (this.comment != null) {
      json[r'comment'] = this.comment;
    } else {
      json[r'comment'] = null;
    }
    if (this.reply != null) {
      json[r'reply'] = this.reply;
    } else {
      json[r'reply'] = null;
    }
    if (this.repliedAt != null) {
      json[r'replied_at'] = this.repliedAt!.toUtc().toIso8601String();
    } else {
      json[r'replied_at'] = null;
    }
    return json;
  }

  /// Returns a new [StudentFeedbackEarlierInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StudentFeedbackEarlierInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'period'), 'Required key "StudentFeedbackEarlierInner[period]" is missing from JSON.');
        assert(json[r'period'] != null, 'Required key "StudentFeedbackEarlierInner[period]" has a null value in JSON.');
        assert(json.containsKey(r'topic'), 'Required key "StudentFeedbackEarlierInner[topic]" is missing from JSON.');
        assert(json[r'topic'] != null, 'Required key "StudentFeedbackEarlierInner[topic]" has a null value in JSON.');
        assert(json.containsKey(r'batch_name'), 'Required key "StudentFeedbackEarlierInner[batch_name]" is missing from JSON.');
        assert(json.containsKey(r'faculty_name'), 'Required key "StudentFeedbackEarlierInner[faculty_name]" is missing from JSON.');
        assert(json.containsKey(r'rating'), 'Required key "StudentFeedbackEarlierInner[rating]" is missing from JSON.');
        assert(json[r'rating'] != null, 'Required key "StudentFeedbackEarlierInner[rating]" has a null value in JSON.');
        assert(json.containsKey(r'comment'), 'Required key "StudentFeedbackEarlierInner[comment]" is missing from JSON.');
        assert(json.containsKey(r'reply'), 'Required key "StudentFeedbackEarlierInner[reply]" is missing from JSON.');
        assert(json.containsKey(r'replied_at'), 'Required key "StudentFeedbackEarlierInner[replied_at]" is missing from JSON.');
        return true;
      }());

      return StudentFeedbackEarlierInner(
        period: mapValueOfType<String>(json, r'period')!,
        topic: StudentFeedbackEarlierInnerTopicEnum.fromJson(json[r'topic'])!,
        batchName: mapValueOfType<String>(json, r'batch_name'),
        facultyName: mapValueOfType<String>(json, r'faculty_name'),
        rating: mapValueOfType<int>(json, r'rating')!,
        comment: mapValueOfType<String>(json, r'comment'),
        reply: mapValueOfType<String>(json, r'reply'),
        repliedAt: mapDateTime(json, r'replied_at', r''),
      );
    }
    return null;
  }

  static List<StudentFeedbackEarlierInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <StudentFeedbackEarlierInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StudentFeedbackEarlierInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StudentFeedbackEarlierInner> mapFromJson(dynamic json) {
    final map = <String, StudentFeedbackEarlierInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StudentFeedbackEarlierInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StudentFeedbackEarlierInner-objects as value to a dart map
  static Map<String, List<StudentFeedbackEarlierInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<StudentFeedbackEarlierInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StudentFeedbackEarlierInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'period',
    'topic',
    'batch_name',
    'faculty_name',
    'rating',
    'comment',
    'reply',
    'replied_at',
  };
}


enum StudentFeedbackEarlierInnerTopicEnum {
  faculty._(r'faculty'),
  course._(r'course'),
  centre._(r'centre'),
  app._(r'app'),
  ;

  /// Instantiate a new enum with the provided value.
  const StudentFeedbackEarlierInnerTopicEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [StudentFeedbackEarlierInnerTopicEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static StudentFeedbackEarlierInnerTopicEnum? fromJson(dynamic value) => StudentFeedbackEarlierInnerTopicEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [StudentFeedbackEarlierInnerTopicEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<StudentFeedbackEarlierInnerTopicEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <StudentFeedbackEarlierInnerTopicEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StudentFeedbackEarlierInnerTopicEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [StudentFeedbackEarlierInnerTopicEnum] to String,
/// and [decode] dynamic data back to [StudentFeedbackEarlierInnerTopicEnum].
class StudentFeedbackEarlierInnerTopicEnumTypeTransformer {
  factory StudentFeedbackEarlierInnerTopicEnumTypeTransformer() => _instance ??= const StudentFeedbackEarlierInnerTopicEnumTypeTransformer._();

  const StudentFeedbackEarlierInnerTopicEnumTypeTransformer._();

  String encode(StudentFeedbackEarlierInnerTopicEnum data) => data._value;

  /// Returns the instance of [StudentFeedbackEarlierInnerTopicEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  StudentFeedbackEarlierInnerTopicEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is StudentFeedbackEarlierInnerTopicEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'faculty': return StudentFeedbackEarlierInnerTopicEnum.faculty;
        case r'course': return StudentFeedbackEarlierInnerTopicEnum.course;
        case r'centre': return StudentFeedbackEarlierInnerTopicEnum.centre;
        case r'app': return StudentFeedbackEarlierInnerTopicEnum.app;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static StudentFeedbackEarlierInnerTopicEnumTypeTransformer? _instance;
}


