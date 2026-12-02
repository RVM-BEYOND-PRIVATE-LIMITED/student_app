//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class LeaderboardRowsInner {
  /// Returns a new [LeaderboardRowsInner] instance.
  LeaderboardRowsInner({
    required this.rank,
    required this.name,
    required this.points,
    required this.isMe,
  });

  /// Minimum value: 1
  int rank;

  String name;

  /// Minimum value: 0
  int points;

  bool isMe;

  @override
  bool operator ==(Object other) => identical(this, other) || other is LeaderboardRowsInner &&
    other.rank == rank &&
    other.name == name &&
    other.points == points &&
    other.isMe == isMe;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (rank.hashCode) +
    (name.hashCode) +
    (points.hashCode) +
    (isMe.hashCode);

  @override
  String toString() => 'LeaderboardRowsInner[rank=$rank, name=$name, points=$points, isMe=$isMe]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'rank'] = this.rank;
      json[r'name'] = this.name;
      json[r'points'] = this.points;
      json[r'is_me'] = this.isMe;
    return json;
  }

  /// Returns a new [LeaderboardRowsInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static LeaderboardRowsInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'rank'), 'Required key "LeaderboardRowsInner[rank]" is missing from JSON.');
        assert(json[r'rank'] != null, 'Required key "LeaderboardRowsInner[rank]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "LeaderboardRowsInner[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "LeaderboardRowsInner[name]" has a null value in JSON.');
        assert(json.containsKey(r'points'), 'Required key "LeaderboardRowsInner[points]" is missing from JSON.');
        assert(json[r'points'] != null, 'Required key "LeaderboardRowsInner[points]" has a null value in JSON.');
        assert(json.containsKey(r'is_me'), 'Required key "LeaderboardRowsInner[is_me]" is missing from JSON.');
        assert(json[r'is_me'] != null, 'Required key "LeaderboardRowsInner[is_me]" has a null value in JSON.');
        return true;
      }());

      return LeaderboardRowsInner(
        rank: mapValueOfType<int>(json, r'rank')!,
        name: mapValueOfType<String>(json, r'name')!,
        points: mapValueOfType<int>(json, r'points')!,
        isMe: mapValueOfType<bool>(json, r'is_me')!,
      );
    }
    return null;
  }

  static List<LeaderboardRowsInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <LeaderboardRowsInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = LeaderboardRowsInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, LeaderboardRowsInner> mapFromJson(dynamic json) {
    final map = <String, LeaderboardRowsInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = LeaderboardRowsInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of LeaderboardRowsInner-objects as value to a dart map
  static Map<String, List<LeaderboardRowsInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<LeaderboardRowsInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = LeaderboardRowsInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'rank',
    'name',
    'points',
    'is_me',
  };
}

