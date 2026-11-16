import 'dart:convert';
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../models/asset_model.dart';
import '../models/audit_log_model.dart';
import '../models/enums.dart';
import '../models/grievance_model.dart';
import '../models/inventory_model.dart';
import 'app_repository.dart';
import 'demo_data.dart';

/// In-memory repository used when Supabase credentials are absent or the live
/// database is unreachable. It keeps the full UX functional in Chrome.
class DemoRepository implements AppRepository {
  DemoRepository({bool resetSeed = true}) {
    if (resetSeed) {
      _assets = DemoData.assets();
      _inventory = DemoData.inventory();
      _grievances = DemoData.grievances();
      _auditLogs = DemoData.auditLogs();
    }
  }

  final Uuid _uuid = const Uuid();

  late List<Asset> _assets;
  late List<InventoryItem> _inventory;
  late List<Grievance> _grievances;
  late List<AuditLog> _auditLogs;

  @override
  bool get isDemo => true;

  @override
  Future<List<Asset>> fetchAssets() async {
    await Future<void>.delayed(const Duration(milliseconds: 260));
    return List<Asset>.unmodifiable(_assets);
  }

  @override
  Future<Asset> createAsset(Asset asset) async {
    final created = asset.copyWith(
      id: asset.id.isEmpty ? _uuid.v4() : asset.id,
      createdAt: DateTime.now(),
    );
    _assets = [created, ..._assets];
    return created;
  }

  @override
  Future<void> updateAsset(Asset asset) async {
    _assets = _assets.map((item) => item.id == asset.id ? asset : item).toList();
  }

  @override
  Future<void> deleteAsset(String id) async {
    _assets = _assets.where((item) => item.id != id).toList();
    _grievances = _grievances
        .map((grievance) => grievance.assetId == id
            ? grievance.copyWith(assetId: '')
            : grievance)
        .toList();
  }

  @override
  Future<List<InventoryItem>> fetchInventory() async {
    return List<InventoryItem>.unmodifiable(_inventory);
  }

  @override
  Future<InventoryItem> createInventoryItem(InventoryItem item) async {
    final created = item.id.isEmpty ? item.copyWith(id: _uuid.v4()) : item;
    _inventory = [created, ..._inventory];
    return created;
  }

  @override
  Future<void> updateInventoryItem(InventoryItem item) async {
    _inventory =
        _inventory.map((entry) => entry.id == item.id ? item : entry).toList();
  }

  @override
  Future<void> deleteInventoryItem(String id) async {
    _inventory = _inventory.where((entry) => entry.id != id).toList();
  }

  @override
  Future<List<Grievance>> fetchGrievances() async {
    final sorted = [..._grievances]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List<Grievance>.unmodifiable(sorted);
  }

  @override
  Future<Grievance> createGrievance(Grievance grievance) async {
    final created = grievance.copyWith(
      id: grievance.id.isEmpty ? _uuid.v4() : grievance.id,
      createdAt: DateTime.now(),
    );
    _grievances = [created, ..._grievances];
    return created;
  }

  @override
  Future<void> updateGrievanceStatus(String id, GrievanceStatus status) async {
    _grievances = _grievances
        .map((entry) => entry.id == id ? entry.copyWith(status: status) : entry)
        .toList();
  }

  @override
  Future<List<AuditLog>> fetchAuditLogs({int limit = 50}) async {
    final sorted = [..._auditLogs]
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return List<AuditLog>.unmodifiable(sorted.take(limit));
  }

  @override
  Future<void> logAudit({required String adminId, required String action}) async {
    _auditLogs = [
      AuditLog(
        id: _uuid.v4(),
        adminId: adminId,
        actionType: action,
        timestamp: DateTime.now(),
      ),
      ..._auditLogs,
    ];
  }

  @override
  Future<String?> uploadGrievancePhoto({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final extension = fileName.split('.').last.toLowerCase();
    final mime = switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      _ => 'image/jpeg',
    };
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }
}
