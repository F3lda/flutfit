class AuditLog {
  final int? id;
  final DateTime timestamp;
  final String actor;
  final String action;
  final String entityType;
  final String entityId;
  final String? details;

  const AuditLog({
    this.id,
    required this.timestamp,
    required this.actor,
    required this.action,
    required this.entityType,
    required this.entityId,
    this.details,
  });
}

/// Types of auditable actions.
enum AuditAction {
  create('CREATE'),
  update('UPDATE'),
  delete('DELETE');

  const AuditAction(this.label);
  final String label;
}
