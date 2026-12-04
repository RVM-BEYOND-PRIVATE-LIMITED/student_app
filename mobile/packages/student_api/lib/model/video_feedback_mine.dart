//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class VideoFeedbackMine {
  /// Returns a new [VideoFeedbackMine] instance.
  VideoFeedbackMine({
    required this.canGive,
    required this.feedback,
  });

  /// True once I have opened this video; offer the stars only then.
  bool canGive;

  /// Mine; null until I have given it.
  VideoFeedback? feedback;

  @override
  bool operator ==(Object other) => identical(this, other) || other is VideoFeedbackMine &&
    other.canGive == canGive &&
    other.feedback == feedback;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (canGive.hashCode) +
    (feedback == null ? 0 : feedback!.hashCode);

  @override
  String toString() => 'VideoFeedbackMine[canGive=$canGive, feedback=$feedback]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'can_give'] = this.canGive;
    if (this.feedback != null) {
      json[r'feedback'] = this.feedback;
    } else {
      json[r'feedback'] = null;
    }
    return json;
  }

  /// Returns a new [VideoFeedbackMine] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static VideoFeedbackMine? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'can_give'), 'Required key "VideoFeedbackMine[can_give]" is missing from JSON.');
        assert(json[r'can_give'] != null, 'Required key "VideoFeedbackMine[can_give]" has a null value in JSON.');
        assert(json.containsKey(r'feedback'), 'Required key "VideoFeedbackMine[feedback]" is missing from JSON.');
        return true;
      }());

      return VideoFeedbackMine(
        canGive: mapValueOfType<bool>(json, r'can_give')!,
        feedback: VideoFeedback.fromJson(json[r'feedback']),
      );
    }
    return null;
  }

  static List<VideoFeedbackMine> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <VideoFeedbackMine>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = VideoFeedbackMine.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, VideoFeedbackMine> mapFromJson(dynamic json) {
    final map = <String, VideoFeedbackMine>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = VideoFeedbackMine.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of VideoFeedbackMine-objects as value to a dart map
  static Map<String, List<VideoFeedbackMine>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<VideoFeedbackMine>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = VideoFeedbackMine.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'can_give',
    'feedback',
  };
}

