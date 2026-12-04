//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PasskeySignIn {
  /// Returns a new [PasskeySignIn] instance.
  PasskeySignIn({
    required this.challengeId,
    this.response = const {},
  });

  String challengeId;

  /// The browser's answer as JSON (AuthenticationResponseJSON, `credential.toJSON()`).
  Map<String, Object> response;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PasskeySignIn &&
    other.challengeId == challengeId &&
    _deepEquality.equals(other.response, response);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (challengeId.hashCode) +
    (response.hashCode);

  @override
  String toString() => 'PasskeySignIn[challengeId=$challengeId, response=$response]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'challenge_id'] = this.challengeId;
      json[r'response'] = this.response;
    return json;
  }

  /// Returns a new [PasskeySignIn] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PasskeySignIn? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'challenge_id'), 'Required key "PasskeySignIn[challenge_id]" is missing from JSON.');
        assert(json[r'challenge_id'] != null, 'Required key "PasskeySignIn[challenge_id]" has a null value in JSON.');
        assert(json.containsKey(r'response'), 'Required key "PasskeySignIn[response]" is missing from JSON.');
        assert(json[r'response'] != null, 'Required key "PasskeySignIn[response]" has a null value in JSON.');
        return true;
      }());

      return PasskeySignIn(
        challengeId: mapValueOfType<String>(json, r'challenge_id')!,
        response: mapCastOfType<String, Object>(json, r'response')!,
      );
    }
    return null;
  }

  static List<PasskeySignIn> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PasskeySignIn>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PasskeySignIn.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PasskeySignIn> mapFromJson(dynamic json) {
    final map = <String, PasskeySignIn>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PasskeySignIn.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PasskeySignIn-objects as value to a dart map
  static Map<String, List<PasskeySignIn>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PasskeySignIn>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PasskeySignIn.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'challenge_id',
    'response',
  };
}

