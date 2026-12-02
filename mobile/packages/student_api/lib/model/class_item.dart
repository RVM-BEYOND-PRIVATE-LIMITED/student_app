//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ClassItem {
  /// Returns a new [ClassItem] instance.
  ClassItem({
    required this.date,
    required this.batchId,
    required this.startTime,
    required this.endTime,
    required this.facultyName,
    this.courses = const [],
    required this.batchName,
    required this.mode,
    required this.canJoin,
    required this.joinReason,
    required this.joinLink,
    required this.startsInMin,
  });

  DateTime date;

  String batchId;

  String? startTime;

  String? endTime;

  String? facultyName;

  List<String> courses;

  String? batchName;

  /// 0.42.0.
  ClassItemModeEnum mode;

  /// 0.42.0. True only for an online or hybrid class whose Meet link may be used now.
  bool canJoin;

  ClassItemJoinReasonEnum? joinReason;

  /// The Meet link, null unless can_join.
  String? joinLink;

  /// Minutes from now to the start; 0 once it has started.
  ///
  /// Minimum value: 0
  int? startsInMin;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ClassItem &&
    other.date == date &&
    other.batchId == batchId &&
    other.startTime == startTime &&
    other.endTime == endTime &&
    other.facultyName == facultyName &&
    _deepEquality.equals(other.courses, courses) &&
    other.batchName == batchName &&
    other.mode == mode &&
    other.canJoin == canJoin &&
    other.joinReason == joinReason &&
    other.joinLink == joinLink &&
    other.startsInMin == startsInMin;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (date.hashCode) +
    (batchId.hashCode) +
    (startTime == null ? 0 : startTime!.hashCode) +
    (endTime == null ? 0 : endTime!.hashCode) +
    (facultyName == null ? 0 : facultyName!.hashCode) +
    (courses.hashCode) +
    (batchName == null ? 0 : batchName!.hashCode) +
    (mode.hashCode) +
    (canJoin.hashCode) +
    (joinReason == null ? 0 : joinReason!.hashCode) +
    (joinLink == null ? 0 : joinLink!.hashCode) +
    (startsInMin == null ? 0 : startsInMin!.hashCode);

  @override
  String toString() => 'ClassItem[date=$date, batchId=$batchId, startTime=$startTime, endTime=$endTime, facultyName=$facultyName, courses=$courses, batchName=$batchName, mode=$mode, canJoin=$canJoin, joinReason=$joinReason, joinLink=$joinLink, startsInMin=$startsInMin]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'date'] = _dateFormatter.format(this.date);
      json[r'batch_id'] = this.batchId;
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
    if (this.facultyName != null) {
      json[r'faculty_name'] = this.facultyName;
    } else {
      json[r'faculty_name'] = null;
    }
      json[r'courses'] = this.courses;
    if (this.batchName != null) {
      json[r'batch_name'] = this.batchName;
    } else {
      json[r'batch_name'] = null;
    }
      json[r'mode'] = this.mode;
      json[r'can_join'] = this.canJoin;
    if (this.joinReason != null) {
      json[r'join_reason'] = this.joinReason;
    } else {
      json[r'join_reason'] = null;
    }
    if (this.joinLink != null) {
      json[r'join_link'] = this.joinLink;
    } else {
      json[r'join_link'] = null;
    }
    if (this.startsInMin != null) {
      json[r'starts_in_min'] = this.startsInMin;
    } else {
      json[r'starts_in_min'] = null;
    }
    return json;
  }

  /// Returns a new [ClassItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ClassItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'date'), 'Required key "ClassItem[date]" is missing from JSON.');
        assert(json[r'date'] != null, 'Required key "ClassItem[date]" has a null value in JSON.');
        assert(json.containsKey(r'batch_id'), 'Required key "ClassItem[batch_id]" is missing from JSON.');
        assert(json[r'batch_id'] != null, 'Required key "ClassItem[batch_id]" has a null value in JSON.');
        assert(json.containsKey(r'start_time'), 'Required key "ClassItem[start_time]" is missing from JSON.');
        assert(json.containsKey(r'end_time'), 'Required key "ClassItem[end_time]" is missing from JSON.');
        assert(json.containsKey(r'faculty_name'), 'Required key "ClassItem[faculty_name]" is missing from JSON.');
        assert(json.containsKey(r'courses'), 'Required key "ClassItem[courses]" is missing from JSON.');
        assert(json[r'courses'] != null, 'Required key "ClassItem[courses]" has a null value in JSON.');
        assert(json.containsKey(r'batch_name'), 'Required key "ClassItem[batch_name]" is missing from JSON.');
        assert(json.containsKey(r'mode'), 'Required key "ClassItem[mode]" is missing from JSON.');
        assert(json[r'mode'] != null, 'Required key "ClassItem[mode]" has a null value in JSON.');
        assert(json.containsKey(r'can_join'), 'Required key "ClassItem[can_join]" is missing from JSON.');
        assert(json[r'can_join'] != null, 'Required key "ClassItem[can_join]" has a null value in JSON.');
        assert(json.containsKey(r'join_reason'), 'Required key "ClassItem[join_reason]" is missing from JSON.');
        assert(json.containsKey(r'join_link'), 'Required key "ClassItem[join_link]" is missing from JSON.');
        assert(json.containsKey(r'starts_in_min'), 'Required key "ClassItem[starts_in_min]" is missing from JSON.');
        return true;
      }());

      return ClassItem(
        date: mapDateTime(json, r'date', r'')!,
        batchId: mapValueOfType<String>(json, r'batch_id')!,
        startTime: mapValueOfType<String>(json, r'start_time'),
        endTime: mapValueOfType<String>(json, r'end_time'),
        facultyName: mapValueOfType<String>(json, r'faculty_name'),
        courses: json[r'courses'] is Iterable
            ? (json[r'courses'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        batchName: mapValueOfType<String>(json, r'batch_name'),
        mode: ClassItemModeEnum.fromJson(json[r'mode'])!,
        canJoin: mapValueOfType<bool>(json, r'can_join')!,
        joinReason: ClassItemJoinReasonEnum.fromJson(json[r'join_reason']),
        joinLink: mapValueOfType<String>(json, r'join_link'),
        startsInMin: mapValueOfType<int>(json, r'starts_in_min'),
      );
    }
    return null;
  }

  static List<ClassItem> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ClassItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ClassItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ClassItem> mapFromJson(dynamic json) {
    final map = <String, ClassItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ClassItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ClassItem-objects as value to a dart map
  static Map<String, List<ClassItem>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ClassItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ClassItem.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'date',
    'batch_id',
    'start_time',
    'end_time',
    'faculty_name',
    'courses',
    'batch_name',
    'mode',
    'can_join',
    'join_reason',
    'join_link',
    'starts_in_min',
  };
}

/// 0.42.0.
enum ClassItemModeEnum {
  offline._(r'offline'),
  online._(r'online'),
  hybrid._(r'hybrid'),
  ;

  /// Instantiate a new enum with the provided value.
  const ClassItemModeEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [ClassItemModeEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static ClassItemModeEnum? fromJson(dynamic value) => ClassItemModeEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [ClassItemModeEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<ClassItemModeEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ClassItemModeEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ClassItemModeEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [ClassItemModeEnum] to String,
/// and [decode] dynamic data back to [ClassItemModeEnum].
class ClassItemModeEnumTypeTransformer {
  factory ClassItemModeEnumTypeTransformer() => _instance ??= const ClassItemModeEnumTypeTransformer._();

  const ClassItemModeEnumTypeTransformer._();

  String encode(ClassItemModeEnum data) => data._value;

  /// Returns the instance of [ClassItemModeEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  ClassItemModeEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is ClassItemModeEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'offline': return ClassItemModeEnum.offline;
        case r'online': return ClassItemModeEnum.online;
        case r'hybrid': return ClassItemModeEnum.hybrid;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static ClassItemModeEnumTypeTransformer? _instance;
}



enum ClassItemJoinReasonEnum {
  feeHold._(r'fee_hold'),
  cancelled._(r'cancelled'),
  notReady._(r'not_ready'),
  ;

  /// Instantiate a new enum with the provided value.
  const ClassItemJoinReasonEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [ClassItemJoinReasonEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static ClassItemJoinReasonEnum? fromJson(dynamic value) => ClassItemJoinReasonEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [ClassItemJoinReasonEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<ClassItemJoinReasonEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ClassItemJoinReasonEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ClassItemJoinReasonEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [ClassItemJoinReasonEnum] to String,
/// and [decode] dynamic data back to [ClassItemJoinReasonEnum].
class ClassItemJoinReasonEnumTypeTransformer {
  factory ClassItemJoinReasonEnumTypeTransformer() => _instance ??= const ClassItemJoinReasonEnumTypeTransformer._();

  const ClassItemJoinReasonEnumTypeTransformer._();

  String encode(ClassItemJoinReasonEnum data) => data._value;

  /// Returns the instance of [ClassItemJoinReasonEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  ClassItemJoinReasonEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is ClassItemJoinReasonEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'fee_hold': return ClassItemJoinReasonEnum.feeHold;
        case r'cancelled': return ClassItemJoinReasonEnum.cancelled;
        case r'not_ready': return ClassItemJoinReasonEnum.notReady;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static ClassItemJoinReasonEnumTypeTransformer? _instance;
}


