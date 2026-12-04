//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PasskeyAdd {
  /// Returns a new [PasskeyAdd] instance.
  PasskeyAdd({
    required this.challengeId,
    this.response = const {},
    this.label,
  });

  String challengeId;

  /// The browser's answer as JSON (RegistrationResponseJSON, `credential.toJSON()`).
  Map<String, Object> response;

  /// A name the student gives it, for example \"My phone\".
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? label;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PasskeyAdd &&
    other.challengeId == challengeId &&
    _deepEquality.equals(other.response, response) &&
    other.label == label;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (challengeId.hashCode) +
    (response.hashCode) +
    (label == null ? 0 : label!.hashCode);

  @override
  String toString() => 'PasskeyAdd[challengeId=$challengeId, response=$response, label=$label]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'challenge_id'] = this.challengeId;
      json[r'response'] = this.response;
    if (this.label != null) {
      json[r'label'] = this.label;
    } else {
      json[r'label'] = null;
    }
    return json;
  }

  /// Returns a new [PasskeyAdd] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PasskeyAdd? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'challenge_id'), 'Required key "PasskeyAdd[challenge_id]" is missing from JSON.');
        assert(json[r'challenge_id'] != null, 'Required key "PasskeyAdd[challenge_id]" has a null value in JSON.');
        assert(json.containsKey(r'response'), 'Required key "PasskeyAdd[response]" is missing from JSON.');
        assert(json[r'response'] != null, 'Required key "PasskeyAdd[response]" has a null value in JSON.');
        return true;
      }());

      return PasskeyAdd(
        challengeId: mapValueOfType<String>(json, r'challenge_id')!,
        response: mapCastOfType<String, Object>(json, r'response')!,
        label: mapValueOfType<String>(json, r'label'),
      );
    }
    return null;
  }

  static List<PasskeyAdd> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PasskeyAdd>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PasskeyAdd.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PasskeyAdd> mapFromJson(dynamic json) {
    final map = <String, PasskeyAdd>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PasskeyAdd.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PasskeyAdd-objects as value to a dart map
  static Map<String, List<PasskeyAdd>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PasskeyAdd>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PasskeyAdd.listFromJson(entry.value, growable: growable,);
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

