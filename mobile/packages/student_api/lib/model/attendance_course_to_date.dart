//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AttendanceCourseToDate {
  /// Returns a new [AttendanceCourseToDate] instance.
  AttendanceCourseToDate({
    required this.from,
    required this.to,
    required this.present,
    required this.marked,
    required this.percent,
  });

  DateTime from;

  DateTime to;

  /// Minimum value: 0
  int present;

  /// Minimum value: 0
  int marked;

  num? percent;

  @override
  bool operator ==(Object other) => identical(this, other) || other is AttendanceCourseToDate &&
    other.from == from &&
    other.to == to &&
    other.present == present &&
    other.marked == marked &&
    other.percent == percent;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (from.hashCode) +
    (to.hashCode) +
    (present.hashCode) +
    (marked.hashCode) +
    (percent == null ? 0 : percent!.hashCode);

  @override
  String toString() => 'AttendanceCourseToDate[from=$from, to=$to, present=$present, marked=$marked, percent=$percent]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'from'] = _dateFormatter.format(this.from);
      json[r'to'] = _dateFormatter.format(this.to);
      json[r'present'] = this.present;
      json[r'marked'] = this.marked;
    if (this.percent != null) {
      json[r'percent'] = this.percent;
    } else {
      json[r'percent'] = null;
    }
    return json;
  }

  /// Returns a new [AttendanceCourseToDate] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AttendanceCourseToDate? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'from'), 'Required key "AttendanceCourseToDate[from]" is missing from JSON.');
        assert(json[r'from'] != null, 'Required key "AttendanceCourseToDate[from]" has a null value in JSON.');
        assert(json.containsKey(r'to'), 'Required key "AttendanceCourseToDate[to]" is missing from JSON.');
        assert(json[r'to'] != null, 'Required key "AttendanceCourseToDate[to]" has a null value in JSON.');
        assert(json.containsKey(r'present'), 'Required key "AttendanceCourseToDate[present]" is missing from JSON.');
        assert(json[r'present'] != null, 'Required key "AttendanceCourseToDate[present]" has a null value in JSON.');
        assert(json.containsKey(r'marked'), 'Required key "AttendanceCourseToDate[marked]" is missing from JSON.');
        assert(json[r'marked'] != null, 'Required key "AttendanceCourseToDate[marked]" has a null value in JSON.');
        assert(json.containsKey(r'percent'), 'Required key "AttendanceCourseToDate[percent]" is missing from JSON.');
        return true;
      }());

      return AttendanceCourseToDate(
        from: mapDateTime(json, r'from', r'')!,
        to: mapDateTime(json, r'to', r'')!,
        present: mapValueOfType<int>(json, r'present')!,
        marked: mapValueOfType<int>(json, r'marked')!,
        percent: json[r'percent'] == null
            ? null
            : num.parse('${json[r'percent']}'),
      );
    }
    return null;
  }

  static List<AttendanceCourseToDate> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AttendanceCourseToDate>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AttendanceCourseToDate.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AttendanceCourseToDate> mapFromJson(dynamic json) {
    final map = <String, AttendanceCourseToDate>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AttendanceCourseToDate.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AttendanceCourseToDate-objects as value to a dart map
  static Map<String, List<AttendanceCourseToDate>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<AttendanceCourseToDate>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AttendanceCourseToDate.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'from',
    'to',
    'present',
    'marked',
    'percent',
  };
}

