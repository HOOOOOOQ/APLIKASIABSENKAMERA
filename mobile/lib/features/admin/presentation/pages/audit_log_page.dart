import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/glass_scaffold.dart';
import '../../../../core/widgets/manga_empty_state.dart';
import '../../../../core/widgets/mascot_widget.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../../auth/domain/entities/user.dart';
import '../../../auth/presentation/utils/role_label.dart';
import '../../domain/entities/audit_log.dart';
import '../providers/admin_providers.dart';
import '../widgets/admin_widgets.dart';

/// Daftar audit log — aktivitas penting yang dicatat server (terbaru dulu).
class AuditLogPage extends ConsumerWidget {
  const AuditLogPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final query = ref.watch(auditLogFilterProvider);
    final logsAsync = ref.watch(auditLogsProvider);
    final actionsAsync = ref.watch(auditActionsProvider);
    final filter = ref.read(auditLogFilterProvider.notifier);

    return GlassScaffold(
      appBar: GlassAppBar(title: l10n.auditLog),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: actionsAsync.when(
              data: (actions) => ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(l10n.allActions),
                      selected: query.action.isEmpty,
                      onSelected: (_) => filter.setAction(''),
                    ),
                  ),
                  for (final action in actions)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(action),
                        selected: query.action == action,
                        onSelected: (_) => filter.setAction(action),
                      ),
                    ),
                ],
              ),
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: ShimmerBox(height: 36),
              ),
              error: (_, _) => const SizedBox.shrink(),
            ),
          ),
          Expanded(
            child: logsAsync.when(
              data: (page) {
                if (page.items.isEmpty) {
                  return MangaEmptyState(
                    title: l10n.noAuditLogs,
                    message: l10n.noAuditLogsDesc,
                    mood: MascotMood.surprised,
                  );
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                  children: [
                    for (final log in page.items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _AuditTile(log: log),
                      ),
                    PaginationBar(
                      page: page.page,
                      totalPages: page.totalPages,
                      onPrevious: page.hasPrevious
                          ? () => filter.setPage(page.page - 1)
                          : null,
                      onNext: page.hasNext
                          ? () => filter.setPage(page.page + 1)
                          : null,
                    ),
                  ],
                );
              },
              loading: () => const ShimmerListPlaceholder(),
              error: (error, _) => MangaEmptyState(
                title: l10n.auditLog,
                message: error is Failure ? error.message : error.toString(),
                mood: MascotMood.sad,
                actionLabel: l10n.retry,
                onAction: () => ref.invalidate(auditLogsProvider),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AuditTile extends StatelessWidget {
  const _AuditTile({required this.log});

  final AuditLog log;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;

    final actorName = (log.actorName?.isNotEmpty ?? false)
        ? log.actorName!
        : l10n.systemActor;
    final actorRole = log.actorRole == null
        ? null
        : UserRole.fromString(log.actorRole).label(l10n);

    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.violet.withValues(alpha: 0.16),
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  size: 20,
                  color: AppColors.violet,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  log.action,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                Formatters.dateTime(log.createdAt, locale),
                style: theme.textTheme.labelSmall,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            actorRole == null
                ? '${l10n.byActor}: $actorName'
                : '${l10n.byActor}: $actorName • $actorRole',
            style: theme.textTheme.bodySmall,
          ),
          if (log.targetLabel != null && log.targetLabel!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(log.targetLabel!, style: theme.textTheme.bodyMedium),
            ),
          if (log.ipAddress != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(log.ipAddress!, style: theme.textTheme.labelSmall),
            ),
        ],
      ),
    );
  }
}
