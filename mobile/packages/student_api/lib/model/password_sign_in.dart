//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PasswordSignIn {
  /// Returns a new [PasswordSignIn] instance.
  PasswordSignIn({
    required this.login,
    required this.password,
    required this.device,
  });

  /// The phone number (ten digits; +91 or a leading 0 is fine) or the username.
  String login;

  String password;

  /// As for a code. On Android, `integrity_token` is Play Integrity's token for nonce sign_in:<this request's Idempotency-Key>:<install_id> (the same nonceFor as a code sign-in, with the key in place of the challenge id). 
  Device device;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PasswordSignIn &&
    other.login == login &&
    other.password == password &&
    other.device == device;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (login.hashCode) +
    (password.hashCode) +
    (device.hashCode);

  @override
  String toString() => 'PasswordSignIn[login=$login, password=$password, device=$device]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'login'] = this.login;
      json[r'password'] = this.password;
      json[r'device'] = this.device;
    return json;
  }

  /// Returns a new [PasswordSignIn] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PasswordSignIn? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'login'), 'Required key "PasswordSignIn[login]" is missing from JSON.');
        assert(json[r'login'] != null, 'Required key "PasswordSignIn[login]" has a null value in JSON.');
        assert(json.containsKey(r'password'), 'Required key "PasswordSignIn[password]" is missing from JSON.');
        assert(json[r'password'] != null, 'Required key "PasswordSignIn[password]" has a null value in JSON.');
        assert(json.containsKey(r'device'), 'Required key "PasswordSignIn[device]" is missing from JSON.');
        assert(json[r'device'] != null, 'Required key "PasswordSignIn[device]" has a null value in JSON.');
        return true;
      }());

      return PasswordSignIn(
        login: mapValueOfType<String>(json, r'login')!,
        password: mapValueOfType<String>(json, r'password')!,
        device: Device.fromJson(json[r'device'])!,
      );
    }
    return null;
  }

  static List<PasswordSignIn> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PasswordSignIn>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PasswordSignIn.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PasswordSignIn> mapFromJson(dynamic json) {
    final map = <String, PasswordSignIn>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PasswordSignIn.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PasswordSignIn-objects as value to a dart map
  static Map<String, List<PasswordSignIn>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PasswordSignIn>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PasswordSignIn.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'login',
    'password',
    'device',
  };
}

