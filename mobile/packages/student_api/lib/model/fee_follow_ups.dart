//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class FeeFollowUps {
  /// Returns a new [FeeFollowUps] instance.
  FeeFollowUps({
    required this.count,
    required this.answered,
    required this.lastDate,
    this.items = const [],
  });

  /// Minimum value: 0
  int count;

  /// Minimum value: 0
  int answered;

  DateTime? lastDate;

  List<FeeFollowUpsItemsInner> items;

  @override
  bool operator ==(Object other) => identical(this, other) || other is FeeFollowUps &&
    other.count == count &&
    other.answered == answered &&
    other.lastDate == lastDate &&
    _deepEquality.equals(other.items, items);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (count.hashCode) +
    (answered.hashCode) +
    (lastDate == null ? 0 : lastDate!.hashCode) +
    (items.hashCode);

  @override
  String toString() => 'FeeFollowUps[count=$count, answered=$answered, lastDate=$lastDate, items=$items]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'count'] = this.count;
      json[r'answered'] = this.answered;
    if (this.lastDate != null) {
      json[r'last_date'] = _dateFormatter.format(this.lastDate!);
    } else {
      json[r'last_date'] = null;
    }
      json[r'items'] = this.items;
    return json;
  }

  /// Returns a new [FeeFollowUps] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static FeeFollowUps? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'count'), 'Required key "FeeFollowUps[count]" is missing from JSON.');
        assert(json[r'count'] != null, 'Required key "FeeFollowUps[count]" has a null value in JSON.');
        assert(json.containsKey(r'answered'), 'Required key "FeeFollowUps[answered]" is missing from JSON.');
        assert(json[r'answered'] != null, 'Required key "FeeFollowUps[answered]" has a null value in JSON.');
        assert(json.containsKey(r'last_date'), 'Required key "FeeFollowUps[last_date]" is missing from JSON.');
        assert(json.containsKey(r'items'), 'Required key "FeeFollowUps[items]" is missing from JSON.');
        assert(json[r'items'] != null, 'Required key "FeeFollowUps[items]" has a null value in JSON.');
        return true;
      }());

      return FeeFollowUps(
        count: mapValueOfType<int>(json, r'count')!,
        answered: mapValueOfType<int>(json, r'answered')!,
        lastDate: mapDateTime(json, r'last_date', r''),
        items: FeeFollowUpsItemsInner.listFromJson(json[r'items']),
      );
    }
    return null;
  }

  static List<FeeFollowUps> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <FeeFollowUps>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FeeFollowUps.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, FeeFollowUps> mapFromJson(dynamic json) {
    final map = <String, FeeFollowUps>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = FeeFollowUps.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of FeeFollowUps-objects as value to a dart map
  static Map<String, List<FeeFollowUps>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<FeeFollowUps>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = FeeFollowUps.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'count',
    'answered',
    'last_date',
    'items',
  };
}

