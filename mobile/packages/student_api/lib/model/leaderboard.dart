//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class Leaderboard {
  /// Returns a new [Leaderboard] instance.
  Leaderboard({
    required this.weekStart,
    required this.batch,
    this.rows = const [],
    required this.me,
  });

  DateTime? weekStart;

  LeaderboardBatch? batch;

  List<LeaderboardRowsInner> rows;

  LeaderboardMe? me;

  @override
  bool operator ==(Object other) => identical(this, other) || other is Leaderboard &&
    other.weekStart == weekStart &&
    other.batch == batch &&
    _deepEquality.equals(other.rows, rows) &&
    other.me == me;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (weekStart == null ? 0 : weekStart!.hashCode) +
    (batch == null ? 0 : batch!.hashCode) +
    (rows.hashCode) +
    (me == null ? 0 : me!.hashCode);

  @override
  String toString() => 'Leaderboard[weekStart=$weekStart, batch=$batch, rows=$rows, me=$me]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.weekStart != null) {
      json[r'week_start'] = _dateFormatter.format(this.weekStart!);
    } else {
      json[r'week_start'] = null;
    }
    if (this.batch != null) {
      json[r'batch'] = this.batch;
    } else {
      json[r'batch'] = null;
    }
      json[r'rows'] = this.rows;
    if (this.me != null) {
      json[r'me'] = this.me;
    } else {
      json[r'me'] = null;
    }
    return json;
  }

  /// Returns a new [Leaderboard] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static Leaderboard? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'week_start'), 'Required key "Leaderboard[week_start]" is missing from JSON.');
        assert(json.containsKey(r'batch'), 'Required key "Leaderboard[batch]" is missing from JSON.');
        assert(json.containsKey(r'rows'), 'Required key "Leaderboard[rows]" is missing from JSON.');
        assert(json[r'rows'] != null, 'Required key "Leaderboard[rows]" has a null value in JSON.');
        assert(json.containsKey(r'me'), 'Required key "Leaderboard[me]" is missing from JSON.');
        return true;
      }());

      return Leaderboard(
        weekStart: mapDateTime(json, r'week_start', r''),
        batch: LeaderboardBatch.fromJson(json[r'batch']),
        rows: LeaderboardRowsInner.listFromJson(json[r'rows']),
        me: LeaderboardMe.fromJson(json[r'me']),
      );
    }
    return null;
  }

  static List<Leaderboard> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <Leaderboard>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = Leaderboard.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, Leaderboard> mapFromJson(dynamic json) {
    final map = <String, Leaderboard>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = Leaderboard.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of Leaderboard-objects as value to a dart map
  static Map<String, List<Leaderboard>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<Leaderboard>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = Leaderboard.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'week_start',
    'batch',
    'rows',
    'me',
  };
}

