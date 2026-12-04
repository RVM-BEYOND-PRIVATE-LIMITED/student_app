//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AttendanceBatch {
  /// Returns a new [AttendanceBatch] instance.
  AttendanceBatch({
    required this.batchId,
    required this.present,
    required this.marked,
    required this.percent,
    this.batchName,
    this.facultyName,
    this.courses = const [],
    this.startDate,
    this.endDate,
    this.startTime,
    this.endTime,
    this.days = const [],
    this.mode,
    this.room,
    this.branchName,
    this.joinedOn,
    this.toDate,
  });

  String batchId;

  /// Minimum value: 0
  int present;

  /// Minimum value: 0
  int marked;

  num? percent;

  String? batchName;

  String? facultyName;

  List<String> courses;

  DateTime? startDate;

  DateTime? endDate;

  /// HH:MM
  String? startTime;

  /// HH:MM
  String? endTime;

  List<AttendanceBatchDaysEnum> days;

  AttendanceBatchModeEnum? mode;

  String? room;

  String? branchName;

  DateTime? joinedOn;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  AttendanceSummary? toDate;

  @override
  bool operator ==(Object other) => identical(this, other) || other is AttendanceBatch &&
    other.batchId == batchId &&
    other.present == present &&
    other.marked == marked &&
    other.percent == percent &&
    other.batchName == batchName &&
    other.facultyName == facultyName &&
    _deepEquality.equals(other.courses, courses) &&
    other.startDate == startDate &&
    other.endDate == endDate &&
    other.startTime == startTime &&
    other.endTime == endTime &&
    _deepEquality.equals(other.days, days) &&
    other.mode == mode &&
    other.room == room &&
    other.branchName == branchName &&
    other.joinedOn == joinedOn &&
    other.toDate == toDate;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (batchId.hashCode) +
    (present.hashCode) +
    (marked.hashCode) +
    (percent == null ? 0 : percent!.hashCode) +
    (batchName == null ? 0 : batchName!.hashCode) +
    (facultyName == null ? 0 : facultyName!.hashCode) +
    (courses.hashCode) +
    (startDate == null ? 0 : startDate!.hashCode) +
    (endDate == null ? 0 : endDate!.hashCode) +
    (startTime == null ? 0 : startTime!.hashCode) +
    (endTime == null ? 0 : endTime!.hashCode) +
    (days.hashCode) +
    (mode == null ? 0 : mode!.hashCode) +
    (room == null ? 0 : room!.hashCode) +
    (branchName == null ? 0 : branchName!.hashCode) +
    (joinedOn == null ? 0 : joinedOn!.hashCode) +
    (toDate == null ? 0 : toDate!.hashCode);

  @override
  String toString() => 'AttendanceBatch[batchId=$batchId, present=$present, marked=$marked, percent=$percent, batchName=$batchName, facultyName=$facultyName, courses=$courses, startDate=$startDate, endDate=$endDate, startTime=$startTime, endTime=$endTime, days=$days, mode=$mode, room=$room, branchName=$branchName, joinedOn=$joinedOn, toDate=$toDate]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'batch_id'] = this.batchId;
      json[r'present'] = this.present;
      json[r'marked'] = this.marked;
    if (this.percent != null) {
      json[r'percent'] = this.percent;
    } else {
      json[r'percent'] = null;
    }
    if (this.batchName != null) {
      json[r'batch_name'] = this.batchName;
    } else {
      json[r'batch_name'] = null;
    }
    if (this.facultyName != null) {
      json[r'faculty_name'] = this.facultyName;
    } else {
      json[r'faculty_name'] = null;
    }
      json[r'courses'] = this.courses;
    if (this.startDate != null) {
      json[r'start_date'] = _dateFormatter.format(this.startDate!);
    } else {
      json[r'start_date'] = null;
    }
    if (this.endDate != null) {
      json[r'end_date'] = _dateFormatter.format(this.endDate!);
    } else {
      json[r'end_date'] = null;
    }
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
      json[r'days'] = this.days;
    if (this.mode != null) {
      json[r'mode'] = this.mode;
    } else {
      json[r'mode'] = null;
    }
    if (this.room != null) {
      json[r'room'] = this.room;
    } else {
      json[r'room'] = null;
    }
    if (this.branchName != null) {
      json[r'branch_name'] = this.branchName;
    } else {
      json[r'branch_name'] = null;
    }
    if (this.joinedOn != null) {
      json[r'joined_on'] = _dateFormatter.format(this.joinedOn!);
    } else {
      json[r'joined_on'] = null;
    }
    if (this.toDate != null) {
      json[r'to_date'] = this.toDate;
    } else {
      json[r'to_date'] = null;
    }
    return json;
  }

  /// Returns a new [AttendanceBatch] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AttendanceBatch? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'batch_id'), 'Required key "AttendanceBatch[batch_id]" is missing from JSON.');
        assert(json[r'batch_id'] != null, 'Required key "AttendanceBatch[batch_id]" has a null value in JSON.');
        assert(json.containsKey(r'present'), 'Required key "AttendanceBatch[present]" is missing from JSON.');
        assert(json[r'present'] != null, 'Required key "AttendanceBatch[present]" has a null value in JSON.');
        assert(json.containsKey(r'marked'), 'Required key "AttendanceBatch[marked]" is missing from JSON.');
        assert(json[r'marked'] != null, 'Required key "AttendanceBatch[marked]" has a null value in JSON.');
        assert(json.containsKey(r'percent'), 'Required key "AttendanceBatch[percent]" is missing from JSON.');
        return true;
      }());

      return AttendanceBatch(
        batchId: mapValueOfType<String>(json, r'batch_id')!,
        present: mapValueOfType<int>(json, r'present')!,
        marked: mapValueOfType<int>(json, r'marked')!,
        percent: json[r'percent'] == null
            ? null
            : num.parse('${json[r'percent']}'),
        batchName: mapValueOfType<String>(json, r'batch_name'),
        facultyName: mapValueOfType<String>(json, r'faculty_name'),
        courses: json[r'courses'] is Iterable
            ? (json[r'courses'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        startDate: mapDateTime(json, r'start_date', r''),
        endDate: mapDateTime(json, r'end_date', r''),
        startTime: mapValueOfType<String>(json, r'start_time'),
        endTime: mapValueOfType<String>(json, r'end_time'),
        days: AttendanceBatchDaysEnum.listFromJson(json[r'days']),
        mode: AttendanceBatchModeEnum.fromJson(json[r'mode']),
        room: mapValueOfType<String>(json, r'room'),
        branchName: mapValueOfType<String>(json, r'branch_name'),
        joinedOn: mapDateTime(json, r'joined_on', r''),
        toDate: AttendanceSummary.fromJson(json[r'to_date']),
      );
    }
    return null;
  }

  static List<AttendanceBatch> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AttendanceBatch>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AttendanceBatch.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AttendanceBatch> mapFromJson(dynamic json) {
    final map = <String, AttendanceBatch>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AttendanceBatch.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AttendanceBatch-objects as value to a dart map
  static Map<String, List<AttendanceBatch>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<AttendanceBatch>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AttendanceBatch.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'batch_id',
    'present',
    'marked',
    'percent',
  };
}


enum AttendanceBatchDaysEnum {
  mon._(r'mon'),
  tue._(r'tue'),
  wed._(r'wed'),
  thu._(r'thu'),
  fri._(r'fri'),
  sat._(r'sat'),
  sun._(r'sun'),
  ;

  /// Instantiate a new enum with the provided value.
  const AttendanceBatchDaysEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [AttendanceBatchDaysEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static AttendanceBatchDaysEnum? fromJson(dynamic value) => AttendanceBatchDaysEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [AttendanceBatchDaysEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<AttendanceBatchDaysEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AttendanceBatchDaysEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AttendanceBatchDaysEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [AttendanceBatchDaysEnum] to String,
/// and [decode] dynamic data back to [AttendanceBatchDaysEnum].
class AttendanceBatchDaysEnumTypeTransformer {
  factory AttendanceBatchDaysEnumTypeTransformer() => _instance ??= const AttendanceBatchDaysEnumTypeTransformer._();

  const AttendanceBatchDaysEnumTypeTransformer._();

  String encode(AttendanceBatchDaysEnum data) => data._value;

  /// Returns the instance of [AttendanceBatchDaysEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  AttendanceBatchDaysEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is AttendanceBatchDaysEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'mon': return AttendanceBatchDaysEnum.mon;
        case r'tue': return AttendanceBatchDaysEnum.tue;
        case r'wed': return AttendanceBatchDaysEnum.wed;
        case r'thu': return AttendanceBatchDaysEnum.thu;
        case r'fri': return AttendanceBatchDaysEnum.fri;
        case r'sat': return AttendanceBatchDaysEnum.sat;
        case r'sun': return AttendanceBatchDaysEnum.sun;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static AttendanceBatchDaysEnumTypeTransformer? _instance;
}



enum AttendanceBatchModeEnum {
  offline._(r'offline'),
  online._(r'online'),
  hybrid._(r'hybrid'),
  ;

  /// Instantiate a new enum with the provided value.
  const AttendanceBatchModeEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [AttendanceBatchModeEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static AttendanceBatchModeEnum? fromJson(dynamic value) => AttendanceBatchModeEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [AttendanceBatchModeEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<AttendanceBatchModeEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AttendanceBatchModeEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AttendanceBatchModeEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [AttendanceBatchModeEnum] to String,
/// and [decode] dynamic data back to [AttendanceBatchModeEnum].
class AttendanceBatchModeEnumTypeTransformer {
  factory AttendanceBatchModeEnumTypeTransformer() => _instance ??= const AttendanceBatchModeEnumTypeTransformer._();

  const AttendanceBatchModeEnumTypeTransformer._();

  String encode(AttendanceBatchModeEnum data) => data._value;

  /// Returns the instance of [AttendanceBatchModeEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  AttendanceBatchModeEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is AttendanceBatchModeEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'offline': return AttendanceBatchModeEnum.offline;
        case r'online': return AttendanceBatchModeEnum.online;
        case r'hybrid': return AttendanceBatchModeEnum.hybrid;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static AttendanceBatchModeEnumTypeTransformer? _instance;
}


