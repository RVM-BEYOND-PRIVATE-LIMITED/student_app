//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PublicBatchFeedFamiliesInner {
  /// Returns a new [PublicBatchFeedFamiliesInner] instance.
  PublicBatchFeedFamiliesInner({
    required this.slug,
    required this.name,
    required this.defaultCourseId,
  });

  String slug;

  String name;

  String? defaultCourseId;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PublicBatchFeedFamiliesInner &&
    other.slug == slug &&
    other.name == name &&
    other.defaultCourseId == defaultCourseId;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (slug.hashCode) +
    (name.hashCode) +
    (defaultCourseId == null ? 0 : defaultCourseId!.hashCode);

  @override
  String toString() => 'PublicBatchFeedFamiliesInner[slug=$slug, name=$name, defaultCourseId=$defaultCourseId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'slug'] = this.slug;
      json[r'name'] = this.name;
    if (this.defaultCourseId != null) {
      json[r'default_course_id'] = this.defaultCourseId;
    } else {
      json[r'default_course_id'] = null;
    }
    return json;
  }

  /// Returns a new [PublicBatchFeedFamiliesInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PublicBatchFeedFamiliesInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'slug'), 'Required key "PublicBatchFeedFamiliesInner[slug]" is missing from JSON.');
        assert(json[r'slug'] != null, 'Required key "PublicBatchFeedFamiliesInner[slug]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "PublicBatchFeedFamiliesInner[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "PublicBatchFeedFamiliesInner[name]" has a null value in JSON.');
        assert(json.containsKey(r'default_course_id'), 'Required key "PublicBatchFeedFamiliesInner[default_course_id]" is missing from JSON.');
        return true;
      }());

      return PublicBatchFeedFamiliesInner(
        slug: mapValueOfType<String>(json, r'slug')!,
        name: mapValueOfType<String>(json, r'name')!,
        defaultCourseId: mapValueOfType<String>(json, r'default_course_id'),
      );
    }
    return null;
  }

  static List<PublicBatchFeedFamiliesInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PublicBatchFeedFamiliesInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PublicBatchFeedFamiliesInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PublicBatchFeedFamiliesInner> mapFromJson(dynamic json) {
    final map = <String, PublicBatchFeedFamiliesInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PublicBatchFeedFamiliesInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PublicBatchFeedFamiliesInner-objects as value to a dart map
  static Map<String, List<PublicBatchFeedFamiliesInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PublicBatchFeedFamiliesInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PublicBatchFeedFamiliesInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'slug',
    'name',
    'default_course_id',
  };
}

