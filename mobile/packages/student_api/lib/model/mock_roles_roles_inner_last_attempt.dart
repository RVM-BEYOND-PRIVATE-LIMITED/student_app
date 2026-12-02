//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MockRolesRolesInnerLastAttempt {
  /// Returns a new [MockRolesRolesInnerLastAttempt] instance.
  MockRolesRolesInnerLastAttempt({
    required this.id,
    required this.score,
    required this.maxScore,
    required this.pct,
    required this.submittedAt,
  });

  String id;

  /// Minimum value: 0
  int score;

  /// Minimum value: 0
  int maxScore;

  num? pct;

  DateTime submittedAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MockRolesRolesInnerLastAttempt &&
    other.id == id &&
    other.score == score &&
    other.maxScore == maxScore &&
    other.pct == pct &&
    other.submittedAt == submittedAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (score.hashCode) +
    (maxScore.hashCode) +
    (pct == null ? 0 : pct!.hashCode) +
    (submittedAt.hashCode);

  @override
  String toString() => 'MockRolesRolesInnerLastAttempt[id=$id, score=$score, maxScore=$maxScore, pct=$pct, submittedAt=$submittedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'score'] = this.score;
      json[r'max_score'] = this.maxScore;
    if (this.pct != null) {
      json[r'pct'] = this.pct;
    } else {
      json[r'pct'] = null;
    }
      json[r'submitted_at'] = this.submittedAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [MockRolesRolesInnerLastAttempt] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MockRolesRolesInnerLastAttempt? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "MockRolesRolesInnerLastAttempt[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "MockRolesRolesInnerLastAttempt[id]" has a null value in JSON.');
        assert(json.containsKey(r'score'), 'Required key "MockRolesRolesInnerLastAttempt[score]" is missing from JSON.');
        assert(json[r'score'] != null, 'Required key "MockRolesRolesInnerLastAttempt[score]" has a null value in JSON.');
        assert(json.containsKey(r'max_score'), 'Required key "MockRolesRolesInnerLastAttempt[max_score]" is missing from JSON.');
        assert(json[r'max_score'] != null, 'Required key "MockRolesRolesInnerLastAttempt[max_score]" has a null value in JSON.');
        assert(json.containsKey(r'pct'), 'Required key "MockRolesRolesInnerLastAttempt[pct]" is missing from JSON.');
        assert(json.containsKey(r'submitted_at'), 'Required key "MockRolesRolesInnerLastAttempt[submitted_at]" is missing from JSON.');
        assert(json[r'submitted_at'] != null, 'Required key "MockRolesRolesInnerLastAttempt[submitted_at]" has a null value in JSON.');
        return true;
      }());

      return MockRolesRolesInnerLastAttempt(
        id: mapValueOfType<String>(json, r'id')!,
        score: mapValueOfType<int>(json, r'score')!,
        maxScore: mapValueOfType<int>(json, r'max_score')!,
        pct: json[r'pct'] == null
            ? null
            : num.parse('${json[r'pct']}'),
        submittedAt: mapDateTime(json, r'submitted_at', r'')!,
      );
    }
    return null;
  }

  static List<MockRolesRolesInnerLastAttempt> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MockRolesRolesInnerLastAttempt>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MockRolesRolesInnerLastAttempt.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MockRolesRolesInnerLastAttempt> mapFromJson(dynamic json) {
    final map = <String, MockRolesRolesInnerLastAttempt>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MockRolesRolesInnerLastAttempt.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MockRolesRolesInnerLastAttempt-objects as value to a dart map
  static Map<String, List<MockRolesRolesInnerLastAttempt>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MockRolesRolesInnerLastAttempt>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MockRolesRolesInnerLastAttempt.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'score',
    'max_score',
    'pct',
    'submitted_at',
  };
}

