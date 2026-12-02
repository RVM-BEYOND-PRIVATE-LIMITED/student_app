//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MockAttempt {
  /// Returns a new [MockAttempt] instance.
  MockAttempt({
    required this.id,
    required this.title,
    required this.role,
    required this.score,
    required this.maxScore,
    required this.pct,
    required this.state,
    required this.submittedAt,
    required this.deadlineAt,
    this.questions = const [],
  });

  String id;

  String title;

  LeaderboardBatch? role;

  /// Minimum value: 0
  int score;

  /// Minimum value: 0
  int maxScore;

  num? pct;

  MockAttemptStateEnum state;

  DateTime submittedAt;

  DateTime? deadlineAt;

  List<MockAttemptQuestionsInner> questions;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MockAttempt &&
    other.id == id &&
    other.title == title &&
    other.role == role &&
    other.score == score &&
    other.maxScore == maxScore &&
    other.pct == pct &&
    other.state == state &&
    other.submittedAt == submittedAt &&
    other.deadlineAt == deadlineAt &&
    _deepEquality.equals(other.questions, questions);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (title.hashCode) +
    (role == null ? 0 : role!.hashCode) +
    (score.hashCode) +
    (maxScore.hashCode) +
    (pct == null ? 0 : pct!.hashCode) +
    (state.hashCode) +
    (submittedAt.hashCode) +
    (deadlineAt == null ? 0 : deadlineAt!.hashCode) +
    (questions.hashCode);

  @override
  String toString() => 'MockAttempt[id=$id, title=$title, role=$role, score=$score, maxScore=$maxScore, pct=$pct, state=$state, submittedAt=$submittedAt, deadlineAt=$deadlineAt, questions=$questions]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'title'] = this.title;
    if (this.role != null) {
      json[r'role'] = this.role;
    } else {
      json[r'role'] = null;
    }
      json[r'score'] = this.score;
      json[r'max_score'] = this.maxScore;
    if (this.pct != null) {
      json[r'pct'] = this.pct;
    } else {
      json[r'pct'] = null;
    }
      json[r'state'] = this.state;
      json[r'submitted_at'] = this.submittedAt.toUtc().toIso8601String();
    if (this.deadlineAt != null) {
      json[r'deadline_at'] = this.deadlineAt!.toUtc().toIso8601String();
    } else {
      json[r'deadline_at'] = null;
    }
      json[r'questions'] = this.questions;
    return json;
  }

  /// Returns a new [MockAttempt] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MockAttempt? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "MockAttempt[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "MockAttempt[id]" has a null value in JSON.');
        assert(json.containsKey(r'title'), 'Required key "MockAttempt[title]" is missing from JSON.');
        assert(json[r'title'] != null, 'Required key "MockAttempt[title]" has a null value in JSON.');
        assert(json.containsKey(r'role'), 'Required key "MockAttempt[role]" is missing from JSON.');
        assert(json.containsKey(r'score'), 'Required key "MockAttempt[score]" is missing from JSON.');
        assert(json[r'score'] != null, 'Required key "MockAttempt[score]" has a null value in JSON.');
        assert(json.containsKey(r'max_score'), 'Required key "MockAttempt[max_score]" is missing from JSON.');
        assert(json[r'max_score'] != null, 'Required key "MockAttempt[max_score]" has a null value in JSON.');
        assert(json.containsKey(r'pct'), 'Required key "MockAttempt[pct]" is missing from JSON.');
        assert(json.containsKey(r'state'), 'Required key "MockAttempt[state]" is missing from JSON.');
        assert(json[r'state'] != null, 'Required key "MockAttempt[state]" has a null value in JSON.');
        assert(json.containsKey(r'submitted_at'), 'Required key "MockAttempt[submitted_at]" is missing from JSON.');
        assert(json[r'submitted_at'] != null, 'Required key "MockAttempt[submitted_at]" has a null value in JSON.');
        assert(json.containsKey(r'deadline_at'), 'Required key "MockAttempt[deadline_at]" is missing from JSON.');
        assert(json.containsKey(r'questions'), 'Required key "MockAttempt[questions]" is missing from JSON.');
        assert(json[r'questions'] != null, 'Required key "MockAttempt[questions]" has a null value in JSON.');
        return true;
      }());

      return MockAttempt(
        id: mapValueOfType<String>(json, r'id')!,
        title: mapValueOfType<String>(json, r'title')!,
        role: LeaderboardBatch.fromJson(json[r'role']),
        score: mapValueOfType<int>(json, r'score')!,
        maxScore: mapValueOfType<int>(json, r'max_score')!,
        pct: json[r'pct'] == null
            ? null
            : num.parse('${json[r'pct']}'),
        state: MockAttemptStateEnum.fromJson(json[r'state'])!,
        submittedAt: mapDateTime(json, r'submitted_at', r'')!,
        deadlineAt: mapDateTime(json, r'deadline_at', r''),
        questions: MockAttemptQuestionsInner.listFromJson(json[r'questions']),
      );
    }
    return null;
  }

  static List<MockAttempt> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MockAttempt>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MockAttempt.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MockAttempt> mapFromJson(dynamic json) {
    final map = <String, MockAttempt>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MockAttempt.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MockAttempt-objects as value to a dart map
  static Map<String, List<MockAttempt>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MockAttempt>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MockAttempt.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'title',
    'role',
    'score',
    'max_score',
    'pct',
    'state',
    'submitted_at',
    'deadline_at',
    'questions',
  };
}


enum MockAttemptStateEnum {
  submitted._(r'submitted'),
  late_._(r'late'),
  ;

  /// Instantiate a new enum with the provided value.
  const MockAttemptStateEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [MockAttemptStateEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static MockAttemptStateEnum? fromJson(dynamic value) => MockAttemptStateEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [MockAttemptStateEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<MockAttemptStateEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MockAttemptStateEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MockAttemptStateEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [MockAttemptStateEnum] to String,
/// and [decode] dynamic data back to [MockAttemptStateEnum].
class MockAttemptStateEnumTypeTransformer {
  factory MockAttemptStateEnumTypeTransformer() => _instance ??= const MockAttemptStateEnumTypeTransformer._();

  const MockAttemptStateEnumTypeTransformer._();

  String encode(MockAttemptStateEnum data) => data._value;

  /// Returns the instance of [MockAttemptStateEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  MockAttemptStateEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is MockAttemptStateEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'submitted': return MockAttemptStateEnum.submitted;
        case r'late': return MockAttemptStateEnum.late_;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static MockAttemptStateEnumTypeTransformer? _instance;
}


