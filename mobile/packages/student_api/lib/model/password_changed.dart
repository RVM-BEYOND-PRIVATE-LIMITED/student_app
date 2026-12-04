//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PasswordChanged {
  /// Returns a new [PasswordChanged] instance.
  PasswordChanged({
    required this.passwordSet,
    required this.changed,
    required this.otherSessionsEnded,
  });

  PasswordChangedPasswordSetEnum passwordSet;

  /// True when a password existed before.
  bool changed;

  /// Changing a password signs the account out of its other session (the app or the web version).
  ///
  /// Minimum value: 0
  int otherSessionsEnded;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PasswordChanged &&
    other.passwordSet == passwordSet &&
    other.changed == changed &&
    other.otherSessionsEnded == otherSessionsEnded;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (passwordSet.hashCode) +
    (changed.hashCode) +
    (otherSessionsEnded.hashCode);

  @override
  String toString() => 'PasswordChanged[passwordSet=$passwordSet, changed=$changed, otherSessionsEnded=$otherSessionsEnded]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'password_set'] = this.passwordSet;
      json[r'changed'] = this.changed;
      json[r'other_sessions_ended'] = this.otherSessionsEnded;
    return json;
  }

  /// Returns a new [PasswordChanged] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PasswordChanged? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'password_set'), 'Required key "PasswordChanged[password_set]" is missing from JSON.');
        assert(json[r'password_set'] != null, 'Required key "PasswordChanged[password_set]" has a null value in JSON.');
        assert(json.containsKey(r'changed'), 'Required key "PasswordChanged[changed]" is missing from JSON.');
        assert(json[r'changed'] != null, 'Required key "PasswordChanged[changed]" has a null value in JSON.');
        assert(json.containsKey(r'other_sessions_ended'), 'Required key "PasswordChanged[other_sessions_ended]" is missing from JSON.');
        assert(json[r'other_sessions_ended'] != null, 'Required key "PasswordChanged[other_sessions_ended]" has a null value in JSON.');
        return true;
      }());

      return PasswordChanged(
        passwordSet: PasswordChangedPasswordSetEnum.fromJson(json[r'password_set'])!,
        changed: mapValueOfType<bool>(json, r'changed')!,
        otherSessionsEnded: mapValueOfType<int>(json, r'other_sessions_ended')!,
      );
    }
    return null;
  }

  static List<PasswordChanged> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PasswordChanged>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PasswordChanged.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PasswordChanged> mapFromJson(dynamic json) {
    final map = <String, PasswordChanged>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PasswordChanged.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PasswordChanged-objects as value to a dart map
  static Map<String, List<PasswordChanged>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PasswordChanged>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PasswordChanged.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'password_set',
    'changed',
    'other_sessions_ended',
  };
}


enum PasswordChangedPasswordSetEnum {
  true_._('true'),
  ;

  /// Instantiate a new enum with the provided value.
  const PasswordChangedPasswordSetEnum._(this._value);

  /// The underlying value of this enum member.
  final bool _value;

  @override
  String toString() => _value.toString();

  /// Encodes this enum as a value suitable for JSON.
  bool toJson() => _value;

  /// Returns the instance of [PasswordChangedPasswordSetEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static PasswordChangedPasswordSetEnum? fromJson(dynamic value) => PasswordChangedPasswordSetEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [PasswordChangedPasswordSetEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<PasswordChangedPasswordSetEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PasswordChangedPasswordSetEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PasswordChangedPasswordSetEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [PasswordChangedPasswordSetEnum] to bool,
/// and [decode] dynamic data back to [PasswordChangedPasswordSetEnum].
class PasswordChangedPasswordSetEnumTypeTransformer {
  factory PasswordChangedPasswordSetEnumTypeTransformer() => _instance ??= const PasswordChangedPasswordSetEnumTypeTransformer._();

  const PasswordChangedPasswordSetEnumTypeTransformer._();

  bool encode(PasswordChangedPasswordSetEnum data) => data._value;

  /// Returns the instance of [PasswordChangedPasswordSetEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  PasswordChangedPasswordSetEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is PasswordChangedPasswordSetEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case 'true': return PasswordChangedPasswordSetEnum.true_;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static PasswordChangedPasswordSetEnumTypeTransformer? _instance;
}


