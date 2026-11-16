import 'package:latlong2/latlong.dart';

import 'enums.dart';

/// A physical village infrastructure asset stored in `public.assets`.
class Asset {
  const Asset({
    required this.id,
    required this.name,
    required this.category,
    required this.condition,
    required this.latitude,
    required this.longitude,
    required this.wardNumber,
    required this.populationServed,
    required this.createdAt,
  });

  final String id;
  final String name;
  final AssetCategory category;
  final AssetCondition condition;
  final double latitude;
  final double longitude;
  final int wardNumber;
  final int populationServed;
  final DateTime createdAt;

  LatLng get position => LatLng(latitude, longitude);

  bool get isDamaged => condition.isDamaged;

  Asset copyWith({
    String? id,
    String? name,
    AssetCategory? category,
    AssetCondition? condition,
    double? latitude,
    double? longitude,
    int? wardNumber,
    int? populationServed,
    DateTime? createdAt,
  }) {
    return Asset(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      condition: condition ?? this.condition,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      wardNumber: wardNumber ?? this.wardNumber,
      populationServed: populationServed ?? this.populationServed,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory Asset.fromJson(Map<String, dynamic> json) {
    return Asset(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unnamed asset',
      category: AssetCategory.fromLabel(json['category']?.toString() ?? 'Water'),
      condition: AssetCondition.fromLabel(json['condition']?.toString() ?? 'Operational'),
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
      wardNumber: (json['ward_number'] as num?)?.toInt() ?? 1,
      populationServed: (json['population_served'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson({bool includeId = true}) {
    return {
      if (includeId) 'id': id,
      'name': name,
      'category': category.label,
      'condition': condition.label,
      'latitude': latitude,
      'longitude': longitude,
      'ward_number': wardNumber,
      'population_served': populationServed,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  @override
  bool operator ==(Object other) => other is Asset && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
