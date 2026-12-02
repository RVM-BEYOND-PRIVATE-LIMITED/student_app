//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CommunityReportWithdrawn {
  /// Returns a new [CommunityReportWithdrawn] instance.
  CommunityReportWithdrawn({
    required this.id,
    required this.hidden,
    required this.withdrawn,
  });

  String id;

  /// True while another open report or a moderator keeps the post hidden.
  bool hidden;

  bool withdrawn;

  @override
  bool operator ==(Object other) => identical(this, other) || other is CommunityReportWithdrawn &&
    other.id == id &&
    other.hidden == hidden &&
    other.withdrawn == withdrawn;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (hidden.hashCode) +
    (withdrawn.hashCode);

  @override
  String toString() => 'CommunityReportWithdrawn[id=$id, hidden=$hidden, withdrawn=$withdrawn]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'hidden'] = this.hidden;
      json[r'withdrawn'] = this.withdrawn;
    return json;
  }

  /// Returns a new [CommunityReportWithdrawn] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CommunityReportWithdrawn? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "CommunityReportWithdrawn[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "CommunityReportWithdrawn[id]" has a null value in JSON.');
        assert(json.containsKey(r'hidden'), 'Required key "CommunityReportWithdrawn[hidden]" is missing from JSON.');
        assert(json[r'hidden'] != null, 'Required key "CommunityReportWithdrawn[hidden]" has a null value in JSON.');
        assert(json.containsKey(r'withdrawn'), 'Required key "CommunityReportWithdrawn[withdrawn]" is missing from JSON.');
        assert(json[r'withdrawn'] != null, 'Required key "CommunityReportWithdrawn[withdrawn]" has a null value in JSON.');
        return true;
      }());

      return CommunityReportWithdrawn(
        id: mapValueOfType<String>(json, r'id')!,
        hidden: mapValueOfType<bool>(json, r'hidden')!,
        withdrawn: mapValueOfType<bool>(json, r'withdrawn')!,
      );
    }
    return null;
  }

  static List<CommunityReportWithdrawn> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CommunityReportWithdrawn>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CommunityReportWithdrawn.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CommunityReportWithdrawn> mapFromJson(dynamic json) {
    final map = <String, CommunityReportWithdrawn>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CommunityReportWithdrawn.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CommunityReportWithdrawn-objects as value to a dart map
  static Map<String, List<CommunityReportWithdrawn>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<CommunityReportWithdrawn>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CommunityReportWithdrawn.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'hidden',
    'withdrawn',
  };
}

