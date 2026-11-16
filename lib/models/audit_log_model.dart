/// An immutable administrative audit entry stored in `public.audit_logs`.
class AuditLog {
  const AuditLog({
    required this.id,
    required this.adminId,
    required this.actionType,
    required this.timestamp,
  });

  final String id;
  final String adminId;
  final String actionType;
  final DateTime timestamp;

  factory AuditLog.fromJson(Map<String, dynamic> json) {
    return AuditLog(
      id: json['id']?.toString() ?? '',
      adminId: json['admin_id']?.toString() ?? '',
      actionType: json['action_type']?.toString() ?? '',
      timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson({bool includeId = true}) {
    return {
      if (includeId) 'id': id,
      'admin_id': adminId,
      'action_type': actionType,
      'timestamp': timestamp.toUtc().toIso8601String(),
    };
  }
}
