//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CommunityShare {
  /// Returns a new [CommunityShare] instance.
  CommunityShare({
    required this.token,
    required this.path,
    required this.url,
  });

  String token;

  /// The app path, with the token; prefix your own web origin.
  String path;

  /// Full link when a student web origin is configured.
  String? url;

  @override
  bool operator ==(Object other) => identical(this, other) || other is CommunityShare &&
    other.token == token &&
    other.path == path &&
    other.url == url;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (token.hashCode) +
    (path.hashCode) +
    (url == null ? 0 : url!.hashCode);

  @override
  String toString() => 'CommunityShare[token=$token, path=$path, url=$url]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'token'] = this.token;
      json[r'path'] = this.path;
    if (this.url != null) {
      json[r'url'] = this.url;
    } else {
      json[r'url'] = null;
    }
    return json;
  }

  /// Returns a new [CommunityShare] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CommunityShare? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'token'), 'Required key "CommunityShare[token]" is missing from JSON.');
        assert(json[r'token'] != null, 'Required key "CommunityShare[token]" has a null value in JSON.');
        assert(json.containsKey(r'path'), 'Required key "CommunityShare[path]" is missing from JSON.');
        assert(json[r'path'] != null, 'Required key "CommunityShare[path]" has a null value in JSON.');
        assert(json.containsKey(r'url'), 'Required key "CommunityShare[url]" is missing from JSON.');
        return true;
      }());

      return CommunityShare(
        token: mapValueOfType<String>(json, r'token')!,
        path: mapValueOfType<String>(json, r'path')!,
        url: mapValueOfType<String>(json, r'url'),
      );
    }
    return null;
  }

  static List<CommunityShare> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CommunityShare>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CommunityShare.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CommunityShare> mapFromJson(dynamic json) {
    final map = <String, CommunityShare>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CommunityShare.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CommunityShare-objects as value to a dart map
  static Map<String, List<CommunityShare>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<CommunityShare>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CommunityShare.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'token',
    'path',
    'url',
  };
}

