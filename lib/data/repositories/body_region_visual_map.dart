/// Proposed canonical 63-region to body-atlas visual-ID mapping.
///
/// The mapping is intentionally data-only and design-review-pending: it uses
/// only stable IDs present in the approved vendored `flutter_body_atlas` SVGs
/// and leaves regions unresolved where the artwork has no exact, unambiguous
/// visual ID. No SVG geometry or new visual IDs are created here.
library;

import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

/// Mapping state of one canonical region.
enum BodyRegionVisualStatus { mapped, unresolved }

/// One canonical region's proposed visual IDs.
final class BodyRegionVisualMapping {
  /// Creates a mapping entry.
  const BodyRegionVisualMapping({
    required this.regionId,
    required this.groupId,
    required this.status,
    required this.frontVisualIds,
    required this.backVisualIds,
    required this.note,
  });

  /// Canonical 63-region ID.
  final String regionId;

  /// Canonical 24-group owner.
  final String groupId;

  /// Whether approved artwork exposes an exact visual ID for this region.
  final BodyRegionVisualStatus status;

  /// Stable visual IDs in the front body SVG.
  final List<String> frontVisualIds;

  /// Stable visual IDs in the back body SVG.
  final List<String> backVisualIds;

  /// Mapping rationale or unresolved reason.
  final String note;

  /// Whether this region has at least one exact visual ID.
  bool get isMapped => status == BodyRegionVisualStatus.mapped;

  /// Visual IDs for a view.
  List<String> visualIdsFor(BodyRegionView view) => switch (view) {
    BodyRegionView.front => frontVisualIds,
    BodyRegionView.back => backVisualIds,
  };

  /// All mapped visual IDs across both views.
  List<String> get allVisualIds => [...frontVisualIds, ...backVisualIds];
}

/// Front/back view for a region visual mapping.
enum BodyRegionView { front, back }

/// Loaded 63-region mapping proposal.
final class BodyRegionVisualMap {
  const BodyRegionVisualMap._({
    required this.status,
    required this.reviewState,
    required this.regions,
    required Map<String, BodyRegionVisualMapping> regionsById,
  }) : _regionsById = regionsById;

  /// Asset-level proposal status.
  final String status;

  /// Review state (currently design review pending).
  final String reviewState;

  /// All canonical regions in asset order.
  final List<BodyRegionVisualMapping> regions;

  final Map<String, BodyRegionVisualMapping> _regionsById;

  /// Number of regions mapped to exact visual IDs.
  int get mappedCount => regions.where((region) => region.isMapped).length;

  /// Number of regions explicitly marked unresolved.
  int get unresolvedCount => regions.length - mappedCount;

  /// Mapping entry for [regionId], or null.
  BodyRegionVisualMapping? regionFor(String regionId) => _regionsById[regionId];

  /// Loads the bundled proposed region map.
  static Future<BodyRegionVisualMap> load({AssetBundle? bundle}) async {
    final text = await (bundle ?? rootBundle).loadString(
      'assets/data/body_region_visual_map.json',
    );
    final decoded = jsonDecode(text);
    if (decoded is! Map<String, dynamic> ||
        decoded['schema_version'] != 1 ||
        decoded['dataset_id'] != 'zen-monkey-body-atlas-region-map' ||
        decoded['regions'] is! List) {
      throw const FormatException(
        'Body-region visual map is not the approved dataset.',
      );
    }
    final rawRegions = decoded['regions'] as List;
    final regions = <BodyRegionVisualMapping>[];
    final byId = <String, BodyRegionVisualMapping>{};
    for (final raw in rawRegions) {
      if (raw is! Map) {
        throw const FormatException('Body-region entry is not an object.');
      }
      final map = Map<String, dynamic>.from(raw);
      final regionId = map['region_id'];
      final groupId = map['group_id'];
      final statusToken = map['status'];
      final front = map['front_visual_ids'];
      final back = map['back_visual_ids'];
      final note = map['note'];
      if (regionId is! String ||
          regionId.isEmpty ||
          groupId is! String ||
          groupId.isEmpty ||
          statusToken is! String ||
          front is! List ||
          back is! List ||
          note is! String) {
        throw const FormatException('Body-region entry is malformed.');
      }
      final status = switch (statusToken) {
        'mapped' => BodyRegionVisualStatus.mapped,
        'unresolved' => BodyRegionVisualStatus.unresolved,
        _ => throw const FormatException('Unknown body-region status.'),
      };
      final frontIds = _visualIds(front);
      final backIds = _visualIds(back);
      if (status == BodyRegionVisualStatus.mapped &&
          frontIds.isEmpty &&
          backIds.isEmpty) {
        throw const FormatException('Mapped body region has no visual IDs.');
      }
      if (status == BodyRegionVisualStatus.unresolved &&
          (frontIds.isNotEmpty || backIds.isNotEmpty)) {
        throw const FormatException('Unresolved body region has visual IDs.');
      }
      if (note.trim().isEmpty) {
        throw const FormatException('Body-region entry has no note.');
      }
      if (byId.containsKey(regionId)) {
        throw const FormatException('Duplicate body-region ID.');
      }
      final entry = BodyRegionVisualMapping(
        regionId: regionId,
        groupId: groupId,
        status: status,
        frontVisualIds: List.unmodifiable(frontIds),
        backVisualIds: List.unmodifiable(backIds),
        note: note,
      );
      regions.add(entry);
      byId[regionId] = entry;
    }
    if (regions.length != 63) {
      throw const FormatException(
        'Body-region visual map must cover 63 regions.',
      );
    }
    return BodyRegionVisualMap._(
      status: decoded['status'] is String ? decoded['status'] as String : '',
      reviewState: decoded['review_state'] is String
          ? decoded['review_state'] as String
          : '',
      regions: List.unmodifiable(regions),
      regionsById: Map.unmodifiable(byId),
    );
  }

  static List<String> _visualIds(List<dynamic> raw) {
    final result = <String>[];
    for (final item in raw) {
      if (item is! String || item.isEmpty) {
        throw const FormatException('Body-region visual ID is malformed.');
      }
      if (result.contains(item)) {
        throw const FormatException('Duplicate body-region visual ID.');
      }
      result.add(item);
    }
    return result;
  }
}
