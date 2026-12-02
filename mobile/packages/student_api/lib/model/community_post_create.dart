//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CommunityPostCreate {
  /// Returns a new [CommunityPostCreate] instance.
  CommunityPostCreate({
    required this.body,
    this.pollOptions = const [],
    this.mediaId,
  });

  String body;

  List<String> pollOptions;

  /// 0.42.0. The id from POST /v1/community/media; one photo per post.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? mediaId;

  @override
  bool operator ==(Object other) => identical(this, other) || other is CommunityPostCreate &&
    other.body == body &&
    _deepEquality.equals(other.pollOptions, pollOptions) &&
    other.mediaId == mediaId;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (body.hashCode) +
    (pollOptions.hashCode) +
    (mediaId == null ? 0 : mediaId!.hashCode);

  @override
  String toString() => 'CommunityPostCreate[body=$body, pollOptions=$pollOptions, mediaId=$mediaId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'body'] = this.body;
      json[r'poll_options'] = this.pollOptions;
    if (this.mediaId != null) {
      json[r'media_id'] = this.mediaId;
    } else {
      json[r'media_id'] = null;
    }
    return json;
  }

  /// Returns a new [CommunityPostCreate] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CommunityPostCreate? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'body'), 'Required key "CommunityPostCreate[body]" is missing from JSON.');
        assert(json[r'body'] != null, 'Required key "CommunityPostCreate[body]" has a null value in JSON.');
        return true;
      }());

      return CommunityPostCreate(
        body: mapValueOfType<String>(json, r'body')!,
        pollOptions: json[r'poll_options'] is Iterable
            ? (json[r'poll_options'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        mediaId: mapValueOfType<String>(json, r'media_id'),
      );
    }
    return null;
  }

  static List<CommunityPostCreate> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CommunityPostCreate>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CommunityPostCreate.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CommunityPostCreate> mapFromJson(dynamic json) {
    final map = <String, CommunityPostCreate>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CommunityPostCreate.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CommunityPostCreate-objects as value to a dart map
  static Map<String, List<CommunityPostCreate>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<CommunityPostCreate>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CommunityPostCreate.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'body',
  };
}

