//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PublicVideoListVideosInner {
  /// Returns a new [PublicVideoListVideosInner] instance.
  PublicVideoListVideosInner({
    required this.id,
    required this.platform,
    required this.videoId,
    required this.isShort,
    required this.title,
    required this.caption,
    required this.posterUrl,
    required this.url,
    required this.embedUrl,
    this.tags = const [],
    this.families = const [],
    this.centreIds = const [],
    required this.pinned,
  });

  String id;

  PublicVideoListVideosInnerPlatformEnum platform;

  String videoId;

  bool isShort;

  String title;

  String? caption;

  String? posterUrl;

  String url;

  String embedUrl;

  List<String> tags;

  List<String> families;

  List<int> centreIds;

  bool pinned;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PublicVideoListVideosInner &&
    other.id == id &&
    other.platform == platform &&
    other.videoId == videoId &&
    other.isShort == isShort &&
    other.title == title &&
    other.caption == caption &&
    other.posterUrl == posterUrl &&
    other.url == url &&
    other.embedUrl == embedUrl &&
    _deepEquality.equals(other.tags, tags) &&
    _deepEquality.equals(other.families, families) &&
    _deepEquality.equals(other.centreIds, centreIds) &&
    other.pinned == pinned;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (platform.hashCode) +
    (videoId.hashCode) +
    (isShort.hashCode) +
    (title.hashCode) +
    (caption == null ? 0 : caption!.hashCode) +
    (posterUrl == null ? 0 : posterUrl!.hashCode) +
    (url.hashCode) +
    (embedUrl.hashCode) +
    (tags.hashCode) +
    (families.hashCode) +
    (centreIds.hashCode) +
    (pinned.hashCode);

  @override
  String toString() => 'PublicVideoListVideosInner[id=$id, platform=$platform, videoId=$videoId, isShort=$isShort, title=$title, caption=$caption, posterUrl=$posterUrl, url=$url, embedUrl=$embedUrl, tags=$tags, families=$families, centreIds=$centreIds, pinned=$pinned]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'platform'] = this.platform;
      json[r'video_id'] = this.videoId;
      json[r'is_short'] = this.isShort;
      json[r'title'] = this.title;
    if (this.caption != null) {
      json[r'caption'] = this.caption;
    } else {
      json[r'caption'] = null;
    }
    if (this.posterUrl != null) {
      json[r'poster_url'] = this.posterUrl;
    } else {
      json[r'poster_url'] = null;
    }
      json[r'url'] = this.url;
      json[r'embed_url'] = this.embedUrl;
      json[r'tags'] = this.tags;
      json[r'families'] = this.families;
      json[r'centre_ids'] = this.centreIds;
      json[r'pinned'] = this.pinned;
    return json;
  }

  /// Returns a new [PublicVideoListVideosInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PublicVideoListVideosInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "PublicVideoListVideosInner[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "PublicVideoListVideosInner[id]" has a null value in JSON.');
        assert(json.containsKey(r'platform'), 'Required key "PublicVideoListVideosInner[platform]" is missing from JSON.');
        assert(json[r'platform'] != null, 'Required key "PublicVideoListVideosInner[platform]" has a null value in JSON.');
        assert(json.containsKey(r'video_id'), 'Required key "PublicVideoListVideosInner[video_id]" is missing from JSON.');
        assert(json[r'video_id'] != null, 'Required key "PublicVideoListVideosInner[video_id]" has a null value in JSON.');
        assert(json.containsKey(r'is_short'), 'Required key "PublicVideoListVideosInner[is_short]" is missing from JSON.');
        assert(json[r'is_short'] != null, 'Required key "PublicVideoListVideosInner[is_short]" has a null value in JSON.');
        assert(json.containsKey(r'title'), 'Required key "PublicVideoListVideosInner[title]" is missing from JSON.');
        assert(json[r'title'] != null, 'Required key "PublicVideoListVideosInner[title]" has a null value in JSON.');
        assert(json.containsKey(r'caption'), 'Required key "PublicVideoListVideosInner[caption]" is missing from JSON.');
        assert(json.containsKey(r'poster_url'), 'Required key "PublicVideoListVideosInner[poster_url]" is missing from JSON.');
        assert(json.containsKey(r'url'), 'Required key "PublicVideoListVideosInner[url]" is missing from JSON.');
        assert(json[r'url'] != null, 'Required key "PublicVideoListVideosInner[url]" has a null value in JSON.');
        assert(json.containsKey(r'embed_url'), 'Required key "PublicVideoListVideosInner[embed_url]" is missing from JSON.');
        assert(json[r'embed_url'] != null, 'Required key "PublicVideoListVideosInner[embed_url]" has a null value in JSON.');
        assert(json.containsKey(r'tags'), 'Required key "PublicVideoListVideosInner[tags]" is missing from JSON.');
        assert(json[r'tags'] != null, 'Required key "PublicVideoListVideosInner[tags]" has a null value in JSON.');
        assert(json.containsKey(r'families'), 'Required key "PublicVideoListVideosInner[families]" is missing from JSON.');
        assert(json[r'families'] != null, 'Required key "PublicVideoListVideosInner[families]" has a null value in JSON.');
        assert(json.containsKey(r'centre_ids'), 'Required key "PublicVideoListVideosInner[centre_ids]" is missing from JSON.');
        assert(json[r'centre_ids'] != null, 'Required key "PublicVideoListVideosInner[centre_ids]" has a null value in JSON.');
        assert(json.containsKey(r'pinned'), 'Required key "PublicVideoListVideosInner[pinned]" is missing from JSON.');
        assert(json[r'pinned'] != null, 'Required key "PublicVideoListVideosInner[pinned]" has a null value in JSON.');
        return true;
      }());

      return PublicVideoListVideosInner(
        id: mapValueOfType<String>(json, r'id')!,
        platform: PublicVideoListVideosInnerPlatformEnum.fromJson(json[r'platform'])!,
        videoId: mapValueOfType<String>(json, r'video_id')!,
        isShort: mapValueOfType<bool>(json, r'is_short')!,
        title: mapValueOfType<String>(json, r'title')!,
        caption: mapValueOfType<String>(json, r'caption'),
        posterUrl: mapValueOfType<String>(json, r'poster_url'),
        url: mapValueOfType<String>(json, r'url')!,
        embedUrl: mapValueOfType<String>(json, r'embed_url')!,
        tags: json[r'tags'] is Iterable
            ? (json[r'tags'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        families: json[r'families'] is Iterable
            ? (json[r'families'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        centreIds: json[r'centre_ids'] is Iterable
            ? (json[r'centre_ids'] as Iterable).cast<int>().toList(growable: false)
            : const [],
        pinned: mapValueOfType<bool>(json, r'pinned')!,
      );
    }
    return null;
  }

  static List<PublicVideoListVideosInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PublicVideoListVideosInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PublicVideoListVideosInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PublicVideoListVideosInner> mapFromJson(dynamic json) {
    final map = <String, PublicVideoListVideosInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PublicVideoListVideosInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PublicVideoListVideosInner-objects as value to a dart map
  static Map<String, List<PublicVideoListVideosInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PublicVideoListVideosInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PublicVideoListVideosInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'platform',
    'video_id',
    'is_short',
    'title',
    'caption',
    'poster_url',
    'url',
    'embed_url',
    'tags',
    'families',
    'centre_ids',
    'pinned',
  };
}


enum PublicVideoListVideosInnerPlatformEnum {
  youtube._(r'youtube'),
  instagram._(r'instagram'),
  ;

  /// Instantiate a new enum with the provided value.
  const PublicVideoListVideosInnerPlatformEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [PublicVideoListVideosInnerPlatformEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static PublicVideoListVideosInnerPlatformEnum? fromJson(dynamic value) => PublicVideoListVideosInnerPlatformEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [PublicVideoListVideosInnerPlatformEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<PublicVideoListVideosInnerPlatformEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PublicVideoListVideosInnerPlatformEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PublicVideoListVideosInnerPlatformEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [PublicVideoListVideosInnerPlatformEnum] to String,
/// and [decode] dynamic data back to [PublicVideoListVideosInnerPlatformEnum].
class PublicVideoListVideosInnerPlatformEnumTypeTransformer {
  factory PublicVideoListVideosInnerPlatformEnumTypeTransformer() => _instance ??= const PublicVideoListVideosInnerPlatformEnumTypeTransformer._();

  const PublicVideoListVideosInnerPlatformEnumTypeTransformer._();

  String encode(PublicVideoListVideosInnerPlatformEnum data) => data._value;

  /// Returns the instance of [PublicVideoListVideosInnerPlatformEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  PublicVideoListVideosInnerPlatformEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is PublicVideoListVideosInnerPlatformEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'youtube': return PublicVideoListVideosInnerPlatformEnum.youtube;
        case r'instagram': return PublicVideoListVideosInnerPlatformEnum.instagram;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static PublicVideoListVideosInnerPlatformEnumTypeTransformer? _instance;
}


