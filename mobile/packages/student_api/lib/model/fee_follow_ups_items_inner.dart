//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class FeeFollowUpsItemsInner {
  /// Returns a new [FeeFollowUpsItemsInner] instance.
  FeeFollowUpsItemsInner({
    required this.date,
    required this.channel,
    required this.outcome,
  });

  DateTime date;

  FeeFollowUpsItemsInnerChannelEnum channel;

  FeeFollowUpsItemsInnerOutcomeEnum outcome;

  @override
  bool operator ==(Object other) => identical(this, other) || other is FeeFollowUpsItemsInner &&
    other.date == date &&
    other.channel == channel &&
    other.outcome == outcome;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (date.hashCode) +
    (channel.hashCode) +
    (outcome.hashCode);

  @override
  String toString() => 'FeeFollowUpsItemsInner[date=$date, channel=$channel, outcome=$outcome]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'date'] = _dateFormatter.format(this.date);
      json[r'channel'] = this.channel;
      json[r'outcome'] = this.outcome;
    return json;
  }

  /// Returns a new [FeeFollowUpsItemsInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static FeeFollowUpsItemsInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'date'), 'Required key "FeeFollowUpsItemsInner[date]" is missing from JSON.');
        assert(json[r'date'] != null, 'Required key "FeeFollowUpsItemsInner[date]" has a null value in JSON.');
        assert(json.containsKey(r'channel'), 'Required key "FeeFollowUpsItemsInner[channel]" is missing from JSON.');
        assert(json[r'channel'] != null, 'Required key "FeeFollowUpsItemsInner[channel]" has a null value in JSON.');
        assert(json.containsKey(r'outcome'), 'Required key "FeeFollowUpsItemsInner[outcome]" is missing from JSON.');
        assert(json[r'outcome'] != null, 'Required key "FeeFollowUpsItemsInner[outcome]" has a null value in JSON.');
        return true;
      }());

      return FeeFollowUpsItemsInner(
        date: mapDateTime(json, r'date', r'')!,
        channel: FeeFollowUpsItemsInnerChannelEnum.fromJson(json[r'channel'])!,
        outcome: FeeFollowUpsItemsInnerOutcomeEnum.fromJson(json[r'outcome'])!,
      );
    }
    return null;
  }

  static List<FeeFollowUpsItemsInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <FeeFollowUpsItemsInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FeeFollowUpsItemsInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, FeeFollowUpsItemsInner> mapFromJson(dynamic json) {
    final map = <String, FeeFollowUpsItemsInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = FeeFollowUpsItemsInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of FeeFollowUpsItemsInner-objects as value to a dart map
  static Map<String, List<FeeFollowUpsItemsInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<FeeFollowUpsItemsInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = FeeFollowUpsItemsInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'date',
    'channel',
    'outcome',
  };
}


enum FeeFollowUpsItemsInnerChannelEnum {
  call._(r'call'),
  whatsapp._(r'whatsapp'),
  message._(r'message'),
  visit._(r'visit'),
  ;

  /// Instantiate a new enum with the provided value.
  const FeeFollowUpsItemsInnerChannelEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [FeeFollowUpsItemsInnerChannelEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static FeeFollowUpsItemsInnerChannelEnum? fromJson(dynamic value) => FeeFollowUpsItemsInnerChannelEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [FeeFollowUpsItemsInnerChannelEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<FeeFollowUpsItemsInnerChannelEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <FeeFollowUpsItemsInnerChannelEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FeeFollowUpsItemsInnerChannelEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [FeeFollowUpsItemsInnerChannelEnum] to String,
/// and [decode] dynamic data back to [FeeFollowUpsItemsInnerChannelEnum].
class FeeFollowUpsItemsInnerChannelEnumTypeTransformer {
  factory FeeFollowUpsItemsInnerChannelEnumTypeTransformer() => _instance ??= const FeeFollowUpsItemsInnerChannelEnumTypeTransformer._();

  const FeeFollowUpsItemsInnerChannelEnumTypeTransformer._();

  String encode(FeeFollowUpsItemsInnerChannelEnum data) => data._value;

  /// Returns the instance of [FeeFollowUpsItemsInnerChannelEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  FeeFollowUpsItemsInnerChannelEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is FeeFollowUpsItemsInnerChannelEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'call': return FeeFollowUpsItemsInnerChannelEnum.call;
        case r'whatsapp': return FeeFollowUpsItemsInnerChannelEnum.whatsapp;
        case r'message': return FeeFollowUpsItemsInnerChannelEnum.message;
        case r'visit': return FeeFollowUpsItemsInnerChannelEnum.visit;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static FeeFollowUpsItemsInnerChannelEnumTypeTransformer? _instance;
}



enum FeeFollowUpsItemsInnerOutcomeEnum {
  answered._(r'answered'),
  notAnswered._(r'not_answered'),
  called._(r'called'),
  ;

  /// Instantiate a new enum with the provided value.
  const FeeFollowUpsItemsInnerOutcomeEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [FeeFollowUpsItemsInnerOutcomeEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static FeeFollowUpsItemsInnerOutcomeEnum? fromJson(dynamic value) => FeeFollowUpsItemsInnerOutcomeEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [FeeFollowUpsItemsInnerOutcomeEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<FeeFollowUpsItemsInnerOutcomeEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <FeeFollowUpsItemsInnerOutcomeEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FeeFollowUpsItemsInnerOutcomeEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [FeeFollowUpsItemsInnerOutcomeEnum] to String,
/// and [decode] dynamic data back to [FeeFollowUpsItemsInnerOutcomeEnum].
class FeeFollowUpsItemsInnerOutcomeEnumTypeTransformer {
  factory FeeFollowUpsItemsInnerOutcomeEnumTypeTransformer() => _instance ??= const FeeFollowUpsItemsInnerOutcomeEnumTypeTransformer._();

  const FeeFollowUpsItemsInnerOutcomeEnumTypeTransformer._();

  String encode(FeeFollowUpsItemsInnerOutcomeEnum data) => data._value;

  /// Returns the instance of [FeeFollowUpsItemsInnerOutcomeEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  FeeFollowUpsItemsInnerOutcomeEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is FeeFollowUpsItemsInnerOutcomeEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'answered': return FeeFollowUpsItemsInnerOutcomeEnum.answered;
        case r'not_answered': return FeeFollowUpsItemsInnerOutcomeEnum.notAnswered;
        case r'called': return FeeFollowUpsItemsInnerOutcomeEnum.called;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static FeeFollowUpsItemsInnerOutcomeEnumTypeTransformer? _instance;
}


