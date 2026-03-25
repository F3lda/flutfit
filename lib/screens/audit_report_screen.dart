import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/audit_log.dart';
import '../providers/providers.dart';

class AuditReportScreen extends ConsumerStatefulWidget {
  const AuditReportScreen({super.key});

  @override
  ConsumerState<AuditReportScreen> createState() => _AuditReportScreenState();
}

class _AuditReportScreenState extends ConsumerState<AuditReportScreen> {
  String? _filterAction;
  String? _filterEntityType;

  @override
  Widget build(BuildContext context) {
    final logsAsync = ref.watch(auditLogsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Audit Reports'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(auditLogsProvider),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter chips
          _buildFilterBar(theme),
          const Divider(height: 1),

          // Log list
          Expanded(
            child: logsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err')),
              data: (logs) {
                final filtered = _applyFilters(logs);
                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.assignment_outlined,
                            size: 64, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        Text(
                          'No audit entries yet',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Complete a workout to see changes here.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
                  itemBuilder: (context, index) =>
                      _AuditLogTile(log: filtered[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(ThemeData theme) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Text('Filter:', style: theme.textTheme.labelLarge),
          const SizedBox(width: 8),
          // Action filters
          ...[null, 'CREATE', 'UPDATE', 'DELETE'].map((action) {
            final selected = _filterAction == action;
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: FilterChip(
                label: Text(action ?? 'All actions'),
                selected: selected,
                onSelected: (_) => setState(() =>
                    _filterAction = selected ? null : action),
              ),
            );
          }),
          const SizedBox(width: 8),
          // Entity type filters
          ...[null, 'WorkoutSession', 'RepData'].map((entity) {
            final selected = _filterEntityType == entity;
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: FilterChip(
                label: Text(entity ?? 'All types'),
                selected: selected,
                onSelected: (_) => setState(() =>
                    _filterEntityType = selected ? null : entity),
              ),
            );
          }),
        ],
      ),
    );
  }

  List<AuditLog> _applyFilters(List<AuditLog> logs) {
    return logs.where((log) {
      if (_filterAction != null && log.action != _filterAction) return false;
      if (_filterEntityType != null && log.entityType != _filterEntityType) {
        return false;
      }
      return true;
    }).toList();
  }
}

class _AuditLogTile extends StatelessWidget {
  final AuditLog log;

  const _AuditLogTile({required this.log});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: _actionColor.withAlpha(30),
        child: Icon(_actionIcon, color: _actionColor, size: 20),
      ),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: _actionColor.withAlpha(25),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              log.action,
              style: theme.textTheme.labelSmall?.copyWith(
                color: _actionColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            log.entityType,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (log.details != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(log.details!, maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
          const SizedBox(height: 2),
          Row(
            children: [
              Icon(Icons.person_outline, size: 12, color: Colors.grey.shade500),
              const SizedBox(width: 4),
              Text(
                log.actor,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.grey.shade500,
                ),
              ),
              const SizedBox(width: 12),
              Icon(Icons.access_time, size: 12, color: Colors.grey.shade500),
              const SizedBox(width: 4),
              Text(
                _formatTimestamp(log.timestamp),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.grey.shade500,
                ),
              ),
            ],
          ),
        ],
      ),
      isThreeLine: log.details != null,
    );
  }

  Color get _actionColor => switch (log.action) {
        'CREATE' => Colors.green,
        'UPDATE' => Colors.orange,
        'DELETE' => Colors.red,
        _ => Colors.grey,
      };

  IconData get _actionIcon => switch (log.action) {
        'CREATE' => Icons.add_circle_outline,
        'UPDATE' => Icons.edit_outlined,
        'DELETE' => Icons.delete_outline,
        _ => Icons.info_outline,
      };

  String _formatTimestamp(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';

    final date = '${dt.day}.${dt.month}.${dt.year}';
    final time = '${dt.hour.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')}';
    return '$date $time';
  }
}
