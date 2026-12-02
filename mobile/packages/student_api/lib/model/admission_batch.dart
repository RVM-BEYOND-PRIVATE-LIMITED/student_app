//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AdmissionBatch {
  /// Returns a new [AdmissionBatch] instance.
  AdmissionBatch({
    required this.id,
    required this.name,
    required this.startDate,
    required this.endDate,
  });

  String id;

  String name;

  DateTime? startDate;

  DateTime? endDate;

  @override
  bool operator ==(Object other) => identical(this, other) || other is AdmissionBatch &&
    other.id == id &&
    other.name == name &&
    other.startDate == startDate &&
    other.endDate == endDate;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (name.hashCode) +
    (startDate == null ? 0 : startDate!.hashCode) +
    (endDate == null ? 0 : endDate!.hashCode);

  @override
  String toString() => 'AdmissionBatch[id=$id, name=$name, startDate=$startDate, endDate=$endDate]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'name'] = this.name;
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
    return json;
  }

  /// Returns a new [AdmissionBatch] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AdmissionBatch? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "AdmissionBatch[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "AdmissionBatch[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "AdmissionBatch[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "AdmissionBatch[name]" has a null value in JSON.');
        assert(json.containsKey(r'start_date'), 'Required key "AdmissionBatch[start_date]" is missing from JSON.');
        assert(json.containsKey(r'end_date'), 'Required key "AdmissionBatch[end_date]" is missing from JSON.');
        return true;
      }());

      return AdmissionBatch(
        id: mapValueOfType<String>(json, r'id')!,
        name: mapValueOfType<String>(json, r'name')!,
        startDate: mapDateTime(json, r'start_date', r''),
        endDate: mapDateTime(json, r'end_date', r''),
      );
    }
    return null;
  }

  static List<AdmissionBatch> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AdmissionBatch>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AdmissionBatch.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AdmissionBatch> mapFromJson(dynamic json) {
    final map = <String, AdmissionBatch>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AdmissionBatch.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AdmissionBatch-objects as value to a dart map
  static Map<String, List<AdmissionBatch>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<AdmissionBatch>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AdmissionBatch.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'name',
    'start_date',
    'end_date',
  };
}

