//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class Course {
  /// Returns a new [Course] instance.
  Course({
    required this.id,
    required this.name,
    required this.shortName,
    required this.pricePaise,
    required this.family,
    required this.familyName,
  });

  String id;

  String name;

  /// A short label for the long-course card; null means use name.
  String? shortName;

  /// Minimum value: 0
  int pricePaise;

  /// The course family slug (0.42.0), null when the course is in no family.
  String? family;

  String? familyName;

  @override
  bool operator ==(Object other) => identical(this, other) || other is Course &&
    other.id == id &&
    other.name == name &&
    other.shortName == shortName &&
    other.pricePaise == pricePaise &&
    other.family == family &&
    other.familyName == familyName;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (name.hashCode) +
    (shortName == null ? 0 : shortName!.hashCode) +
    (pricePaise.hashCode) +
    (family == null ? 0 : family!.hashCode) +
    (familyName == null ? 0 : familyName!.hashCode);

  @override
  String toString() => 'Course[id=$id, name=$name, shortName=$shortName, pricePaise=$pricePaise, family=$family, familyName=$familyName]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'name'] = this.name;
    if (this.shortName != null) {
      json[r'short_name'] = this.shortName;
    } else {
      json[r'short_name'] = null;
    }
      json[r'price_paise'] = this.pricePaise;
    if (this.family != null) {
      json[r'family'] = this.family;
    } else {
      json[r'family'] = null;
    }
    if (this.familyName != null) {
      json[r'family_name'] = this.familyName;
    } else {
      json[r'family_name'] = null;
    }
    return json;
  }

  /// Returns a new [Course] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static Course? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "Course[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "Course[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "Course[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "Course[name]" has a null value in JSON.');
        assert(json.containsKey(r'short_name'), 'Required key "Course[short_name]" is missing from JSON.');
        assert(json.containsKey(r'price_paise'), 'Required key "Course[price_paise]" is missing from JSON.');
        assert(json[r'price_paise'] != null, 'Required key "Course[price_paise]" has a null value in JSON.');
        assert(json.containsKey(r'family'), 'Required key "Course[family]" is missing from JSON.');
        assert(json.containsKey(r'family_name'), 'Required key "Course[family_name]" is missing from JSON.');
        return true;
      }());

      return Course(
        id: mapValueOfType<String>(json, r'id')!,
        name: mapValueOfType<String>(json, r'name')!,
        shortName: mapValueOfType<String>(json, r'short_name'),
        pricePaise: mapValueOfType<int>(json, r'price_paise')!,
        family: mapValueOfType<String>(json, r'family'),
        familyName: mapValueOfType<String>(json, r'family_name'),
      );
    }
    return null;
  }

  static List<Course> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <Course>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = Course.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, Course> mapFromJson(dynamic json) {
    final map = <String, Course>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = Course.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of Course-objects as value to a dart map
  static Map<String, List<Course>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<Course>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = Course.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'name',
    'short_name',
    'price_paise',
    'family',
    'family_name',
  };
}

