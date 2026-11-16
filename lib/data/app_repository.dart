import 'dart:typed_data';

import '../models/asset_model.dart';
import '../models/audit_log_model.dart';
import '../models/grievance_model.dart';
import '../models/inventory_model.dart';
import '../models/enums.dart';

/// Persistence contract implemented by both the Supabase backend and the
/// offline demo repository. The rest of the app never talks to a database
/// client directly.
abstract class AppRepository {
  bool get isDemo;

  Future<List<Asset>> fetchAssets();

  Future<Asset> createAsset(Asset asset);

  Future<void> updateAsset(Asset asset);

  Future<void> deleteAsset(String id);

  Future<List<InventoryItem>> fetchInventory();

  Future<InventoryItem> createInventoryItem(InventoryItem item);

  Future<void> updateInventoryItem(InventoryItem item);

  Future<void> deleteInventoryItem(String id);

  Future<List<Grievance>> fetchGrievances();

  Future<Grievance> createGrievance(Grievance grievance);

  Future<void> updateGrievanceStatus(String id, GrievanceStatus status);

  Future<List<AuditLog>> fetchAuditLogs({int limit = 50});

  Future<void> logAudit({required String adminId, required String action});

  Future<String?> uploadGrievancePhoto({
    required Uint8List bytes,
    required String fileName,
  });
}
