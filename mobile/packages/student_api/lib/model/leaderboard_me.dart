//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class LeaderboardMe {
  /// Returns a new [LeaderboardMe] instance.
  LeaderboardMe({
    required this.rank,
    required this.points,
  });

  /// Minimum value: 1
  int rank;

  /// Minimum value: 0
  int points;

  @override
  bool operator ==(Object other) => identical(this, other) || other is LeaderboardMe &&
    other.rank == rank &&
    other.points == points;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (rank.hashCode) +
    (points.hashCode);

  @override
  String toString() => 'LeaderboardMe[rank=$rank, points=$points]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'rank'] = this.rank;
      json[r'points'] = this.points;
    return json;
  }

  /// Returns a new [LeaderboardMe] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static LeaderboardMe? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'rank'), 'Required key "LeaderboardMe[rank]" is missing from JSON.');
        assert(json[r'rank'] != null, 'Required key "LeaderboardMe[rank]" has a null value in JSON.');
        assert(json.containsKey(r'points'), 'Required key "LeaderboardMe[points]" is missing from JSON.');
        assert(json[r'points'] != null, 'Required key "LeaderboardMe[points]" has a null value in JSON.');
        return true;
      }());

      return LeaderboardMe(
        rank: mapValueOfType<int>(json, r'rank')!,
        points: mapValueOfType<int>(json, r'points')!,
      );
    }
    return null;
  }

  static List<LeaderboardMe> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <LeaderboardMe>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = LeaderboardMe.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, LeaderboardMe> mapFromJson(dynamic json) {
    final map = <String, LeaderboardMe>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = LeaderboardMe.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of LeaderboardMe-objects as value to a dart map
  static Map<String, List<LeaderboardMe>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<LeaderboardMe>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = LeaderboardMe.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'rank',
    'points',
  };
}

