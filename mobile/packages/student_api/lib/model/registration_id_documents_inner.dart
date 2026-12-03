//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RegistrationIdDocumentsInner {
  /// Returns a new [RegistrationIdDocumentsInner] instance.
  RegistrationIdDocumentsInner({
    required this.side,
    required this.idType,
    required this.last4,
    required this.uploadedAt,
  });

  RegistrationIdDocumentsInnerSideEnum side;

  String idType;

  String last4;

  DateTime uploadedAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is RegistrationIdDocumentsInner &&
    other.side == side &&
    other.idType == idType &&
    other.last4 == last4 &&
    other.uploadedAt == uploadedAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (side.hashCode) +
    (idType.hashCode) +
    (last4.hashCode) +
    (uploadedAt.hashCode);

  @override
  String toString() => 'RegistrationIdDocumentsInner[side=$side, idType=$idType, last4=$last4, uploadedAt=$uploadedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'side'] = this.side;
      json[r'id_type'] = this.idType;
      json[r'last4'] = this.last4;
      json[r'uploaded_at'] = this.uploadedAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [RegistrationIdDocumentsInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RegistrationIdDocumentsInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'side'), 'Required key "RegistrationIdDocumentsInner[side]" is missing from JSON.');
        assert(json[r'side'] != null, 'Required key "RegistrationIdDocumentsInner[side]" has a null value in JSON.');
        assert(json.containsKey(r'id_type'), 'Required key "RegistrationIdDocumentsInner[id_type]" is missing from JSON.');
        assert(json[r'id_type'] != null, 'Required key "RegistrationIdDocumentsInner[id_type]" has a null value in JSON.');
        assert(json.containsKey(r'last4'), 'Required key "RegistrationIdDocumentsInner[last4]" is missing from JSON.');
        assert(json[r'last4'] != null, 'Required key "RegistrationIdDocumentsInner[last4]" has a null value in JSON.');
        assert(json.containsKey(r'uploaded_at'), 'Required key "RegistrationIdDocumentsInner[uploaded_at]" is missing from JSON.');
        assert(json[r'uploaded_at'] != null, 'Required key "RegistrationIdDocumentsInner[uploaded_at]" has a null value in JSON.');
        return true;
      }());

      return RegistrationIdDocumentsInner(
        side: RegistrationIdDocumentsInnerSideEnum.fromJson(json[r'side'])!,
        idType: mapValueOfType<String>(json, r'id_type')!,
        last4: mapValueOfType<String>(json, r'last4')!,
        uploadedAt: mapDateTime(json, r'uploaded_at', r'')!,
      );
    }
    return null;
  }

  static List<RegistrationIdDocumentsInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RegistrationIdDocumentsInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RegistrationIdDocumentsInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RegistrationIdDocumentsInner> mapFromJson(dynamic json) {
    final map = <String, RegistrationIdDocumentsInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RegistrationIdDocumentsInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RegistrationIdDocumentsInner-objects as value to a dart map
  static Map<String, List<RegistrationIdDocumentsInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<RegistrationIdDocumentsInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RegistrationIdDocumentsInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'side',
    'id_type',
    'last4',
    'uploaded_at',
  };
}


enum RegistrationIdDocumentsInnerSideEnum {
  front._(r'front'),
  back._(r'back'),
  ;

  /// Instantiate a new enum with the provided value.
  const RegistrationIdDocumentsInnerSideEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [RegistrationIdDocumentsInnerSideEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static RegistrationIdDocumentsInnerSideEnum? fromJson(dynamic value) => RegistrationIdDocumentsInnerSideEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [RegistrationIdDocumentsInnerSideEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<RegistrationIdDocumentsInnerSideEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RegistrationIdDocumentsInnerSideEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RegistrationIdDocumentsInnerSideEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [RegistrationIdDocumentsInnerSideEnum] to String,
/// and [decode] dynamic data back to [RegistrationIdDocumentsInnerSideEnum].
class RegistrationIdDocumentsInnerSideEnumTypeTransformer {
  factory RegistrationIdDocumentsInnerSideEnumTypeTransformer() => _instance ??= const RegistrationIdDocumentsInnerSideEnumTypeTransformer._();

  const RegistrationIdDocumentsInnerSideEnumTypeTransformer._();

  String encode(RegistrationIdDocumentsInnerSideEnum data) => data._value;

  /// Returns the instance of [RegistrationIdDocumentsInnerSideEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  RegistrationIdDocumentsInnerSideEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is RegistrationIdDocumentsInnerSideEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'front': return RegistrationIdDocumentsInnerSideEnum.front;
        case r'back': return RegistrationIdDocumentsInnerSideEnum.back;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static RegistrationIdDocumentsInnerSideEnumTypeTransformer? _instance;
}


