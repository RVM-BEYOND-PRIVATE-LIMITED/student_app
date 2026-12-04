//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PasskeyChallenge {
  /// Returns a new [PasskeyChallenge] instance.
  PasskeyChallenge({
    required this.challengeId,
    this.options = const {},
  });

  /// Send it back with the browser's answer. Used once; 5 minutes.
  String challengeId;

  /// WebAuthn options as JSON (PublicKeyCredentialRequestOptionsJSON for sign-in, PublicKeyCredentialCreationOptionsJSON for adding one). Hand them to the browser (`PublicKeyCredential.parseRequestOptionsFromJSON` / `parseCreationOptionsFromJSON`, or decode the base64url fields yourself). 
  Map<String, Object> options;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PasskeyChallenge &&
    other.challengeId == challengeId &&
    _deepEquality.equals(other.options, options);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (challengeId.hashCode) +
    (options.hashCode);

  @override
  String toString() => 'PasskeyChallenge[challengeId=$challengeId, options=$options]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'challenge_id'] = this.challengeId;
      json[r'options'] = this.options;
    return json;
  }

  /// Returns a new [PasskeyChallenge] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PasskeyChallenge? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'challenge_id'), 'Required key "PasskeyChallenge[challenge_id]" is missing from JSON.');
        assert(json[r'challenge_id'] != null, 'Required key "PasskeyChallenge[challenge_id]" has a null value in JSON.');
        assert(json.containsKey(r'options'), 'Required key "PasskeyChallenge[options]" is missing from JSON.');
        assert(json[r'options'] != null, 'Required key "PasskeyChallenge[options]" has a null value in JSON.');
        return true;
      }());

      return PasskeyChallenge(
        challengeId: mapValueOfType<String>(json, r'challenge_id')!,
        options: mapCastOfType<String, Object>(json, r'options')!,
      );
    }
    return null;
  }

  static List<PasskeyChallenge> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PasskeyChallenge>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PasskeyChallenge.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PasskeyChallenge> mapFromJson(dynamic json) {
    final map = <String, PasskeyChallenge>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PasskeyChallenge.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PasskeyChallenge-objects as value to a dart map
  static Map<String, List<PasskeyChallenge>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PasskeyChallenge>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PasskeyChallenge.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'challenge_id',
    'options',
  };
}

