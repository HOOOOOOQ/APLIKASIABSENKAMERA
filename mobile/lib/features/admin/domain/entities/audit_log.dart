/// Satu entri audit log — aktivitas penting yang dicatat server.
class AuditLog {
  const AuditLog({
    required this.id,
    required this.action,
    required this.createdAt,
    this.actorId,
    this.actorName,
    this.actorRole,
    this.targetType,
    this.targetId,
    this.targetLabel,
    this.metadata,
    this.ipAddress,
  });

  final String id;
  final String action;
  final DateTime createdAt;
  final String? actorId;
  final String? actorName;
  final String? actorRole;
  final String? targetType;
  final String? targetId;
  final String? targetLabel;
  final Map<String, dynamic>? metadata;
  final String? ipAddress;
}
