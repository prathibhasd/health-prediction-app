// lib/models/policy_model.dart
//
// PolicyModel — thin wrapper around the raw policy JSON returned by
// GET /policy/active.  Stored in Hive box 'policy_cache'.
//
// TypeAdapter (typeId: 10) serialises the model as a JSON string so no
// code-generation step is needed.

import 'dart:convert';

import 'package:hive/hive.dart';

// ─────────────────────────────────────────────────────────────────────────────
// PolicyModel
// ─────────────────────────────────────────────────────────────────────────────

class PolicyModel {
  /// Policy version number from the backend.
  final int version;

  /// String company ID from the user session.
  final String companyId;

  /// When this model was last fetched from the server.
  final DateTime? lastSynced;

  /// Full policy JSON — all accessors read from this map.
  final Map<String, dynamic> raw;

  const PolicyModel({
    required this.version,
    required this.companyId,
    this.lastSynced,
    required this.raw,
  });

  factory PolicyModel.fromJson(Map<String, dynamic> json) {
    return PolicyModel(
      version:    (json['version'] as int?)          ?? 0,
      companyId:  json['company_id']?.toString()     ?? '',
      lastSynced: json['_cached_at'] != null
          ? DateTime.tryParse(json['_cached_at'].toString())
          : null,
      raw: json,
    );
  }

  Map<String, dynamic> toJson() => {
    ...raw,
    'version':    version,
    'company_id': companyId,
    '_cached_at': (lastSynced ?? DateTime.now()).toIso8601String(),
  };

  /// Returns a copy stamped with [syncedAt] (defaults to now).
  PolicyModel withSyncTime([DateTime? syncedAt]) => PolicyModel(
    version:    version,
    companyId:  companyId,
    lastSynced: syncedAt ?? DateTime.now(),
    raw:        raw,
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// PolicyModelAdapter  (typeId: 10)
// ─────────────────────────────────────────────────────────────────────────────

class PolicyModelAdapter extends TypeAdapter<PolicyModel> {
  @override
  final int typeId = 10;

  @override
  PolicyModel read(BinaryReader reader) {
    final jsonStr = reader.readString();
    return PolicyModel.fromJson(
      jsonDecode(jsonStr) as Map<String, dynamic>,
    );
  }

  @override
  void write(BinaryWriter writer, PolicyModel obj) {
    writer.writeString(jsonEncode(obj.toJson()));
  }
}
