import 'enums.dart';

/// An official government material price stored in `public.inventory_prices`.
class InventoryItem {
  const InventoryItem({
    required this.id,
    required this.materialName,
    required this.category,
    required this.unitMetric,
    required this.unitCostInr,
    required this.stockQuantity,
  });

  final String id;
  final String materialName;

  /// Material group, e.g. "Water Infrastructure", "Power", "Roads".
  final String category;
  final UnitMetric unitMetric;
  final double unitCostInr;
  final int stockQuantity;

  double get stockValue => unitCostInr * stockQuantity;

  bool isLowStock(double threshold) =>
      stockQuantity > 0 && stockQuantity <= threshold;

  bool get isOutOfStock => stockQuantity <= 0;

  InventoryItem copyWith({
    String? id,
    String? materialName,
    String? category,
    UnitMetric? unitMetric,
    double? unitCostInr,
    int? stockQuantity,
  }) {
    return InventoryItem(
      id: id ?? this.id,
      materialName: materialName ?? this.materialName,
      category: category ?? this.category,
      unitMetric: unitMetric ?? this.unitMetric,
      unitCostInr: unitCostInr ?? this.unitCostInr,
      stockQuantity: stockQuantity ?? this.stockQuantity,
    );
  }

  factory InventoryItem.fromJson(Map<String, dynamic> json) {
    return InventoryItem(
      id: json['id']?.toString() ?? '',
      materialName: json['material_name']?.toString() ?? 'Unknown material',
      category: json['category']?.toString() ?? 'General',
      unitMetric: UnitMetric.fromLabel(json['unit_metric']?.toString() ?? 'pieces'),
      unitCostInr: (json['unit_cost_inr'] as num?)?.toDouble() ?? 0,
      stockQuantity: (json['stock_quantity'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson({bool includeId = true}) {
    return {
      if (includeId) 'id': id,
      'material_name': materialName,
      'category': category,
      'unit_metric': unitMetric.label,
      'unit_cost_inr': unitCostInr,
      'stock_quantity': stockQuantity,
    };
  }

  @override
  bool operator ==(Object other) => other is InventoryItem && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
