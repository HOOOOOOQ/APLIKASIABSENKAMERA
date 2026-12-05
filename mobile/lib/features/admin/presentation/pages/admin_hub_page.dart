import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/glass_dialog.dart';
import '../../../../core/widgets/glass_scaffold.dart';
import '../../../../core/widgets/manga_empty_state.dart';
import '../../../../core/widgets/mascot_widget.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/permissions.dart';
import '../providers/admin_providers.dart';

/// Panel admin — daftar fitur yang boleh diakses sesuai permission role.
class AdminHubPage extends ConsumerWidget {
  const AdminHubPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final permissions = ref.watch(currentPermissionsProvider);

    final canUsers = permissions.contains(Permission.usersRead);
    final canReports = permissions.contains(Permission.reportsAll) ||
        permissions.contains(Permission.reportsClass);
    final canAudit = permissions.contains(Permission.auditRead);
    final canDashboard =
        permissions.intersection(AdminAccess.schoolLevel).isNotEmpty;

    return GlassScaffold(
      appBar: GlassAppBar(title: l10n.adminPanel),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          if (canDashboard) ...[
            SectionHeader(title: l10n.schoolOverview),
            const _DashboardSection(),
            const SizedBox(height: 24),
          ],
          if (canUsers || canReports || canAudit)
            GlassCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  if (canUsers)
                    GlassListTile(
                      icon: Icons.group_outlined,
                      title: l10n.users,
                      subtitle: l10n.usersDesc,
                      iconColor: AppColors.blue,
                      onTap: () => context.push('/admin/users'),
                    ),
                  if (canReports)
                    GlassListTile(
                      icon: Icons.assessment_outlined,
                      title: l10n.reports,
                      subtitle: l10n.reportsDesc,
                      iconColor: AppColors.mint,
                      onTap: () => context.push('/admin/reports'),
                    ),
                  if (canAudit)
                    GlassListTile(
                      icon: Icons.history_rounded,
                      title: l10n.auditLog,
                      subtitle: l10n.auditLogDesc,
                      iconColor: AppColors.violet,
                      onTap: () => context.push('/admin/audit-logs'),
                    ),
                ],
              ),
            )
          else
            MangaEmptyState(
              title: l10n.noAdminAccess,
              message: l10n.noAdminAccessDesc,
              mood: MascotMood.sad,
            ),
        ],
      ),
    );
  }
}

class _DashboardSection extends ConsumerWidget {
  const _DashboardSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final dashboardAsync = ref.watch(dashboardProvider);

    return dashboardAsync.when(
      data: (data) => _DashboardGrid(data: data),
      loading: () => const ShimmerBox(height: 150, borderRadius: 20),
      error: (error, _) => GlassCard(
        child: Row(
          children: [
            Expanded(
              child: Text(
                error is Failure ? error.message : error.toString(),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            IconButton(
              onPressed: () => ref.invalidate(dashboardProvider),
              icon: const Icon(Icons.refresh_rounded),
              tooltip: l10n.retry,
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardGrid extends StatelessWidget {
  const _DashboardGrid({required this.data});

  final DashboardSummary data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tiles = <(IconData, String, String, Color)>[
      (
        Icons.people_alt_rounded,
        l10n.totalAccounts,
        '${data.users.total}',
        AppColors.violet,
      ),
      (
        Icons.hourglass_top_rounded,
        l10n.pendingAccounts,
        '${data.users.pending}',
        AppColors.amber,
      ),
      (
        Icons.school_outlined,
        l10n.activeClasses,
        '${data.classes}',
        AppColors.blue,
      ),
      (
        Icons.menu_book_rounded,
        l10n.subjects,
        '${data.subjects}',
        AppColors.pink,
      ),
      (
        Icons.fact_check_outlined,
        l10n.todayAttendance,
        '${data.attendanceToday.total}',
        AppColors.mint,
      ),
    ];
    final tileWidth = (MediaQuery.sizeOf(context).width - 40 - 12) / 2;

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final tile in tiles)
          SizedBox(
            width: tileWidth,
            child: _StatTile(
              icon: tile.$1,
              label: tile.$2,
              value: tile.$3,
              color: tile.$4,
            ),
          ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.18),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(height: 10),
          Text(value, style: theme.textTheme.headlineMedium),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
