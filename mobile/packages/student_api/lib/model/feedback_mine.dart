//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class FeedbackMine {
  /// Returns a new [FeedbackMine] instance.
  FeedbackMine({
    required this.rating,
    required this.comment,
    required this.reply,
    required this.repliedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Minimum value: 1
  /// Maximum value: 5
  int rating;

  String? comment;

  /// RVM's reply.
  String? reply;

  DateTime? repliedAt;

  DateTime createdAt;

  DateTime updatedAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is FeedbackMine &&
    other.rating == rating &&
    other.comment == comment &&
    other.reply == reply &&
    other.repliedAt == repliedAt &&
    other.createdAt == createdAt &&
    other.updatedAt == updatedAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (rating.hashCode) +
    (comment == null ? 0 : comment!.hashCode) +
    (reply == null ? 0 : reply!.hashCode) +
    (repliedAt == null ? 0 : repliedAt!.hashCode) +
    (createdAt.hashCode) +
    (updatedAt.hashCode);

  @override
  String toString() => 'FeedbackMine[rating=$rating, comment=$comment, reply=$reply, repliedAt=$repliedAt, createdAt=$createdAt, updatedAt=$updatedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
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
      json[r'created_at'] = this.createdAt.toUtc().toIso8601String();
      json[r'updated_at'] = this.updatedAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [FeedbackMine] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static FeedbackMine? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'rating'), 'Required key "FeedbackMine[rating]" is missing from JSON.');
        assert(json[r'rating'] != null, 'Required key "FeedbackMine[rating]" has a null value in JSON.');
        assert(json.containsKey(r'comment'), 'Required key "FeedbackMine[comment]" is missing from JSON.');
        assert(json.containsKey(r'reply'), 'Required key "FeedbackMine[reply]" is missing from JSON.');
        assert(json.containsKey(r'replied_at'), 'Required key "FeedbackMine[replied_at]" is missing from JSON.');
        assert(json.containsKey(r'created_at'), 'Required key "FeedbackMine[created_at]" is missing from JSON.');
        assert(json[r'created_at'] != null, 'Required key "FeedbackMine[created_at]" has a null value in JSON.');
        assert(json.containsKey(r'updated_at'), 'Required key "FeedbackMine[updated_at]" is missing from JSON.');
        assert(json[r'updated_at'] != null, 'Required key "FeedbackMine[updated_at]" has a null value in JSON.');
        return true;
      }());

      return FeedbackMine(
        rating: mapValueOfType<int>(json, r'rating')!,
        comment: mapValueOfType<String>(json, r'comment'),
        reply: mapValueOfType<String>(json, r'reply'),
        repliedAt: mapDateTime(json, r'replied_at', r''),
        createdAt: mapDateTime(json, r'created_at', r'')!,
        updatedAt: mapDateTime(json, r'updated_at', r'')!,
      );
    }
    return null;
  }

  static List<FeedbackMine> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <FeedbackMine>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FeedbackMine.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, FeedbackMine> mapFromJson(dynamic json) {
    final map = <String, FeedbackMine>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = FeedbackMine.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of FeedbackMine-objects as value to a dart map
  static Map<String, List<FeedbackMine>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<FeedbackMine>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = FeedbackMine.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'rating',
    'comment',
    'reply',
    'replied_at',
    'created_at',
    'updated_at',
  };
}

