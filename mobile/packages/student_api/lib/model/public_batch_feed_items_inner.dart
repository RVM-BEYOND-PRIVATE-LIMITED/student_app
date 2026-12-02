//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PublicBatchFeedItemsInner {
  /// Returns a new [PublicBatchFeedItemsInner] instance.
  PublicBatchFeedItemsInner({
    required this.batchId,
    required this.projected,
    this.label,
    required this.family,
    required this.familyName,
    required this.centreId,
    required this.centre,
    required this.startDate,
    this.joiningCloses,
    this.days = const [],
    required this.startTime,
    required this.endTime,
    required this.mode,
    this.createdAt,
    this.isNew,
    this.full,
    this.filling,
    this.seatsLeft,
  });

  /// null for a regular timing.
  String? batchId;

  /// true = a regular timing of the centre for a week with no batch yet (Regular timing).
  bool projected;

  /// Regular timing (projected rows only).
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? label;

  String family;

  String familyName;

  int centreId;

  String? centre;

  DateTime startDate;

  /// The last day to join: the start date plus 3 days (real batches only).
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  DateTime? joiningCloses;

  /// 0 = Sunday.
  List<int> days;

  String? startTime;

  String? endTime;

  PublicBatchFeedItemsInnerModeEnum mode;

  DateTime? createdAt;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? isNew;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? full;

  /// At least half the seats taken (setting).
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? filling;

  /// Only at 3 or fewer free seats (setting).
  ///
  /// Minimum value: 1
  int? seatsLeft;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PublicBatchFeedItemsInner &&
    other.batchId == batchId &&
    other.projected == projected &&
    other.label == label &&
    other.family == family &&
    other.familyName == familyName &&
    other.centreId == centreId &&
    other.centre == centre &&
    other.startDate == startDate &&
    other.joiningCloses == joiningCloses &&
    _deepEquality.equals(other.days, days) &&
    other.startTime == startTime &&
    other.endTime == endTime &&
    other.mode == mode &&
    other.createdAt == createdAt &&
    other.isNew == isNew &&
    other.full == full &&
    other.filling == filling &&
    other.seatsLeft == seatsLeft;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (batchId == null ? 0 : batchId!.hashCode) +
    (projected.hashCode) +
    (label == null ? 0 : label!.hashCode) +
    (family.hashCode) +
    (familyName.hashCode) +
    (centreId.hashCode) +
    (centre == null ? 0 : centre!.hashCode) +
    (startDate.hashCode) +
    (joiningCloses == null ? 0 : joiningCloses!.hashCode) +
    (days.hashCode) +
    (startTime == null ? 0 : startTime!.hashCode) +
    (endTime == null ? 0 : endTime!.hashCode) +
    (mode.hashCode) +
    (createdAt == null ? 0 : createdAt!.hashCode) +
    (isNew == null ? 0 : isNew!.hashCode) +
    (full == null ? 0 : full!.hashCode) +
    (filling == null ? 0 : filling!.hashCode) +
    (seatsLeft == null ? 0 : seatsLeft!.hashCode);

  @override
  String toString() => 'PublicBatchFeedItemsInner[batchId=$batchId, projected=$projected, label=$label, family=$family, familyName=$familyName, centreId=$centreId, centre=$centre, startDate=$startDate, joiningCloses=$joiningCloses, days=$days, startTime=$startTime, endTime=$endTime, mode=$mode, createdAt=$createdAt, isNew=$isNew, full=$full, filling=$filling, seatsLeft=$seatsLeft]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.batchId != null) {
      json[r'batch_id'] = this.batchId;
    } else {
      json[r'batch_id'] = null;
    }
      json[r'projected'] = this.projected;
    if (this.label != null) {
      json[r'label'] = this.label;
    } else {
      json[r'label'] = null;
    }
      json[r'family'] = this.family;
      json[r'family_name'] = this.familyName;
      json[r'centre_id'] = this.centreId;
    if (this.centre != null) {
      json[r'centre'] = this.centre;
    } else {
      json[r'centre'] = null;
    }
      json[r'start_date'] = _dateFormatter.format(this.startDate);
    if (this.joiningCloses != null) {
      json[r'joining_closes'] = _dateFormatter.format(this.joiningCloses!);
    } else {
      json[r'joining_closes'] = null;
    }
      json[r'days'] = this.days;
    if (this.startTime != null) {
      json[r'start_time'] = this.startTime;
    } else {
      json[r'start_time'] = null;
    }
    if (this.endTime != null) {
      json[r'end_time'] = this.endTime;
    } else {
      json[r'end_time'] = null;
    }
      json[r'mode'] = this.mode;
    if (this.createdAt != null) {
      json[r'created_at'] = this.createdAt!.toUtc().toIso8601String();
    } else {
      json[r'created_at'] = null;
    }
    if (this.isNew != null) {
      json[r'is_new'] = this.isNew;
    } else {
      json[r'is_new'] = null;
    }
    if (this.full != null) {
      json[r'full'] = this.full;
    } else {
      json[r'full'] = null;
    }
    if (this.filling != null) {
      json[r'filling'] = this.filling;
    } else {
      json[r'filling'] = null;
    }
    if (this.seatsLeft != null) {
      json[r'seats_left'] = this.seatsLeft;
    } else {
      json[r'seats_left'] = null;
    }
    return json;
  }

  /// Returns a new [PublicBatchFeedItemsInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PublicBatchFeedItemsInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'batch_id'), 'Required key "PublicBatchFeedItemsInner[batch_id]" is missing from JSON.');
        assert(json.containsKey(r'projected'), 'Required key "PublicBatchFeedItemsInner[projected]" is missing from JSON.');
        assert(json[r'projected'] != null, 'Required key "PublicBatchFeedItemsInner[projected]" has a null value in JSON.');
        assert(json.containsKey(r'family'), 'Required key "PublicBatchFeedItemsInner[family]" is missing from JSON.');
        assert(json[r'family'] != null, 'Required key "PublicBatchFeedItemsInner[family]" has a null value in JSON.');
        assert(json.containsKey(r'family_name'), 'Required key "PublicBatchFeedItemsInner[family_name]" is missing from JSON.');
        assert(json[r'family_name'] != null, 'Required key "PublicBatchFeedItemsInner[family_name]" has a null value in JSON.');
        assert(json.containsKey(r'centre_id'), 'Required key "PublicBatchFeedItemsInner[centre_id]" is missing from JSON.');
        assert(json[r'centre_id'] != null, 'Required key "PublicBatchFeedItemsInner[centre_id]" has a null value in JSON.');
        assert(json.containsKey(r'centre'), 'Required key "PublicBatchFeedItemsInner[centre]" is missing from JSON.');
        assert(json.containsKey(r'start_date'), 'Required key "PublicBatchFeedItemsInner[start_date]" is missing from JSON.');
        assert(json[r'start_date'] != null, 'Required key "PublicBatchFeedItemsInner[start_date]" has a null value in JSON.');
        assert(json.containsKey(r'days'), 'Required key "PublicBatchFeedItemsInner[days]" is missing from JSON.');
        assert(json[r'days'] != null, 'Required key "PublicBatchFeedItemsInner[days]" has a null value in JSON.');
        assert(json.containsKey(r'start_time'), 'Required key "PublicBatchFeedItemsInner[start_time]" is missing from JSON.');
        assert(json.containsKey(r'end_time'), 'Required key "PublicBatchFeedItemsInner[end_time]" is missing from JSON.');
        assert(json.containsKey(r'mode'), 'Required key "PublicBatchFeedItemsInner[mode]" is missing from JSON.');
        assert(json[r'mode'] != null, 'Required key "PublicBatchFeedItemsInner[mode]" has a null value in JSON.');
        return true;
      }());

      return PublicBatchFeedItemsInner(
        batchId: mapValueOfType<String>(json, r'batch_id'),
        projected: mapValueOfType<bool>(json, r'projected')!,
        label: mapValueOfType<String>(json, r'label'),
        family: mapValueOfType<String>(json, r'family')!,
        familyName: mapValueOfType<String>(json, r'family_name')!,
        centreId: mapValueOfType<int>(json, r'centre_id')!,
        centre: mapValueOfType<String>(json, r'centre'),
        startDate: mapDateTime(json, r'start_date', r'')!,
        joiningCloses: mapDateTime(json, r'joining_closes', r''),
        days: json[r'days'] is Iterable
            ? (json[r'days'] as Iterable).cast<int>().toList(growable: false)
            : const [],
        startTime: mapValueOfType<String>(json, r'start_time'),
        endTime: mapValueOfType<String>(json, r'end_time'),
        mode: PublicBatchFeedItemsInnerModeEnum.fromJson(json[r'mode'])!,
        createdAt: mapDateTime(json, r'created_at', r''),
        isNew: mapValueOfType<bool>(json, r'is_new'),
        full: mapValueOfType<bool>(json, r'full'),
        filling: mapValueOfType<bool>(json, r'filling'),
        seatsLeft: mapValueOfType<int>(json, r'seats_left'),
      );
    }
    return null;
  }

  static List<PublicBatchFeedItemsInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PublicBatchFeedItemsInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PublicBatchFeedItemsInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PublicBatchFeedItemsInner> mapFromJson(dynamic json) {
    final map = <String, PublicBatchFeedItemsInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PublicBatchFeedItemsInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PublicBatchFeedItemsInner-objects as value to a dart map
  static Map<String, List<PublicBatchFeedItemsInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PublicBatchFeedItemsInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PublicBatchFeedItemsInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'batch_id',
    'projected',
    'family',
    'family_name',
    'centre_id',
    'centre',
    'start_date',
    'days',
    'start_time',
    'end_time',
    'mode',
  };
}


enum PublicBatchFeedItemsInnerModeEnum {
  offline._(r'offline'),
  hybrid._(r'hybrid'),
  ;

  /// Instantiate a new enum with the provided value.
  const PublicBatchFeedItemsInnerModeEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [PublicBatchFeedItemsInnerModeEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static PublicBatchFeedItemsInnerModeEnum? fromJson(dynamic value) => PublicBatchFeedItemsInnerModeEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [PublicBatchFeedItemsInnerModeEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<PublicBatchFeedItemsInnerModeEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PublicBatchFeedItemsInnerModeEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PublicBatchFeedItemsInnerModeEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [PublicBatchFeedItemsInnerModeEnum] to String,
/// and [decode] dynamic data back to [PublicBatchFeedItemsInnerModeEnum].
class PublicBatchFeedItemsInnerModeEnumTypeTransformer {
  factory PublicBatchFeedItemsInnerModeEnumTypeTransformer() => _instance ??= const PublicBatchFeedItemsInnerModeEnumTypeTransformer._();

  const PublicBatchFeedItemsInnerModeEnumTypeTransformer._();

  String encode(PublicBatchFeedItemsInnerModeEnum data) => data._value;

  /// Returns the instance of [PublicBatchFeedItemsInnerModeEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  PublicBatchFeedItemsInnerModeEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is PublicBatchFeedItemsInnerModeEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'offline': return PublicBatchFeedItemsInnerModeEnum.offline;
        case r'hybrid': return PublicBatchFeedItemsInnerModeEnum.hybrid;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static PublicBatchFeedItemsInnerModeEnumTypeTransformer? _instance;
}


