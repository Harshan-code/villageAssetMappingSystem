import 'package:flutter/material.dart';

/// The seven infrastructure categories tracked by the village asset registry.
enum AssetCategory {
  water('Water', Icons.water_drop_rounded, Color(0xFF0284C7), Color(0xFFF0F9FF)),
  power('Power', Icons.bolt_rounded, Color(0xFFD97706), Color(0xFFFFFBEB)),
  roads('Roads', Icons.add_road_rounded, Color(0xFF475569), Color(0xFFF8FAFC)),
  sanitation('Sanitation', Icons.cleaning_services_rounded, Color(0xFF0D9488), Color(0xFFF0FDFA)),
  solar('Solar', Icons.solar_power_rounded, Color(0xFFEA580C), Color(0xFFFFF7ED)),
  schools('Schools', Icons.school_rounded, Color(0xFF7C3AED), Color(0xFFF5F3FF)),
  bridges('Bridges', Icons.architecture_rounded, Color(0xFF4F46E5), Color(0xFFEEF2FF));

  const AssetCategory(this.label, this.icon, this.color, this.tint);

  final String label;
  final IconData icon;
  final Color color;
  final Color tint;

  static AssetCategory fromLabel(String value) {
    final normalized = value.trim().toLowerCase();
    return AssetCategory.values.firstWhere(
      (category) => category.label.toLowerCase() == normalized,
      orElse: () => AssetCategory.water,
    );
  }
}

/// Physical condition of an asset.
enum AssetCondition {
  operational('Operational', 'Healthy', Color(0xFF059669), Color(0xFFECFDF5)),
  needsRepair('Needs Repair', 'Attention', Color(0xFFD97706), Color(0xFFFFFBEB)),
  criticalFailure('Critical Failure', 'Emergency', Color(0xFFE11D48), Color(0xFFFFF1F2));

  const AssetCondition(this.label, this.shortLabel, this.color, this.tint);

  final String label;
  final String shortLabel;
  final Color color;
  final Color tint;

  bool get isDamaged => this != AssetCondition.operational;

  static AssetCondition fromLabel(String value) {
    final normalized = value.trim().toLowerCase();
    return AssetCondition.values.firstWhere(
      (condition) => condition.label.toLowerCase() == normalized,
      orElse: () => AssetCondition.operational,
    );
  }
}

/// Workflow states for citizen grievances.
enum GrievanceStatus {
  pending('Pending', 'Awaiting triage', Color(0xFFD97706), Color(0xFFFFFBEB)),
  inProgress('In Progress', 'Field team assigned', Color(0xFF0284C7), Color(0xFFF0F9FF)),
  resolved('Resolved', 'Closed & verified', Color(0xFF059669), Color(0xFFECFDF5));

  const GrievanceStatus(this.label, this.description, this.color, this.tint);

  final String label;
  final String description;
  final Color color;
  final Color tint;

  static GrievanceStatus fromLabel(String value) {
    final normalized = value.trim().toLowerCase();
    return GrievanceStatus.values.firstWhere(
      (status) => status.label.toLowerCase() == normalized,
      orElse: () => GrievanceStatus.pending,
    );
  }
}

/// Government price-registry units.
enum UnitMetric {
  meters('meters', 'm', Icons.straighten_rounded),
  bags('bags', 'bag', Icons.inventory_2_rounded),
  liters('liters', 'L', Icons.water_drop_outlined),
  pieces('pieces', 'pc', Icons.category_rounded);

  const UnitMetric(this.label, this.shortLabel, this.icon);

  final String label;
  final String shortLabel;
  final IconData icon;

  static UnitMetric fromLabel(String value) {
    final normalized = value.trim().toLowerCase();
    return UnitMetric.values.firstWhere(
      (unit) => unit.label.toLowerCase() == normalized,
      orElse: () => UnitMetric.pieces,
    );
  }
}

enum AppRole { admin, citizen }

enum AdminTab {
  map('Map', Icons.map_rounded),
  analysis('Analysis', Icons.insights_rounded),
  inventory('Inventory', Icons.inventory_2_rounded),
  grievances('Grievances', Icons.notifications_active_rounded);

  const AdminTab(this.label, this.icon);

  final String label;
  final IconData icon;
}

enum MapBaseLayer {
  standard('Standard', 'Street map with village labels', Icons.map_outlined),
  satellite('Satellite', 'High-resolution aerial imagery', Icons.satellite_alt_rounded),
  heatmap('Heatmap', 'Population pressure by asset', Icons.local_fire_department_rounded),
  coverage('Coverage Radius', 'Service reach of each asset', Icons.radar_rounded);

  const MapBaseLayer(this.label, this.description, this.icon);

  final String label;
  final String description;
  final IconData icon;
}

/// Tools shown on the floating geospatial toolbar.
enum MapTool {
  settings('Settings', Icons.tune_rounded),
  layers('Layers', Icons.layers_rounded),
  categories('Category Filter', Icons.filter_alt_rounded),
  editAsset('Edit Asset', Icons.edit_location_alt_rounded),
  addAsset('Add Asset', Icons.add_location_alt_rounded),
  measure('Spatial Measurement', Icons.straighten_rounded),
  search('Search / Quick Jump', Icons.search_rounded);

  const MapTool(this.label, this.icon);

  final String label;
  final IconData icon;
}

enum StockFilter {
  all('All stock', Icons.inventory_rounded),
  inStock('In stock', Icons.check_circle_outline_rounded),
  lowStock('Low stock', Icons.warning_amber_rounded),
  outOfStock('Out of stock', Icons.remove_shopping_cart_rounded);

  const StockFilter(this.label, this.icon);

  final String label;
  final IconData icon;
}

enum SortDirection { ascending, descending }

enum InventorySortField { name, category, cost, stock }
