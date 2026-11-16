import 'enums.dart';

/// A citizen complaint stored in `public.grievances`.
class Grievance {
  const Grievance({
    required this.id,
    required this.citizenName,
    required this.contactNumber,
    required this.description,
    required this.status,
    required this.urgencyScore,
    required this.createdAt,
    this.assetId,
    this.photoUrl,
  });

  final String id;
  final String? assetId;
  final String citizenName;
  final String contactNumber;
  final String description;
  final String? photoUrl;
  final GrievanceStatus status;
  final int urgencyScore;
  final DateTime createdAt;

  String get ticketCode {
    final compact = id.replaceAll('-', '');
    final tail = compact.length >= 6 ? compact.substring(compact.length - 6) : compact;
    return 'GRV-${tail.toUpperCase()}';
  }

  int get ageDays {
    final difference = DateTime.now().difference(createdAt).inDays;
    return difference < 0 ? 0 : difference;
  }

  bool get isOverdue => status != GrievanceStatus.resolved && ageDays >= 5;

  bool get hasPhoto => photoUrl != null && photoUrl!.trim().isNotEmpty;

  Grievance copyWith({
    String? id,
    String? assetId,
    String? citizenName,
    String? contactNumber,
    String? description,
    String? photoUrl,
    GrievanceStatus? status,
    int? urgencyScore,
    DateTime? createdAt,
  }) {
    return Grievance(
      id: id ?? this.id,
      assetId: assetId ?? this.assetId,
      citizenName: citizenName ?? this.citizenName,
      contactNumber: contactNumber ?? this.contactNumber,
      description: description ?? this.description,
      photoUrl: photoUrl ?? this.photoUrl,
      status: status ?? this.status,
      urgencyScore: urgencyScore ?? this.urgencyScore,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory Grievance.fromJson(Map<String, dynamic> json) {
    return Grievance(
      id: json['id']?.toString() ?? '',
      assetId: json['asset_id']?.toString(),
      citizenName: json['citizen_name']?.toString() ?? 'Anonymous citizen',
      contactNumber: json['contact_number']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      photoUrl: json['photo_url']?.toString(),
      status: GrievanceStatus.fromLabel(json['status']?.toString() ?? 'Pending'),
      urgencyScore: (json['urgency_score'] as num?)?.toInt() ?? 1,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson({bool includeId = true}) {
    return {
      if (includeId) 'id': id,
      'asset_id': assetId,
      'citizen_name': citizenName,
      'contact_number': contactNumber,
      'description': description,
      'photo_url': photoUrl,
      'status': status.label,
      'urgency_score': urgencyScore,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  @override
  bool operator ==(Object other) => other is Grievance && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
