import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:uuid/uuid.dart';

import '../core/auth/admin_authenticator.dart';
import '../core/utils/location_service.dart';
import '../data/app_repository.dart';
import '../data/demo_data.dart';
import '../data/demo_repository.dart';
import '../models/admin_profile.dart';
import '../models/analytics_models.dart';
import '../models/asset_model.dart';
import '../models/audit_log_model.dart';
import '../models/enums.dart';
import '../models/grievance_model.dart';
import '../models/inventory_model.dart';

/// Central application state for authentication, navigation, filters, map
/// tools, registry data and all derived executive analytics.
class AppState extends ChangeNotifier {
  AppState(this._repository, {this.useLiveAuth = false});

  AppRepository _repository;

  /// True when Supabase Auth was initialised at startup. The repository may
  /// still fall back to demo data, but credentials keep being verified live.
  final bool useLiveAuth;

  static const String _systemActorId = '00000000-0000-4000-8000-000000000000';
  final Uuid _uuid = const Uuid();

  // ── Session ─────────────────────────────────────────────────────────────
  AppRole? _role;
  AdminProfile _adminProfile = AdminProfile.harshan;
  String _adminId = DemoData.adminId;
  String _userName = 'Guest Citizen';
  String _userContact = '';
  bool _initialized = false;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  bool _backendOnline = false;
  bool _usingSeedFallback = false;

  AppRole? get role => _role;
  bool get isAdmin => _role == AppRole.admin;
  bool get isCitizen => _role == AppRole.citizen;
  AdminProfile get adminProfile => _adminProfile;
  String get userName => _userName;
  String get userContact => _userContact;
  bool get initialized => _initialized;
  bool get loading => _loading;
  bool get busy => _busy;
  String? get error => _error;
  bool get backendOnline => _backendOnline;
  bool get usingSeedFallback => _usingSeedFallback;
  bool get isDemo => _repository.isDemo;
  bool get usesSupabaseAuth => useLiveAuth;
  String get adminId => _adminId;
  String get adminEmail => _adminProfile.email;

  // ── Data ────────────────────────────────────────────────────────────────
  List<Asset> _assets = [];
  List<InventoryItem> _inventory = [];
  List<Grievance> _grievances = [];
  List<AuditLog> _auditLogs = [];

  List<Asset> get assets => List.unmodifiable(_assets);
  List<InventoryItem> get inventory => List.unmodifiable(_inventory);
  List<Grievance> get grievances => List.unmodifiable(_grievances);
  List<AuditLog> get auditLogs => List.unmodifiable(_auditLogs);

  // ── Navigation & filters ────────────────────────────────────────────────
  AdminTab _activeTab = AdminTab.map;
  final Set<AssetCategory> _categoryFilter = {};
  final Set<AssetCondition> _conditionFilter = {};
  final Set<int> _wardFilter = {};
  String _assetSearch = '';

  AdminTab get activeTab => _activeTab;
  Set<AssetCategory> get categoryFilter => Set.unmodifiable(_categoryFilter);
  Set<AssetCondition> get conditionFilter => Set.unmodifiable(_conditionFilter);
  Set<int> get wardFilter => Set.unmodifiable(_wardFilter);
  String get assetSearch => _assetSearch;

  // ── Map state ───────────────────────────────────────────────────────────
  MapBaseLayer _baseLayer = MapBaseLayer.standard;
  MapTool? _activeTool;
  Asset? _selectedAsset;
  Asset? _mapFocusAsset;
  int _mapFocusSerial = 0;
  int _mapFitSerial = 0;
  LatLng? _pickedLocation;
  bool _showMarkers = true;
  double _coverageRadiusMeters = 350;
  double _heatIntensity = 1;
  final List<LatLng> _measurePoints = [];
  double _measureRadiusMeters = 500;

  MapBaseLayer get baseLayer => _baseLayer;
  MapTool? get activeTool => _activeTool;
  Asset? get selectedAsset => _selectedAsset;
  Asset? get mapFocusAsset => _mapFocusAsset;
  int get mapFocusSerial => _mapFocusSerial;
  int get mapFitSerial => _mapFitSerial;
  LatLng? get pickedLocation => _pickedLocation;
  bool get showMarkers => _showMarkers;
  double get coverageRadiusMeters => _coverageRadiusMeters;
  double get heatIntensity => _heatIntensity;
  List<LatLng> get measurePoints => List.unmodifiable(_measurePoints);
  double get measureRadiusMeters => _measureRadiusMeters;

  // ── Inventory filters ───────────────────────────────────────────────────
  String _inventorySearch = '';
  String? _inventoryCategory;
  StockFilter _stockFilter = StockFilter.all;
  double _lowStockThreshold = 20;
  InventorySortField _inventorySortField = InventorySortField.name;
  SortDirection _inventorySortDirection = SortDirection.ascending;

  String get inventorySearch => _inventorySearch;
  String? get inventoryCategory => _inventoryCategory;
  StockFilter get stockFilter => _stockFilter;
  double get lowStockThreshold => _lowStockThreshold;
  InventorySortField get inventorySortField => _inventorySortField;
  SortDirection get inventorySortDirection => _inventorySortDirection;

  // ── Grievance filters ───────────────────────────────────────────────────
  GrievanceStatus? _grievanceStatusFilter;
  int _minUrgency = 1;
  String _grievanceSearch = '';
  final Set<int> _grievanceWardFilter = {};
  Grievance? _inspectingGrievance;
  Grievance? _lastSubmittedGrievance;

  GrievanceStatus? get grievanceStatusFilter => _grievanceStatusFilter;
  int get minUrgency => _minUrgency;
  String get grievanceSearch => _grievanceSearch;
  Set<int> get grievanceWardFilter => Set.unmodifiable(_grievanceWardFilter);
  Grievance? get inspectingGrievance => _inspectingGrievance;
  Grievance? get lastSubmittedGrievance => _lastSubmittedGrievance;

  // ── Budget model ────────────────────────────────────────────────────────
  bool _labourEnabled = true;
  bool _contingencyEnabled = true;
  bool _gstEnabled = true;
  bool _emergencyEnabled = false;
  double _labourPct = 18;
  double _contingencyPct = 7;
  double _gstPct = 18;
  double _emergencyPct = 5;

  bool get labourEnabled => _labourEnabled;
  bool get contingencyEnabled => _contingencyEnabled;
  bool get gstEnabled => _gstEnabled;
  bool get emergencyEnabled => _emergencyEnabled;
  double get labourPct => _labourPct;
  double get contingencyPct => _contingencyPct;
  double get gstPct => _gstPct;
  double get emergencyPct => _emergencyPct;

  // ── Lifecycle ───────────────────────────────────────────────────────────
  Future<void> initialize() async {
    _loading = true;
    _initialized = false;
    notifyListeners();

    try {
      await _loadEverything();
      _backendOnline = !_repository.isDemo;
      _error = null;
    } catch (error) {
      _repository = DemoRepository();
      _backendOnline = false;
      _usingSeedFallback = false;
      _error =
          'Live database unavailable. Loaded the local demo registry so every feature remains testable.';
      await _loadEverything();
    }

    _loading = false;
    _initialized = true;
    notifyListeners();
  }

  Future<void> _loadEverything() async {
    final assets = await _repository.fetchAssets();
    final inventory = await _repository.fetchInventory();
    final grievances = await _repository.fetchGrievances();
    final auditLogs = await _repository.fetchAuditLogs();

    // A connected-but-empty database should still render a useful dashboard.
    _usingSeedFallback = assets.isEmpty &&
        inventory.isEmpty &&
        grievances.isEmpty;
    _assets = assets.isEmpty ? DemoData.assets() : assets;
    _inventory = inventory.isEmpty ? DemoData.inventory() : inventory;
    _grievances = grievances.isEmpty ? DemoData.grievances() : grievances;
    _auditLogs = auditLogs.isEmpty ? DemoData.auditLogs() : auditLogs;
  }

  Future<void> refresh() async {
    _busy = true;
    notifyListeners();
    try {
      await _loadEverything();
      _error = null;
    } catch (error) {
      _error = _cleanError(error);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> resetDemoData() async {
    _repository = DemoRepository();
    _backendOnline = false;
    _usingSeedFallback = false;
    _error = null;
    _busy = true;
    notifyListeners();
    await _loadEverything();
    _busy = false;
    notifyListeners();
  }

  // ── Authentication ──────────────────────────────────────────────────────
  /// Signs a citizen in anonymously. Administrators must use [signInAdmin].
  void signIn(AppRole role, {String? name, String? contact}) {
    assert(
      role == AppRole.citizen,
      'Administrator sign-in must verify credentials through signInAdmin().',
    );
    _role = role;
    _userName = (name == null || name.trim().isEmpty) ? 'Guest Citizen' : name.trim();
    _userContact = contact?.trim() ?? '';
    notifyListeners();
  }

  /// Verifies an administrator password and opens the Command Center.
  ///
  /// Live sessions are checked by Supabase Auth. When the app has no reachable
  /// auth backend, the profile's local demo passcode is required instead.
  /// Returns an optional warning to show once the workspace opens.
  Future<String?> signInAdmin(AdminProfile profile, String password) async {
    final result = await AdminAuthenticator.signIn(
      profile: profile,
      password: password,
      live: useLiveAuth,
    );

    _adminProfile = profile;
    _adminId = result.userId ?? DemoData.adminId;
    _role = AppRole.admin;
    _userName = profile.name;
    _userContact = profile.email;
    _activeTab = AdminTab.map;
    unawaited(
      _repository.logAudit(
        adminId: adminId,
        action:
            '${profile.name} signed in · ${result.source == AdminAuthSource.supabase ? 'Supabase Auth' : 'offline demo passcode'}',
      ),
    );
    notifyListeners();
    return result.warning;
  }

  void signOut() {
    if (useLiveAuth) {
      unawaited(AdminAuthenticator.signOut());
    }
    _role = null;
    _adminId = DemoData.adminId;
    _userName = 'Guest Citizen';
    _userContact = '';
    _activeTab = AdminTab.map;
    _activeTool = null;
    _selectedAsset = null;
    _inspectingGrievance = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void setTab(AdminTab tab) {
    if (_activeTab == tab) return;
    _activeTab = tab;
    if (tab != AdminTab.map) _activeTool = null;
    notifyListeners();
  }

  // ── Asset filters ───────────────────────────────────────────────────────
  List<Asset> get visibleAssets {
    final query = _assetSearch.trim().toLowerCase();
    final result = _assets.where((asset) {
      if (_categoryFilter.isNotEmpty && !_categoryFilter.contains(asset.category)) {
        return false;
      }
      if (_conditionFilter.isNotEmpty && !_conditionFilter.contains(asset.condition)) {
        return false;
      }
      if (_wardFilter.isNotEmpty && !_wardFilter.contains(asset.wardNumber)) {
        return false;
      }
      if (query.isNotEmpty) {
        final haystack =
            '${asset.name} ${asset.category.label} ward ${asset.wardNumber}'.toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();

    result.sort((a, b) => a.name.compareTo(b.name));
    return result;
  }

  List<Asset> get analysisAssets {
    return _assets.where((asset) {
      if (_categoryFilter.isNotEmpty && !_categoryFilter.contains(asset.category)) {
        return false;
      }
      if (_wardFilter.isNotEmpty && !_wardFilter.contains(asset.wardNumber)) {
        return false;
      }
      return true;
    }).toList();
  }

  int get activeAssetFilterCount =>
      _categoryFilter.length + _conditionFilter.length + _wardFilter.length;

  void toggleCategory(AssetCategory category) {
    if (!_categoryFilter.add(category)) _categoryFilter.remove(category);
    notifyListeners();
  }

  void toggleCondition(AssetCondition condition) {
    if (!_conditionFilter.add(condition)) _conditionFilter.remove(condition);
    notifyListeners();
  }

  void toggleWard(int ward) {
    if (!_wardFilter.add(ward)) _wardFilter.remove(ward);
    notifyListeners();
  }

  void setAssetSearch(String value) {
    _assetSearch = value;
    notifyListeners();
  }

  void clearAssetFilters() {
    _categoryFilter.clear();
    _conditionFilter.clear();
    _wardFilter.clear();
    _assetSearch = '';
    notifyListeners();
  }

  void resetAnalysisFilters() {
    _wardFilter.clear();
    _categoryFilter.clear();
    notifyListeners();
  }

  // ── Map actions ─────────────────────────────────────────────────────────
  void setBaseLayer(MapBaseLayer layer) {
    _baseLayer = layer;
    notifyListeners();
  }

  void toggleMarkers() {
    _showMarkers = !_showMarkers;
    notifyListeners();
  }

  void setCoverageRadius(double meters) {
    _coverageRadiusMeters = meters;
    notifyListeners();
  }

  void setHeatIntensity(double value) {
    _heatIntensity = value;
    notifyListeners();
  }

  void openTool(MapTool tool) {
    _activeTool = _activeTool == tool ? null : tool;
    if (_activeTool != MapTool.measure) {
      // Measurement overlays are retained until explicitly cleared.
    }
    notifyListeners();
  }

  void closeTool() {
    _activeTool = null;
    notifyListeners();
  }

  void selectAsset(Asset? asset) {
    _selectedAsset = asset;
    notifyListeners();
  }

  void focusAsset(Asset asset, {bool switchToMap = false}) {
    _selectedAsset = asset;
    _mapFocusAsset = asset;
    _mapFocusSerial++;
    if (switchToMap) _activeTab = AdminTab.map;
    notifyListeners();
  }

  void setPickedLocation(LatLng? location) {
    _pickedLocation = location;
    notifyListeners();
  }

  void requestMapFit() {
    _mapFitSerial++;
    notifyListeners();
  }

  void onMapTap(LatLng location) {
    if (_activeTool == MapTool.measure) {
      if (_measurePoints.length >= 2) _measurePoints.clear();
      _measurePoints.add(location);
    } else if (_activeTool == MapTool.addAsset || _activeTool == MapTool.editAsset) {
      _pickedLocation = location;
    }
    notifyListeners();
  }

  void clearMeasurement() {
    _measurePoints.clear();
    notifyListeners();
  }

  void setMeasureRadius(double meters) {
    _measureRadiusMeters = meters;
    notifyListeners();
  }

  void undoMeasurePoint() {
    if (_measurePoints.isNotEmpty) _measurePoints.removeLast();
    notifyListeners();
  }

  // ── Asset CRUD ──────────────────────────────────────────────────────────
  Future<bool> saveAsset(Asset asset, {bool isNew = false}) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      if (isNew) {
        final created = await _repository.createAsset(asset);
        _assets = [created, ..._assets];
        _selectedAsset = created;
        await _repository.logAudit(
          adminId: adminId,
          action: 'Asset created · ${created.name} (Ward ${created.wardNumber})',
        );
      } else {
        await _repository.updateAsset(asset);
        _assets = _assets.map((item) => item.id == asset.id ? asset : item).toList();
        _selectedAsset = asset;
        await _repository.logAudit(
          adminId: adminId,
          action: 'Asset updated · ${asset.name} (Ward ${asset.wardNumber})',
        );
      }
      _pickedLocation = null;
      _activeTool = null;
      _auditLogs = await _repository.fetchAuditLogs();
      return true;
    } catch (error) {
      _error = _cleanError(error);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> deleteAsset(String id) async {
    final asset = _assets.where((item) => item.id == id).firstOrNull;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await _repository.deleteAsset(id);
      _assets = _assets.where((item) => item.id != id).toList();
      if (_selectedAsset?.id == id) _selectedAsset = null;
      if (_mapFocusAsset?.id == id) _mapFocusAsset = null;
      await _repository.logAudit(
        adminId: adminId,
        action: 'Asset deleted · ${asset?.name ?? id}',
      );
      _auditLogs = await _repository.fetchAuditLogs();
      return true;
    } catch (error) {
      _error = _cleanError(error);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  // ── Inventory filters & CRUD ────────────────────────────────────────────
  List<InventoryItem> get filteredInventory {
    final query = _inventorySearch.trim().toLowerCase();
    final result = _inventory.where((item) {
      if (_inventoryCategory != null && item.category != _inventoryCategory) {
        return false;
      }
      switch (_stockFilter) {
        case StockFilter.inStock:
          if (item.isLowStock(_lowStockThreshold) || item.isOutOfStock) return false;
        case StockFilter.lowStock:
          if (!item.isLowStock(_lowStockThreshold)) return false;
        case StockFilter.outOfStock:
          if (!item.isOutOfStock) return false;
        case StockFilter.all:
          break;
      }
      if (query.isNotEmpty) {
        final haystack = '${item.materialName} ${item.category} ${item.unitMetric.label}'
            .toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();

    result.sort((a, b) {
      final direction =
          _inventorySortDirection == SortDirection.ascending ? 1 : -1;
      switch (_inventorySortField) {
        case InventorySortField.name:
          return a.materialName.compareTo(b.materialName) * direction;
        case InventorySortField.category:
          return a.category.compareTo(b.category) * direction;
        case InventorySortField.cost:
          return a.unitCostInr.compareTo(b.unitCostInr) * direction;
        case InventorySortField.stock:
          return a.stockQuantity.compareTo(b.stockQuantity) * direction;
      }
    });
    return result;
  }

  List<String> get inventoryCategories {
    final categories = _inventory.map((item) => item.category).toSet().toList();
    categories.sort();
    return categories;
  }

  List<MaterialGroup> get materialGroups {
    final map = <String, List<InventoryItem>>{};
    for (final item in _inventory) {
      map.putIfAbsent(item.category, () => []).add(item);
    }
    final groups = map.entries
        .map((entry) => MaterialGroup(
              name: entry.key,
              count: entry.value.length,
              value: entry.value.fold(0, (sum, item) => sum + item.stockValue),
            ))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return groups;
  }

  void setInventorySearch(String value) {
    _inventorySearch = value;
    notifyListeners();
  }

  void setInventoryCategory(String? category) {
    _inventoryCategory = _inventoryCategory == category ? null : category;
    notifyListeners();
  }

  void setStockFilter(StockFilter filter) {
    _stockFilter = filter;
    notifyListeners();
  }

  void setLowStockThreshold(double threshold) {
    _lowStockThreshold = threshold;
    notifyListeners();
  }

  void toggleInventorySort(InventorySortField field) {
    if (_inventorySortField == field) {
      _inventorySortDirection = _inventorySortDirection == SortDirection.ascending
          ? SortDirection.descending
          : SortDirection.ascending;
    } else {
      _inventorySortField = field;
      _inventorySortDirection = SortDirection.ascending;
    }
    notifyListeners();
  }

  Future<bool> saveInventoryItem(InventoryItem item, {bool isNew = false}) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      if (isNew) {
        final created = await _repository.createInventoryItem(item);
        _inventory = [created, ..._inventory];
        await _repository.logAudit(
          adminId: adminId,
          action: 'Material added · ${created.materialName}',
        );
      } else {
        await _repository.updateInventoryItem(item);
        _inventory =
            _inventory.map((entry) => entry.id == item.id ? item : entry).toList();
        await _repository.logAudit(
          adminId: adminId,
          action: 'Material updated · ${item.materialName}',
        );
      }
      _auditLogs = await _repository.fetchAuditLogs();
      return true;
    } catch (error) {
      _error = _cleanError(error);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> deleteInventoryItem(String id) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await _repository.deleteInventoryItem(id);
      _inventory = _inventory.where((entry) => entry.id != id).toList();
      await _repository.logAudit(
        adminId: adminId,
        action: 'Material removed · $id',
      );
      _auditLogs = await _repository.fetchAuditLogs();
      return true;
    } catch (error) {
      _error = _cleanError(error);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Merges parsed CSV/XLSX rows into the registry by material name.
  Future<int> importInventoryItems(List<InventoryItem> parsed) async {
    _busy = true;
    _error = null;
    notifyListeners();
    var imported = 0;
    try {
      for (final item in parsed) {
        final existing = _inventory
            .where((entry) =>
                entry.materialName.toLowerCase() == item.materialName.toLowerCase())
            .firstOrNull;
        if (existing == null) {
          final created = await _repository.createInventoryItem(item);
          _inventory = [created, ..._inventory];
        } else {
          final merged = existing.copyWith(
            category: item.category,
            unitMetric: item.unitMetric,
            unitCostInr: item.unitCostInr,
            stockQuantity: item.stockQuantity,
          );
          await _repository.updateInventoryItem(merged);
          _inventory = _inventory
              .map((entry) => entry.id == merged.id ? merged : entry)
              .toList();
        }
        imported++;
      }
      await _repository.logAudit(
        adminId: adminId,
        action: 'Bulk inventory import · $imported rows merged',
      );
      _auditLogs = await _repository.fetchAuditLogs();
      return imported;
    } catch (error) {
      _error = _cleanError(error);
      return imported;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  // ── Grievance filters & actions ─────────────────────────────────────────
  List<Grievance> get filteredGrievances {
    final query = _grievanceSearch.trim().toLowerCase();
    final result = _grievances.where((grievance) {
      if (_grievanceStatusFilter != null &&
          grievance.status != _grievanceStatusFilter) {
        return false;
      }
      if (grievance.urgencyScore < _minUrgency) return false;
      final asset = linkedAsset(grievance);
      if (_grievanceWardFilter.isNotEmpty &&
          (asset == null || !_grievanceWardFilter.contains(asset.wardNumber))) {
        return false;
      }
      if (query.isNotEmpty) {
        final haystack =
            '${grievance.citizenName} ${grievance.description} ${grievance.ticketCode} ${asset?.name ?? ''}'
                .toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();

    result.sort((a, b) {
      final urgency = b.urgencyScore.compareTo(a.urgencyScore);
      if (urgency != 0) return urgency;
      return b.createdAt.compareTo(a.createdAt);
    });
    return result;
  }

  GrievanceSummary get grievanceSummary {
    var pending = 0;
    var inProgress = 0;
    var resolved = 0;
    var overdue = 0;
    var urgencyTotal = 0;
    for (final grievance in _grievances) {
      switch (grievance.status) {
        case GrievanceStatus.pending:
          pending++;
        case GrievanceStatus.inProgress:
          inProgress++;
        case GrievanceStatus.resolved:
          resolved++;
      }
      if (grievance.isOverdue) overdue++;
      urgencyTotal += grievance.urgencyScore;
    }
    return GrievanceSummary(
      pending: pending,
      inProgress: inProgress,
      resolved: resolved,
      overdue: overdue,
      avgUrgency:
          _grievances.isEmpty ? 0 : urgencyTotal / _grievances.length,
    );
  }

  Asset? linkedAsset(Grievance grievance) {
    final id = grievance.assetId;
    if (id == null || id.isEmpty) return null;
    return _assets.where((asset) => asset.id == id).firstOrNull;
  }

  List<Grievance> grievancesForAsset(String assetId) {
    return _grievances.where((grievance) => grievance.assetId == assetId).toList();
  }

  void setGrievanceStatusFilter(GrievanceStatus? status) {
    _grievanceStatusFilter = _grievanceStatusFilter == status ? null : status;
    notifyListeners();
  }

  void setMinUrgency(int value) {
    _minUrgency = value.clamp(1, 10);
    notifyListeners();
  }

  void setGrievanceSearch(String value) {
    _grievanceSearch = value;
    notifyListeners();
  }

  void toggleGrievanceWard(int ward) {
    if (!_grievanceWardFilter.add(ward)) _grievanceWardFilter.remove(ward);
    notifyListeners();
  }

  void inspectGrievance(Grievance? grievance) {
    _inspectingGrievance = grievance;
    notifyListeners();
  }

  Future<bool> updateGrievanceStatus(
    Grievance grievance,
    GrievanceStatus status,
  ) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await _repository.updateGrievanceStatus(grievance.id, status);
      _grievances = _grievances
          .map((entry) =>
              entry.id == grievance.id ? entry.copyWith(status: status) : entry)
          .toList();
      if (_inspectingGrievance?.id == grievance.id) {
        _inspectingGrievance =
            _inspectingGrievance!.copyWith(status: status);
      }
      await _repository.logAudit(
        adminId: adminId,
        action: 'Grievance ${grievance.ticketCode} moved to ${status.label}',
      );
      _auditLogs = await _repository.fetchAuditLogs();
      return true;
    } catch (error) {
      _error = _cleanError(error);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<Grievance?> submitGrievance({
    required String citizenName,
    required String contactNumber,
    required String description,
    required AssetCategory category,
    required int urgencyScore,
    String? assetId,
    LatLng? location,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      String? photoUrl;
      if (photoBytes != null && photoBytes.isNotEmpty) {
        try {
          photoUrl = await _repository.uploadGrievancePhoto(
            bytes: photoBytes,
            fileName: photoName ?? 'grievance.jpg',
          );
        } catch (_) {
          // Photo is optional; never block a citizen complaint on storage.
        }
      }

      final resolvedAssetId =
          assetId ?? _nearestAssetId(category: category, location: location);

      final grievance = Grievance(
        id: _uuid.v4(),
        assetId: resolvedAssetId,
        citizenName: citizenName.trim().isEmpty ? 'Anonymous citizen' : citizenName.trim(),
        contactNumber: contactNumber.trim(),
        description: description.trim(),
        photoUrl: photoUrl,
        status: GrievanceStatus.pending,
        urgencyScore: urgencyScore.clamp(1, 10),
        createdAt: DateTime.now(),
      );

      final created = await _repository.createGrievance(grievance);
      _grievances = [created, ..._grievances];
      _lastSubmittedGrievance = created;
      await _repository.logAudit(
        adminId: _systemActorId,
        action: 'Citizen grievance submitted · ${created.ticketCode} · ${category.label}',
      );
      _auditLogs = await _repository.fetchAuditLogs();
      return created;
    } catch (error) {
      _error = _cleanError(error);
      return null;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  String? _nearestAssetId({
    required AssetCategory category,
    LatLng? location,
  }) {
    if (_assets.isEmpty) return null;
    final sameCategory =
        _assets.where((asset) => asset.category == category).toList();
    final pool = sameCategory.isNotEmpty ? sameCategory : _assets;
    if (location == null) return pool.first.id;

    pool.sort((a, b) => LocationService.distanceInMeters(a.position, location)
        .compareTo(LocationService.distanceInMeters(b.position, location)));
    return pool.first.id;
  }

  Asset? nearestAssetForCategory(AssetCategory category, LatLng? location) {
    final id = _nearestAssetId(category: category, location: location);
    if (id == null) return null;
    return _assets.where((asset) => asset.id == id).firstOrNull;
  }

  // ── Budget model controls ───────────────────────────────────────────────
  void toggleLabour() {
    _labourEnabled = !_labourEnabled;
    notifyListeners();
  }

  void toggleContingency() {
    _contingencyEnabled = !_contingencyEnabled;
    notifyListeners();
  }

  void toggleGst() {
    _gstEnabled = !_gstEnabled;
    notifyListeners();
  }

  void toggleEmergency() {
    _emergencyEnabled = !_emergencyEnabled;
    notifyListeners();
  }

  void setLabourPct(double value) {
    _labourPct = value;
    notifyListeners();
  }

  void setContingencyPct(double value) {
    _contingencyPct = value;
    notifyListeners();
  }

  void setGstPct(double value) {
    _gstPct = value;
    notifyListeners();
  }

  void setEmergencyPct(double value) {
    _emergencyPct = value;
    notifyListeners();
  }

  // ── Derived analytics ───────────────────────────────────────────────────
  List<int> get wardNumbers {
    if (_assets.isEmpty) return const [1];
    final maxWard =
        _assets.map((asset) => asset.wardNumber).reduce((a, b) => a > b ? a : b);
    return List.generate(maxWard, (index) => index + 1);
  }

  Map<AssetCategory, int> get categoryCounts {
    return {
      for (final category in AssetCategory.values)
        category: _assets.where((asset) => asset.category == category).length,
    };
  }

  Map<AssetCondition, int> get conditionCounts {
    return {
      for (final condition in AssetCondition.values)
        condition:
            _assets.where((asset) => asset.condition == condition).length,
    };
  }

  int get totalPopulationServed =>
      _assets.fold(0, (sum, asset) => sum + asset.populationServed);

  int get criticalCount =>
      _assets.where((asset) => asset.condition == AssetCondition.criticalFailure).length;

  int get needsRepairCount =>
      _assets.where((asset) => asset.condition == AssetCondition.needsRepair).length;

  int get operationalCount =>
      _assets.where((asset) => asset.condition == AssetCondition.operational).length;

  int get damagedCount => criticalCount + needsRepairCount;

  double get inventoryValue =>
      _inventory.fold(0, (sum, item) => sum + item.stockValue);

  int get lowStockCount =>
      _inventory.where((item) => item.isLowStock(_lowStockThreshold)).length;

  int get outOfStockCount =>
      _inventory.where((item) => item.isOutOfStock).length;

  int get openGrievanceCount => _grievances
      .where((grievance) => grievance.status != GrievanceStatus.resolved)
      .length;

  int get resolvedGrievanceCount => _grievances
      .where((grievance) => grievance.status == GrievanceStatus.resolved)
      .length;

  double get resolutionRate {
    if (_grievances.isEmpty) return 0;
    return resolvedGrievanceCount / _grievances.length * 100;
  }

  List<WardStat> get wardStats {
    return wardNumbers.map((ward) {
      final wardAssets =
          analysisAssets.where((asset) => asset.wardNumber == ward).toList();
      return WardStat(
        wardNumber: ward,
        assetCount: wardAssets.length,
        criticalCount: wardAssets
            .where((asset) => asset.condition == AssetCondition.criticalFailure)
            .length,
        needsRepairCount: wardAssets
            .where((asset) => asset.condition == AssetCondition.needsRepair)
            .length,
        populationServed:
            wardAssets.fold(0, (sum, asset) => sum + asset.populationServed),
        openGrievances: _grievances.where((grievance) {
          final asset = linkedAsset(grievance);
          return asset?.wardNumber == ward &&
              grievance.status != GrievanceStatus.resolved;
        }).length,
      );
    }).toList();
  }

  static const Map<AssetCategory, String> _primaryMaterialNames = {
    AssetCategory.water: 'PVC Pipe 110mm',
    AssetCategory.power: 'Copper Cable 4mm',
    AssetCategory.roads: 'Bitumen Mix VG-30',
    AssetCategory.sanitation: 'RCC Pipe 300mm',
    AssetCategory.solar: 'Solar Panel 335W',
    AssetCategory.schools: 'Roofing Sheet',
    AssetCategory.bridges: 'Steel Rebar 12mm',
  };

  RepairEstimate get repairEstimate => _estimateForAssets(
        analysisAssets.where((asset) => asset.isDamaged),
      );

  /// Automated repair cost for a single clicked asset.
  ///
  /// Operational assets return [RepairEstimate.empty]; damaged assets reuse the
  /// same material, quantity and budget-model rules as the ward-wide estimate.
  RepairEstimate estimateForAsset(Asset asset) {
    if (!asset.isDamaged) return RepairEstimate.empty;
    return _estimateForAssets([asset]);
  }

  RepairEstimate _estimateForAssets(Iterable<Asset> assets) {
    final accumulators = <String, _EstimateAccumulator>{};
    var damagedCount = 0;

    for (final asset in assets) {
      if (!asset.isDamaged) continue;
      damagedCount += 1;
      final item = _primaryMaterialFor(asset.category);
      if (item == null) continue;
      final quantity = asset.condition == AssetCondition.criticalFailure ? 30 : 12;
      final accumulator = accumulators.putIfAbsent(
        item.id,
        () => _EstimateAccumulator(
          materialName: item.materialName,
          category: item.category,
          unit: item.unitMetric.shortLabel,
          unitCost: item.unitCostInr,
        ),
      );
      accumulator.quantity += quantity;
      accumulator.assetCount += 1;
    }

    final lineItems = accumulators.values
        .map((accumulator) => RepairLineItem(
              materialName: accumulator.materialName,
              category: accumulator.category,
              unit: accumulator.unit,
              quantity: accumulator.quantity,
              unitCost: accumulator.unitCost,
              assetCount: accumulator.assetCount,
            ))
        .toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));

    final subtotal = lineItems.fold(0.0, (sum, item) => sum + item.amount);
    final labour = _labourEnabled ? subtotal * _labourPct / 100 : 0.0;
    final contingency =
        _contingencyEnabled ? subtotal * _contingencyPct / 100 : 0.0;
    final emergency =
        _emergencyEnabled ? subtotal * _emergencyPct / 100 : 0.0;
    final gst = _gstEnabled
        ? (subtotal + labour + contingency + emergency) * _gstPct / 100
        : 0.0;

    return RepairEstimate(
      lineItems: lineItems,
      damagedAssets: damagedCount,
      materialsSubtotal: subtotal,
      labour: labour,
      contingency: contingency,
      gst: gst,
      emergency: emergency,
    );
  }

  InventoryItem? _primaryMaterialFor(AssetCategory category) {
    final preferredName = _primaryMaterialNames[category];
    final preferred = _inventory
        .where((item) => item.materialName == preferredName)
        .firstOrNull;
    if (preferred != null) return preferred;
    final inCategory =
        _inventory.where((item) => item.category == category.label).toList();
    if (inCategory.isNotEmpty) {
      inCategory.sort((a, b) => a.unitCostInr.compareTo(b.unitCostInr));
      return inCategory.first;
    }
    return _inventory.firstOrNull;
  }

  List<PriorityAsset> get priorityAssets {
    final scored = analysisAssets.map((asset) {
      final linkedOpen = _grievances.where((grievance) {
        return grievance.assetId == asset.id &&
            grievance.status != GrievanceStatus.resolved;
      }).length;

      final conditionWeight = switch (asset.condition) {
        AssetCondition.criticalFailure => 55.0,
        AssetCondition.needsRepair => 28.0,
        AssetCondition.operational => 6.0,
      };
      final populationWeight =
          (asset.populationServed / 120).clamp(0.0, 25.0);
      final grievanceWeight = (linkedOpen * 7.0).clamp(0.0, 20.0);
      final score =
          (conditionWeight + populationWeight + grievanceWeight).clamp(0.0, 100.0);

      return PriorityAsset(
        asset: asset,
        score: score,
        conditionWeight: conditionWeight,
        populationWeight: populationWeight,
        grievanceWeight: grievanceWeight,
        openGrievances: linkedOpen,
      );
    }).toList();

    final damagedOnly =
        scored.where((entry) => entry.asset.isDamaged).toList();
    final pool = damagedOnly.isNotEmpty ? damagedOnly : scored;
    pool.sort((a, b) => b.score.compareTo(a.score));
    return pool.take(8).toList();
  }

  List<ChartPoint> get categoryHealthChart {
    return AssetCategory.values.map((category) {
      final categoryAssets =
          analysisAssets.where((asset) => asset.category == category).toList();
      final damaged = categoryAssets.where((asset) => asset.isDamaged).length;
      return ChartPoint(
        label: category.label,
        value: categoryAssets.length.toDouble(),
        secondary: damaged.toDouble(),
      );
    }).toList();
  }

  List<ChartPoint> get grievanceInflowChart {
    final now = DateTime.now();
    return List.generate(7, (index) {
      final day = now.subtract(Duration(days: 6 - index));
      final count = _grievances.where((grievance) {
        return grievance.createdAt.year == day.year &&
            grievance.createdAt.month == day.month &&
            grievance.createdAt.day == day.day;
      }).length;
      return ChartPoint(
        label: '${day.day}/${day.month}',
        value: count.toDouble(),
      );
    });
  }

  String get executiveInsight {
    if (_assets.isEmpty) {
      return 'No assets have been registered yet. Add the first asset from the map toolbar to begin building the village registry.';
    }
    final topWard = [...wardStats]..sort((a, b) => b.riskIndex.compareTo(a.riskIndex));
    final worstWard = topWard.first;
    final estimate = repairEstimate;
    final category = categoryHealthChart
        .where((point) => point.secondary > 0)
        .fold<ChartPoint?>(
          null,
          (current, point) =>
              current == null || point.secondary > current.secondary ? point : current,
        );

    final buffer = StringBuffer();
    buffer.write(
      '$criticalCount critical and $needsRepairCount repair-stage assets require attention across ${wardNumbers.length} wards. ',
    );
    if (category != null) {
      buffer.write(
        '${category.label} carries the largest damage load (${category.secondary.toInt()} assets). ',
      );
    }
    buffer.write(
      'Ward ${worstWard.wardNumber} is the highest-risk ward (risk index ${worstWard.riskIndex.toStringAsFixed(0)}/100). ',
    );
    buffer.write(
      'The current ${_budgetLabel()} estimate is ₹${_formatCrore(estimate.total)} for ${estimate.damagedAssets} damaged assets, with $openGrievanceCount open citizen tickets. ',
    );
    buffer.write(
      'Prioritise Ward ${worstWard.wardNumber} and clear the ${grievanceSummary.overdue} SLA-breached tickets this week.',
    );
    return buffer.toString();
  }

  String _budgetLabel() {
    final parts = <String>[];
    if (_labourEnabled) parts.add('labour');
    if (_contingencyEnabled) parts.add('contingency');
    if (_gstEnabled) parts.add('GST');
    if (_emergencyEnabled) parts.add('emergency');
    return parts.isEmpty ? 'materials-only' : parts.join(' + ');
  }

  String _formatCrore(double value) {
    if (value >= 10000000) return '${(value / 10000000).toStringAsFixed(2)} Cr';
    if (value >= 100000) return '${(value / 100000).toStringAsFixed(2)} L';
    return value.toStringAsFixed(0);
  }

  String _cleanError(Object error) {
    final text = error.toString();
    return text.replaceFirst('Exception: ', '');
  }
}

class _EstimateAccumulator {
  _EstimateAccumulator({
    required this.materialName,
    required this.category,
    required this.unit,
    required this.unitCost,
  });

  final String materialName;
  final String category;
  final String unit;
  final double unitCost;
  int quantity = 0;
  int assetCount = 0;
}
