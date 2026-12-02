//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MockAttemptQuestionsInner {
  /// Returns a new [MockAttemptQuestionsInner] instance.
  MockAttemptQuestionsInner({
    required this.id,
    required this.prompt,
    this.options = const [],
    required this.answer,
    required this.chosen,
    required this.correct,
  });

  String id;

  String prompt;

  List<DailyQuizQuestionsInnerOptionsInner> options;

  String answer;

  String? chosen;

  bool correct;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MockAttemptQuestionsInner &&
    other.id == id &&
    other.prompt == prompt &&
    _deepEquality.equals(other.options, options) &&
    other.answer == answer &&
    other.chosen == chosen &&
    other.correct == correct;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (prompt.hashCode) +
    (options.hashCode) +
    (answer.hashCode) +
    (chosen == null ? 0 : chosen!.hashCode) +
    (correct.hashCode);

  @override
  String toString() => 'MockAttemptQuestionsInner[id=$id, prompt=$prompt, options=$options, answer=$answer, chosen=$chosen, correct=$correct]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'prompt'] = this.prompt;
      json[r'options'] = this.options;
      json[r'answer'] = this.answer;
    if (this.chosen != null) {
      json[r'chosen'] = this.chosen;
    } else {
      json[r'chosen'] = null;
    }
      json[r'correct'] = this.correct;
    return json;
  }

  /// Returns a new [MockAttemptQuestionsInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MockAttemptQuestionsInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "MockAttemptQuestionsInner[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "MockAttemptQuestionsInner[id]" has a null value in JSON.');
        assert(json.containsKey(r'prompt'), 'Required key "MockAttemptQuestionsInner[prompt]" is missing from JSON.');
        assert(json[r'prompt'] != null, 'Required key "MockAttemptQuestionsInner[prompt]" has a null value in JSON.');
        assert(json.containsKey(r'options'), 'Required key "MockAttemptQuestionsInner[options]" is missing from JSON.');
        assert(json[r'options'] != null, 'Required key "MockAttemptQuestionsInner[options]" has a null value in JSON.');
        assert(json.containsKey(r'answer'), 'Required key "MockAttemptQuestionsInner[answer]" is missing from JSON.');
        assert(json[r'answer'] != null, 'Required key "MockAttemptQuestionsInner[answer]" has a null value in JSON.');
        assert(json.containsKey(r'chosen'), 'Required key "MockAttemptQuestionsInner[chosen]" is missing from JSON.');
        assert(json.containsKey(r'correct'), 'Required key "MockAttemptQuestionsInner[correct]" is missing from JSON.');
        assert(json[r'correct'] != null, 'Required key "MockAttemptQuestionsInner[correct]" has a null value in JSON.');
        return true;
      }());

      return MockAttemptQuestionsInner(
        id: mapValueOfType<String>(json, r'id')!,
        prompt: mapValueOfType<String>(json, r'prompt')!,
        options: DailyQuizQuestionsInnerOptionsInner.listFromJson(json[r'options']),
        answer: mapValueOfType<String>(json, r'answer')!,
        chosen: mapValueOfType<String>(json, r'chosen'),
        correct: mapValueOfType<bool>(json, r'correct')!,
      );
    }
    return null;
  }

  static List<MockAttemptQuestionsInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MockAttemptQuestionsInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MockAttemptQuestionsInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MockAttemptQuestionsInner> mapFromJson(dynamic json) {
    final map = <String, MockAttemptQuestionsInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MockAttemptQuestionsInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MockAttemptQuestionsInner-objects as value to a dart map
  static Map<String, List<MockAttemptQuestionsInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MockAttemptQuestionsInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MockAttemptQuestionsInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'prompt',
    'options',
    'answer',
    'chosen',
    'correct',
  };
}

