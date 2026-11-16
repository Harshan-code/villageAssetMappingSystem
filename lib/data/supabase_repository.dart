import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import '../models/asset_model.dart';
import '../models/audit_log_model.dart';
import '../models/enums.dart';
import '../models/grievance_model.dart';
import '../models/inventory_model.dart';
import 'app_repository.dart';

/// Live PostgreSQL repository backed by Supabase (PostgREST + Storage).
class SupabaseRepository implements AppRepository {
  SupabaseRepository(this._client);

  final SupabaseClient _client;

  @override
  bool get isDemo => false;

  @override
  Future<List<Asset>> fetchAssets() async {
    try {
      final rows = await _client
          .from('assets')
          .select()
          .order('created_at', ascending: false);
      return rows.map((row) => Asset.fromJson(row)).toList();
    } on PostgrestException catch (error) {
      throw Exception('Unable to load assets: ${error.message}');
    }
  }

  @override
  Future<Asset> createAsset(Asset asset) async {
    try {
      final row = await _client
          .from('assets')
          .insert(asset.toJson())
          .select()
          .single();
      return Asset.fromJson(row);
    } on PostgrestException catch (error) {
      throw Exception('Unable to create asset: ${error.message}');
    }
  }

  @override
  Future<void> updateAsset(Asset asset) async {
    try {
      await _client
          .from('assets')
          .update(asset.toJson(includeId: false))
          .eq('id', asset.id);
    } on PostgrestException catch (error) {
      throw Exception('Unable to update asset: ${error.message}');
    }
  }

  @override
  Future<void> deleteAsset(String id) async {
    try {
      await _client.from('assets').delete().eq('id', id);
    } on PostgrestException catch (error) {
      throw Exception('Unable to delete asset: ${error.message}');
    }
  }

  @override
  Future<List<InventoryItem>> fetchInventory() async {
    try {
      final rows = await _client
          .from('inventory_prices')
          .select()
          .order('material_name', ascending: true);
      return rows.map((row) => InventoryItem.fromJson(row)).toList();
    } on PostgrestException catch (error) {
      throw Exception('Unable to load inventory: ${error.message}');
    }
  }

  @override
  Future<InventoryItem> createInventoryItem(InventoryItem item) async {
    try {
      final row = await _client
          .from('inventory_prices')
          .insert(item.toJson())
          .select()
          .single();
      return InventoryItem.fromJson(row);
    } on PostgrestException catch (error) {
      throw Exception('Unable to create material: ${error.message}');
    }
  }

  @override
  Future<void> updateInventoryItem(InventoryItem item) async {
    try {
      await _client
          .from('inventory_prices')
          .update(item.toJson(includeId: false))
          .eq('id', item.id);
    } on PostgrestException catch (error) {
      throw Exception('Unable to update material: ${error.message}');
    }
  }

  @override
  Future<void> deleteInventoryItem(String id) async {
    try {
      await _client.from('inventory_prices').delete().eq('id', id);
    } on PostgrestException catch (error) {
      throw Exception('Unable to delete material: ${error.message}');
    }
  }

  @override
  Future<List<Grievance>> fetchGrievances() async {
    try {
      final rows = await _client
          .from('grievances')
          .select()
          .order('created_at', ascending: false);
      return rows.map((row) => Grievance.fromJson(row)).toList();
    } on PostgrestException catch (error) {
      throw Exception('Unable to load grievances: ${error.message}');
    }
  }

  @override
  Future<Grievance> createGrievance(Grievance grievance) async {
    try {
      final row = await _client
          .from('grievances')
          .insert(grievance.toJson())
          .select()
          .single();
      return Grievance.fromJson(row);
    } on PostgrestException catch (error) {
      throw Exception('Unable to submit grievance: ${error.message}');
    }
  }

  @override
  Future<void> updateGrievanceStatus(String id, GrievanceStatus status) async {
    try {
      await _client
          .from('grievances')
          .update({'status': status.label}).eq('id', id);
    } on PostgrestException catch (error) {
      throw Exception('Unable to update grievance: ${error.message}');
    }
  }

  @override
  Future<List<AuditLog>> fetchAuditLogs({int limit = 50}) async {
    try {
      final rows = await _client
          .from('audit_logs')
          .select()
          .order('timestamp', ascending: false)
          .limit(limit);
      return rows.map((row) => AuditLog.fromJson(row)).toList();
    } on PostgrestException catch (error) {
      throw Exception('Unable to load audit trail: ${error.message}');
    }
  }

  @override
  Future<void> logAudit({required String adminId, required String action}) async {
    try {
      await _client.from('audit_logs').insert({
        'admin_id': adminId,
        'action_type': action,
      });
    } on PostgrestException catch (error) {
      throw Exception('Unable to write audit log: ${error.message}');
    }
  }

  @override
  Future<String?> uploadGrievancePhoto({
    required Uint8List bytes,
    required String fileName,
  }) async {
    try {
      final extension = fileName.split('.').last.toLowerCase();
      final mime = switch (extension) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        'gif' => 'image/gif',
        _ => 'image/jpeg',
      };
      final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final path = '${DateTime.now().millisecondsSinceEpoch}_$safeName';
      final bucket = _client.storage.from(SupabaseConfig.grievanceBucket);
      await bucket.uploadBinary(
        path,
        bytes,
        fileOptions: FileOptions(contentType: mime, upsert: false),
      );
      return bucket.getPublicUrl(path);
    } on StorageException catch (error) {
      throw Exception('Unable to upload photo: ${error.message}');
    }
  }
}
