//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CommunityMediaUploaded {
  /// Returns a new [CommunityMediaUploaded] instance.
  CommunityMediaUploaded({
    required this.id,
    required this.contentType,
    required this.sizeBytes,
    required this.url,
  });

  String id;

  CommunityMediaUploadedContentTypeEnum contentType;

  /// Minimum value: 1
  /// Maximum value: 5242880
  int sizeBytes;

  String? url;

  @override
  bool operator ==(Object other) => identical(this, other) || other is CommunityMediaUploaded &&
    other.id == id &&
    other.contentType == contentType &&
    other.sizeBytes == sizeBytes &&
    other.url == url;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (contentType.hashCode) +
    (sizeBytes.hashCode) +
    (url == null ? 0 : url!.hashCode);

  @override
  String toString() => 'CommunityMediaUploaded[id=$id, contentType=$contentType, sizeBytes=$sizeBytes, url=$url]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'content_type'] = this.contentType;
      json[r'size_bytes'] = this.sizeBytes;
    if (this.url != null) {
      json[r'url'] = this.url;
    } else {
      json[r'url'] = null;
    }
    return json;
  }

  /// Returns a new [CommunityMediaUploaded] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CommunityMediaUploaded? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "CommunityMediaUploaded[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "CommunityMediaUploaded[id]" has a null value in JSON.');
        assert(json.containsKey(r'content_type'), 'Required key "CommunityMediaUploaded[content_type]" is missing from JSON.');
        assert(json[r'content_type'] != null, 'Required key "CommunityMediaUploaded[content_type]" has a null value in JSON.');
        assert(json.containsKey(r'size_bytes'), 'Required key "CommunityMediaUploaded[size_bytes]" is missing from JSON.');
        assert(json[r'size_bytes'] != null, 'Required key "CommunityMediaUploaded[size_bytes]" has a null value in JSON.');
        assert(json.containsKey(r'url'), 'Required key "CommunityMediaUploaded[url]" is missing from JSON.');
        return true;
      }());

      return CommunityMediaUploaded(
        id: mapValueOfType<String>(json, r'id')!,
        contentType: CommunityMediaUploadedContentTypeEnum.fromJson(json[r'content_type'])!,
        sizeBytes: mapValueOfType<int>(json, r'size_bytes')!,
        url: mapValueOfType<String>(json, r'url'),
      );
    }
    return null;
  }

  static List<CommunityMediaUploaded> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CommunityMediaUploaded>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CommunityMediaUploaded.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CommunityMediaUploaded> mapFromJson(dynamic json) {
    final map = <String, CommunityMediaUploaded>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CommunityMediaUploaded.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CommunityMediaUploaded-objects as value to a dart map
  static Map<String, List<CommunityMediaUploaded>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<CommunityMediaUploaded>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CommunityMediaUploaded.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'content_type',
    'size_bytes',
    'url',
  };
}


enum CommunityMediaUploadedContentTypeEnum {
  imageSlashJpeg._(r'image/jpeg'),
  imageSlashPng._(r'image/png'),
  ;

  /// Instantiate a new enum with the provided value.
  const CommunityMediaUploadedContentTypeEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [CommunityMediaUploadedContentTypeEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static CommunityMediaUploadedContentTypeEnum? fromJson(dynamic value) => CommunityMediaUploadedContentTypeEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [CommunityMediaUploadedContentTypeEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<CommunityMediaUploadedContentTypeEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CommunityMediaUploadedContentTypeEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CommunityMediaUploadedContentTypeEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [CommunityMediaUploadedContentTypeEnum] to String,
/// and [decode] dynamic data back to [CommunityMediaUploadedContentTypeEnum].
class CommunityMediaUploadedContentTypeEnumTypeTransformer {
  factory CommunityMediaUploadedContentTypeEnumTypeTransformer() => _instance ??= const CommunityMediaUploadedContentTypeEnumTypeTransformer._();

  const CommunityMediaUploadedContentTypeEnumTypeTransformer._();

  String encode(CommunityMediaUploadedContentTypeEnum data) => data._value;

  /// Returns the instance of [CommunityMediaUploadedContentTypeEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  CommunityMediaUploadedContentTypeEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is CommunityMediaUploadedContentTypeEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'image/jpeg': return CommunityMediaUploadedContentTypeEnum.imageSlashJpeg;
        case r'image/png': return CommunityMediaUploadedContentTypeEnum.imageSlashPng;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static CommunityMediaUploadedContentTypeEnumTypeTransformer? _instance;
}


