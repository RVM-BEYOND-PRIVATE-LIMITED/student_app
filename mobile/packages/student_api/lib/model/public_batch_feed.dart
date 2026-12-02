//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PublicBatchFeed {
  /// Returns a new [PublicBatchFeed] instance.
  PublicBatchFeed({
    required this.enabled,
    required this.version,
    required this.builtAt,
    required this.window,
    this.items = const [],
    this.families = const [],
    this.demand = const {},
    required this.totals,
  });

  /// false while the switch website_batches is not on: no items.
  bool enabled;

  /// Minimum value: 0
  int version;

  DateTime? builtAt;

  PublicBatchFeedWindow? window;

  List<PublicBatchFeedItemsInner> items;

  List<PublicBatchFeedFamiliesInner> families;

  /// Per family slug. Counts only.
  Map<String, PublicBatchFeedDemandValue> demand;

  PublicBatchFeedTotals? totals;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PublicBatchFeed &&
    other.enabled == enabled &&
    other.version == version &&
    other.builtAt == builtAt &&
    other.window == window &&
    _deepEquality.equals(other.items, items) &&
    _deepEquality.equals(other.families, families) &&
    _deepEquality.equals(other.demand, demand) &&
    other.totals == totals;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (enabled.hashCode) +
    (version.hashCode) +
    (builtAt == null ? 0 : builtAt!.hashCode) +
    (window == null ? 0 : window!.hashCode) +
    (items.hashCode) +
    (families.hashCode) +
    (demand.hashCode) +
    (totals == null ? 0 : totals!.hashCode);

  @override
  String toString() => 'PublicBatchFeed[enabled=$enabled, version=$version, builtAt=$builtAt, window=$window, items=$items, families=$families, demand=$demand, totals=$totals]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'enabled'] = this.enabled;
      json[r'version'] = this.version;
    if (this.builtAt != null) {
      json[r'built_at'] = this.builtAt!.toUtc().toIso8601String();
    } else {
      json[r'built_at'] = null;
    }
    if (this.window != null) {
      json[r'window'] = this.window;
    } else {
      json[r'window'] = null;
    }
      json[r'items'] = this.items;
      json[r'families'] = this.families;
      json[r'demand'] = this.demand;
    if (this.totals != null) {
      json[r'totals'] = this.totals;
    } else {
      json[r'totals'] = null;
    }
    return json;
  }

  /// Returns a new [PublicBatchFeed] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PublicBatchFeed? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'enabled'), 'Required key "PublicBatchFeed[enabled]" is missing from JSON.');
        assert(json[r'enabled'] != null, 'Required key "PublicBatchFeed[enabled]" has a null value in JSON.');
        assert(json.containsKey(r'version'), 'Required key "PublicBatchFeed[version]" is missing from JSON.');
        assert(json[r'version'] != null, 'Required key "PublicBatchFeed[version]" has a null value in JSON.');
        assert(json.containsKey(r'built_at'), 'Required key "PublicBatchFeed[built_at]" is missing from JSON.');
        assert(json.containsKey(r'window'), 'Required key "PublicBatchFeed[window]" is missing from JSON.');
        assert(json.containsKey(r'items'), 'Required key "PublicBatchFeed[items]" is missing from JSON.');
        assert(json[r'items'] != null, 'Required key "PublicBatchFeed[items]" has a null value in JSON.');
        assert(json.containsKey(r'families'), 'Required key "PublicBatchFeed[families]" is missing from JSON.');
        assert(json[r'families'] != null, 'Required key "PublicBatchFeed[families]" has a null value in JSON.');
        assert(json.containsKey(r'demand'), 'Required key "PublicBatchFeed[demand]" is missing from JSON.');
        assert(json[r'demand'] != null, 'Required key "PublicBatchFeed[demand]" has a null value in JSON.');
        assert(json.containsKey(r'totals'), 'Required key "PublicBatchFeed[totals]" is missing from JSON.');
        return true;
      }());

      return PublicBatchFeed(
        enabled: mapValueOfType<bool>(json, r'enabled')!,
        version: mapValueOfType<int>(json, r'version')!,
        builtAt: mapDateTime(json, r'built_at', r''),
        window: PublicBatchFeedWindow.fromJson(json[r'window']),
        items: PublicBatchFeedItemsInner.listFromJson(json[r'items']),
        families: PublicBatchFeedFamiliesInner.listFromJson(json[r'families']),
        demand: PublicBatchFeedDemandValue.mapFromJson(json[r'demand']),
        totals: PublicBatchFeedTotals.fromJson(json[r'totals']),
      );
    }
    return null;
  }

  static List<PublicBatchFeed> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PublicBatchFeed>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PublicBatchFeed.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PublicBatchFeed> mapFromJson(dynamic json) {
    final map = <String, PublicBatchFeed>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PublicBatchFeed.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PublicBatchFeed-objects as value to a dart map
  static Map<String, List<PublicBatchFeed>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PublicBatchFeed>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PublicBatchFeed.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'enabled',
    'version',
    'built_at',
    'window',
    'items',
    'families',
    'demand',
    'totals',
  };
}

