//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PasskeyList {
  /// Returns a new [PasskeyList] instance.
  PasskeyList({
    required this.available,
    this.passkeys = const [],
  });

  /// Whether this server accepts passkeys from the web version.
  bool available;

  List<Passkey> passkeys;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PasskeyList &&
    other.available == available &&
    _deepEquality.equals(other.passkeys, passkeys);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (available.hashCode) +
    (passkeys.hashCode);

  @override
  String toString() => 'PasskeyList[available=$available, passkeys=$passkeys]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'available'] = this.available;
      json[r'passkeys'] = this.passkeys;
    return json;
  }

  /// Returns a new [PasskeyList] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PasskeyList? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'available'), 'Required key "PasskeyList[available]" is missing from JSON.');
        assert(json[r'available'] != null, 'Required key "PasskeyList[available]" has a null value in JSON.');
        assert(json.containsKey(r'passkeys'), 'Required key "PasskeyList[passkeys]" is missing from JSON.');
        assert(json[r'passkeys'] != null, 'Required key "PasskeyList[passkeys]" has a null value in JSON.');
        return true;
      }());

      return PasskeyList(
        available: mapValueOfType<bool>(json, r'available')!,
        passkeys: Passkey.listFromJson(json[r'passkeys']),
      );
    }
    return null;
  }

  static List<PasskeyList> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PasskeyList>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PasskeyList.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PasskeyList> mapFromJson(dynamic json) {
    final map = <String, PasskeyList>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PasskeyList.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PasskeyList-objects as value to a dart map
  static Map<String, List<PasskeyList>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PasskeyList>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PasskeyList.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'available',
    'passkeys',
  };
}

