//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MeSignIn {
  /// Returns a new [MeSignIn] instance.
  MeSignIn({
    required this.passwordSet,
    required this.username,
    required this.needsPassword,
    required this.passkeys,
  });

  bool passwordSet;

  /// The username the student chose (lower case), or null. The phone number always works too.
  String? username;

  /// True until the student makes a password. Show the \"Create your password\" screen before anything else (KP: required after the first sign-in with a code). Older apps that do not know it still work. 
  bool needsPassword;

  /// How many fingerprint or face sign-ins (web passkeys) the account has.
  ///
  /// Minimum value: 0
  int passkeys;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MeSignIn &&
    other.passwordSet == passwordSet &&
    other.username == username &&
    other.needsPassword == needsPassword &&
    other.passkeys == passkeys;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (passwordSet.hashCode) +
    (username == null ? 0 : username!.hashCode) +
    (needsPassword.hashCode) +
    (passkeys.hashCode);

  @override
  String toString() => 'MeSignIn[passwordSet=$passwordSet, username=$username, needsPassword=$needsPassword, passkeys=$passkeys]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'password_set'] = this.passwordSet;
    if (this.username != null) {
      json[r'username'] = this.username;
    } else {
      json[r'username'] = null;
    }
      json[r'needs_password'] = this.needsPassword;
      json[r'passkeys'] = this.passkeys;
    return json;
  }

  /// Returns a new [MeSignIn] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MeSignIn? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'password_set'), 'Required key "MeSignIn[password_set]" is missing from JSON.');
        assert(json[r'password_set'] != null, 'Required key "MeSignIn[password_set]" has a null value in JSON.');
        assert(json.containsKey(r'username'), 'Required key "MeSignIn[username]" is missing from JSON.');
        assert(json.containsKey(r'needs_password'), 'Required key "MeSignIn[needs_password]" is missing from JSON.');
        assert(json[r'needs_password'] != null, 'Required key "MeSignIn[needs_password]" has a null value in JSON.');
        assert(json.containsKey(r'passkeys'), 'Required key "MeSignIn[passkeys]" is missing from JSON.');
        assert(json[r'passkeys'] != null, 'Required key "MeSignIn[passkeys]" has a null value in JSON.');
        return true;
      }());

      return MeSignIn(
        passwordSet: mapValueOfType<bool>(json, r'password_set')!,
        username: mapValueOfType<String>(json, r'username'),
        needsPassword: mapValueOfType<bool>(json, r'needs_password')!,
        passkeys: mapValueOfType<int>(json, r'passkeys')!,
      );
    }
    return null;
  }

  static List<MeSignIn> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MeSignIn>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MeSignIn.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MeSignIn> mapFromJson(dynamic json) {
    final map = <String, MeSignIn>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MeSignIn.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MeSignIn-objects as value to a dart map
  static Map<String, List<MeSignIn>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MeSignIn>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MeSignIn.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'password_set',
    'username',
    'needs_password',
    'passkeys',
  };
}

