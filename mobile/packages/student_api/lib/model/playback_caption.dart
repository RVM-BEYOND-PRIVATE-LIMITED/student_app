//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PlaybackCaption {
  /// Returns a new [PlaybackCaption] instance.
  PlaybackCaption({
    required this.lang,
    required this.label,
    required this.vtt,
  });

  PlaybackCaptionLangEnum lang;

  /// The language's own name, for the on/off control (English, or हिन्दी for Hindi).
  String label;

  /// WebVTT text, starting `WEBVTT`; each cue is a start and end time and its lines (only <i>, <b> and <u> as markup).
  String vtt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PlaybackCaption &&
    other.lang == lang &&
    other.label == label &&
    other.vtt == vtt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (lang.hashCode) +
    (label.hashCode) +
    (vtt.hashCode);

  @override
  String toString() => 'PlaybackCaption[lang=$lang, label=$label, vtt=$vtt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'lang'] = this.lang;
      json[r'label'] = this.label;
      json[r'vtt'] = this.vtt;
    return json;
  }

  /// Returns a new [PlaybackCaption] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PlaybackCaption? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'lang'), 'Required key "PlaybackCaption[lang]" is missing from JSON.');
        assert(json[r'lang'] != null, 'Required key "PlaybackCaption[lang]" has a null value in JSON.');
        assert(json.containsKey(r'label'), 'Required key "PlaybackCaption[label]" is missing from JSON.');
        assert(json[r'label'] != null, 'Required key "PlaybackCaption[label]" has a null value in JSON.');
        assert(json.containsKey(r'vtt'), 'Required key "PlaybackCaption[vtt]" is missing from JSON.');
        assert(json[r'vtt'] != null, 'Required key "PlaybackCaption[vtt]" has a null value in JSON.');
        return true;
      }());

      return PlaybackCaption(
        lang: PlaybackCaptionLangEnum.fromJson(json[r'lang'])!,
        label: mapValueOfType<String>(json, r'label')!,
        vtt: mapValueOfType<String>(json, r'vtt')!,
      );
    }
    return null;
  }

  static List<PlaybackCaption> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PlaybackCaption>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PlaybackCaption.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PlaybackCaption> mapFromJson(dynamic json) {
    final map = <String, PlaybackCaption>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PlaybackCaption.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PlaybackCaption-objects as value to a dart map
  static Map<String, List<PlaybackCaption>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PlaybackCaption>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PlaybackCaption.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'lang',
    'label',
    'vtt',
  };
}


enum PlaybackCaptionLangEnum {
  en._(r'en'),
  hi._(r'hi'),
  ;

  /// Instantiate a new enum with the provided value.
  const PlaybackCaptionLangEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [PlaybackCaptionLangEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static PlaybackCaptionLangEnum? fromJson(dynamic value) => PlaybackCaptionLangEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [PlaybackCaptionLangEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<PlaybackCaptionLangEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PlaybackCaptionLangEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PlaybackCaptionLangEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [PlaybackCaptionLangEnum] to String,
/// and [decode] dynamic data back to [PlaybackCaptionLangEnum].
class PlaybackCaptionLangEnumTypeTransformer {
  factory PlaybackCaptionLangEnumTypeTransformer() => _instance ??= const PlaybackCaptionLangEnumTypeTransformer._();

  const PlaybackCaptionLangEnumTypeTransformer._();

  String encode(PlaybackCaptionLangEnum data) => data._value;

  /// Returns the instance of [PlaybackCaptionLangEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  PlaybackCaptionLangEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is PlaybackCaptionLangEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'en': return PlaybackCaptionLangEnum.en;
        case r'hi': return PlaybackCaptionLangEnum.hi;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static PlaybackCaptionLangEnumTypeTransformer? _instance;
}


