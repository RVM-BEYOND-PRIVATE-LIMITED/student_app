//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PublicVideoList {
  /// Returns a new [PublicVideoList] instance.
  PublicVideoList({
    required this.enabled,
    required this.version,
    required this.builtAt,
    this.videos = const [],
  });

  /// false while the switch website_content is not on: no videos.
  bool enabled;

  /// Minimum value: 0
  int version;

  DateTime? builtAt;

  List<PublicVideoListVideosInner> videos;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PublicVideoList &&
    other.enabled == enabled &&
    other.version == version &&
    other.builtAt == builtAt &&
    _deepEquality.equals(other.videos, videos);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (enabled.hashCode) +
    (version.hashCode) +
    (builtAt == null ? 0 : builtAt!.hashCode) +
    (videos.hashCode);

  @override
  String toString() => 'PublicVideoList[enabled=$enabled, version=$version, builtAt=$builtAt, videos=$videos]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'enabled'] = this.enabled;
      json[r'version'] = this.version;
    if (this.builtAt != null) {
      json[r'built_at'] = this.builtAt!.toUtc().toIso8601String();
    } else {
      json[r'built_at'] = null;
    }
      json[r'videos'] = this.videos;
    return json;
  }

  /// Returns a new [PublicVideoList] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PublicVideoList? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'enabled'), 'Required key "PublicVideoList[enabled]" is missing from JSON.');
        assert(json[r'enabled'] != null, 'Required key "PublicVideoList[enabled]" has a null value in JSON.');
        assert(json.containsKey(r'version'), 'Required key "PublicVideoList[version]" is missing from JSON.');
        assert(json[r'version'] != null, 'Required key "PublicVideoList[version]" has a null value in JSON.');
        assert(json.containsKey(r'built_at'), 'Required key "PublicVideoList[built_at]" is missing from JSON.');
        assert(json.containsKey(r'videos'), 'Required key "PublicVideoList[videos]" is missing from JSON.');
        assert(json[r'videos'] != null, 'Required key "PublicVideoList[videos]" has a null value in JSON.');
        return true;
      }());

      return PublicVideoList(
        enabled: mapValueOfType<bool>(json, r'enabled')!,
        version: mapValueOfType<int>(json, r'version')!,
        builtAt: mapDateTime(json, r'built_at', r''),
        videos: PublicVideoListVideosInner.listFromJson(json[r'videos']),
      );
    }
    return null;
  }

  static List<PublicVideoList> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PublicVideoList>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PublicVideoList.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PublicVideoList> mapFromJson(dynamic json) {
    final map = <String, PublicVideoList>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PublicVideoList.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PublicVideoList-objects as value to a dart map
  static Map<String, List<PublicVideoList>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PublicVideoList>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PublicVideoList.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'enabled',
    'version',
    'built_at',
    'videos',
  };
}

