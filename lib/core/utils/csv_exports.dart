import 'package:csv/csv.dart';

import '../../models/analytics_models.dart';
import '../../models/asset_model.dart';
import '../../models/grievance_model.dart';
import '../../models/inventory_model.dart';

/// Builds CSV payloads for registry, estimate and grievance exports.
class CsvExports {
  const CsvExports._();

  static String repairEstimate(RepairEstimate estimate) {
    final rows = <List<dynamic>>[
      [
        'Material',
        'Category',
        'Unit',
        'Quantity',
        'Unit cost (INR)',
        'Amount (INR)',
        'Damaged assets',
      ],
      ...estimate.lineItems.map(
        (item) => [
          item.materialName,
          item.category,
          item.unit,
          item.quantity,
          item.unitCost.toStringAsFixed(2),
          item.amount.toStringAsFixed(2),
          item.assetCount,
        ],
      ),
      <dynamic>[],
      ['Materials subtotal', '', '', '', '', estimate.materialsSubtotal.toStringAsFixed(2), ''],
      ['Labour & deployment', '', '', '', '', estimate.labour.toStringAsFixed(2), ''],
      ['Contingency reserve', '', '', '', '', estimate.contingency.toStringAsFixed(2), ''],
      ['Emergency mobilisation', '', '', '', '', estimate.emergency.toStringAsFixed(2), ''],
      ['GST', '', '', '', '', estimate.gst.toStringAsFixed(2), ''],
      ['ESTIMATED TOTAL', '', '', '', '', estimate.total.toStringAsFixed(2), estimate.damagedAssets],
    ];
    return Csv().encode(rows);
  }

  static String inventory(List<InventoryItem> items) {
    final rows = <List<dynamic>>[
      [
        'material_name',
        'category',
        'unit_metric',
        'unit_cost_inr',
        'stock_quantity',
        'stock_value_inr',
      ],
      ...items.map(
        (item) => [
          item.materialName,
          item.category,
          item.unitMetric.label,
          item.unitCostInr.toStringAsFixed(2),
          item.stockQuantity,
          item.stockValue.toStringAsFixed(2),
        ],
      ),
    ];
    return Csv().encode(rows);
  }

  static String inventoryTemplate() {
    final rows = <List<dynamic>>[
      ['material_name', 'category', 'unit_metric', 'unit_cost_inr', 'stock_quantity'],
      ['PVC Pipe 110mm', 'Water', 'meters', '285.50', '120'],
      ['Bitumen Mix VG-30', 'Roads', 'bags', '640.00', '48'],
      ['Solar Panel 335W', 'Solar', 'pieces', '11800.00', '16'],
    ];
    return Csv().encode(rows);
  }

  static String assets(List<Asset> assets) {
    final rows = <List<dynamic>>[
      [
        'name',
        'category',
        'condition',
        'latitude',
        'longitude',
        'ward_number',
        'population_served',
        'created_at',
      ],
      ...assets.map(
        (asset) => [
          asset.name,
          asset.category.label,
          asset.condition.label,
          asset.latitude.toStringAsFixed(6),
          asset.longitude.toStringAsFixed(6),
          asset.wardNumber,
          asset.populationServed,
          asset.createdAt.toIso8601String(),
        ],
      ),
    ];
    return Csv().encode(rows);
  }

  static String grievances(
    List<Grievance> grievances, {
    Map<String, Asset> assetsById = const {},
  }) {
    final rows = <List<dynamic>>[
      [
        'ticket',
        'citizen_name',
        'contact_number',
        'asset',
        'description',
        'status',
        'urgency_score',
        'created_at',
        'photo_url',
      ],
      ...grievances.map(
        (grievance) => [
          grievance.ticketCode,
          grievance.citizenName,
          grievance.contactNumber,
          assetsById[grievance.assetId]?.name ?? 'Unlinked',
          grievance.description,
          grievance.status.label,
          grievance.urgencyScore,
          grievance.createdAt.toIso8601String(),
          grievance.photoUrl ?? '',
        ],
      ),
    ];
    return Csv().encode(rows);
  }
}
