//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class FeedbackSave {
  /// Returns a new [FeedbackSave] instance.
  FeedbackSave({
    required this.topic,
    this.batchId,
    required this.rating,
    this.comment,
  });

  FeedbackSaveTopicEnum topic;

  String? batchId;

  /// Minimum value: 1
  /// Maximum value: 5
  int rating;

  String? comment;

  @override
  bool operator ==(Object other) => identical(this, other) || other is FeedbackSave &&
    other.topic == topic &&
    other.batchId == batchId &&
    other.rating == rating &&
    other.comment == comment;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (topic.hashCode) +
    (batchId == null ? 0 : batchId!.hashCode) +
    (rating.hashCode) +
    (comment == null ? 0 : comment!.hashCode);

  @override
  String toString() => 'FeedbackSave[topic=$topic, batchId=$batchId, rating=$rating, comment=$comment]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'topic'] = this.topic;
    if (this.batchId != null) {
      json[r'batch_id'] = this.batchId;
    } else {
      json[r'batch_id'] = null;
    }
      json[r'rating'] = this.rating;
    if (this.comment != null) {
      json[r'comment'] = this.comment;
    } else {
      json[r'comment'] = null;
    }
    return json;
  }

  /// Returns a new [FeedbackSave] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static FeedbackSave? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'topic'), 'Required key "FeedbackSave[topic]" is missing from JSON.');
        assert(json[r'topic'] != null, 'Required key "FeedbackSave[topic]" has a null value in JSON.');
        assert(json.containsKey(r'rating'), 'Required key "FeedbackSave[rating]" is missing from JSON.');
        assert(json[r'rating'] != null, 'Required key "FeedbackSave[rating]" has a null value in JSON.');
        return true;
      }());

      return FeedbackSave(
        topic: FeedbackSaveTopicEnum.fromJson(json[r'topic'])!,
        batchId: mapValueOfType<String>(json, r'batch_id'),
        rating: mapValueOfType<int>(json, r'rating')!,
        comment: mapValueOfType<String>(json, r'comment'),
      );
    }
    return null;
  }

  static List<FeedbackSave> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <FeedbackSave>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FeedbackSave.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, FeedbackSave> mapFromJson(dynamic json) {
    final map = <String, FeedbackSave>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = FeedbackSave.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of FeedbackSave-objects as value to a dart map
  static Map<String, List<FeedbackSave>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<FeedbackSave>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = FeedbackSave.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'topic',
    'rating',
  };
}


enum FeedbackSaveTopicEnum {
  faculty._(r'faculty'),
  course._(r'course'),
  centre._(r'centre'),
  app._(r'app'),
  ;

  /// Instantiate a new enum with the provided value.
  const FeedbackSaveTopicEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [FeedbackSaveTopicEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static FeedbackSaveTopicEnum? fromJson(dynamic value) => FeedbackSaveTopicEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [FeedbackSaveTopicEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<FeedbackSaveTopicEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <FeedbackSaveTopicEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FeedbackSaveTopicEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [FeedbackSaveTopicEnum] to String,
/// and [decode] dynamic data back to [FeedbackSaveTopicEnum].
class FeedbackSaveTopicEnumTypeTransformer {
  factory FeedbackSaveTopicEnumTypeTransformer() => _instance ??= const FeedbackSaveTopicEnumTypeTransformer._();

  const FeedbackSaveTopicEnumTypeTransformer._();

  String encode(FeedbackSaveTopicEnum data) => data._value;

  /// Returns the instance of [FeedbackSaveTopicEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  FeedbackSaveTopicEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is FeedbackSaveTopicEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'faculty': return FeedbackSaveTopicEnum.faculty;
        case r'course': return FeedbackSaveTopicEnum.course;
        case r'centre': return FeedbackSaveTopicEnum.centre;
        case r'app': return FeedbackSaveTopicEnum.app;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static FeedbackSaveTopicEnumTypeTransformer? _instance;
}


