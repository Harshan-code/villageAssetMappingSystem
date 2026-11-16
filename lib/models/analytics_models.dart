import 'asset_model.dart';
import 'enums.dart';

/// One material requirement in the automated repair-cost estimate.
class RepairLineItem {
  const RepairLineItem({
    required this.materialName,
    required this.category,
    required this.unit,
    required this.quantity,
    required this.unitCost,
    required this.assetCount,
  });

  final String materialName;
  final String category;
  final String unit;
  final int quantity;
  final double unitCost;
  final int assetCount;

  double get amount => quantity * unitCost;
}

/// Fully calculated repair estimate, including budget-model toggles.
class RepairEstimate {
  const RepairEstimate({
    required this.lineItems,
    required this.damagedAssets,
    required this.materialsSubtotal,
    required this.labour,
    required this.contingency,
    required this.gst,
    required this.emergency,
  });

  final List<RepairLineItem> lineItems;
  final int damagedAssets;
  final double materialsSubtotal;
  final double labour;
  final double contingency;
  final double gst;
  final double emergency;

  double get total =>
      materialsSubtotal + labour + contingency + gst + emergency;

  bool get isEmpty => lineItems.isEmpty;

  static const empty = RepairEstimate(
    lineItems: [],
    damagedAssets: 0,
    materialsSubtotal: 0,
    labour: 0,
    contingency: 0,
    gst: 0,
    emergency: 0,
  );
}

/// Aggregated risk metrics for a single ward.
class WardStat {
  const WardStat({
    required this.wardNumber,
    required this.assetCount,
    required this.criticalCount,
    required this.needsRepairCount,
    required this.populationServed,
    required this.openGrievances,
  });

  final int wardNumber;
  final int assetCount;
  final int criticalCount;
  final int needsRepairCount;
  final int populationServed;
  final int openGrievances;

  int get damagedCount => criticalCount + needsRepairCount;

  double get riskIndex {
    if (assetCount == 0) return 0;
    final weighted = criticalCount * 1.0 + needsRepairCount * 0.5;
    return ((weighted / assetCount) * 100).clamp(0, 100);
  }
}

/// An asset scored and ordered for the administrative resolution queue.
class PriorityAsset {
  const PriorityAsset({
    required this.asset,
    required this.score,
    required this.conditionWeight,
    required this.populationWeight,
    required this.grievanceWeight,
    required this.openGrievances,
  });

  final Asset asset;
  final double score;
  final double conditionWeight;
  final double populationWeight;
  final double grievanceWeight;
  final int openGrievances;

  String get riskBand {
    if (score >= 80) return 'Severe';
    if (score >= 60) return 'High';
    if (score >= 40) return 'Moderate';
    return 'Watch';
  }
}

/// Status counts used by the grievances sidebar and KPI strip.
class GrievanceSummary {
  const GrievanceSummary({
    required this.pending,
    required this.inProgress,
    required this.resolved,
    required this.overdue,
    required this.avgUrgency,
  });

  final int pending;
  final int inProgress;
  final int resolved;
  final int overdue;
  final double avgUrgency;

  int get total => pending + inProgress + resolved;
  int get open => pending + inProgress;

  double get resolutionRate => total == 0 ? 0 : (resolved / total) * 100;

  static const empty = GrievanceSummary(
    pending: 0,
    inProgress: 0,
    resolved: 0,
    overdue: 0,
    avgUrgency: 0,
  );
}

/// Simple chart point used by the ward/category charts.
class ChartPoint {
  const ChartPoint({required this.label, required this.value, this.secondary = 0});

  final String label;
  final double value;
  final double secondary;
}

/// Material group summary used by the inventory sidebar.
class MaterialGroup {
  const MaterialGroup({
    required this.name,
    required this.count,
    required this.value,
  });

  final String name;
  final int count;
  final double value;
}

extension CategoryAnalytics on Iterable<Asset> {
  int countFor(AssetCategory category) =>
      where((asset) => asset.category == category).length;

  int countForCondition(AssetCondition condition) =>
      where((asset) => asset.condition == condition).length;
}
