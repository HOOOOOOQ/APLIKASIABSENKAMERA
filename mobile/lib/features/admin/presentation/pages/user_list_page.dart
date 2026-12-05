import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/glass_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_overlay.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/glass_button.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/glass_dialog.dart';
import '../../../../core/widgets/glass_scaffold.dart';
import '../../../../core/widgets/glass_text_field.dart';
import '../../../../core/widgets/manga_empty_state.dart';
import '../../../../core/widgets/mascot_widget.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../../auth/domain/entities/user.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/utils/role_label.dart';
import '../../../classes/presentation/providers/class_providers.dart';
import '../../domain/entities/user_status_action.dart';
import '../../domain/permissions.dart';
import '../providers/admin_providers.dart';
import '../utils/spreadsheet_flow.dart';
import '../widgets/admin_widgets.dart';
import '../widgets/import_summary_dialog.dart';

/// Daftar akun + persetujuan/penolakan/penangguhan oleh admin.
class UserListPage extends ConsumerStatefulWidget {
  const UserListPage({super.key});

  @override
  ConsumerState<UserListPage> createState() => _UserListPageState();
}

class _UserListPageState extends ConsumerState<UserListPage> {
  final _searchController = TextEditingController();

  /// Sedang memproses impor/ekspor Excel.
  bool _busy = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Menjalankan aksi impor/ekspor sambil menampilkan indikator sibuk.
  Future<void> _runBusy(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _onSpreadsheetSelected(String value) {
    switch (value) {
      case 'export':
        unawaited(_runBusy(_exportUsers));
      case 'import':
        unawaited(_runBusy(_importUsers));
      case 'template':
        unawaited(_runBusy(_downloadTemplate));
    }
  }

  Future<void> _exportUsers() async {
    final query = ref.read(userListFilterProvider);
    final search = query.search.trim();
    await downloadAndShare(
      context,
      ref,
      download: () => ref.read(adminRepositoryProvider).exportUsers(
            role: query.role.isEmpty ? null : query.role,
            status: query.status.isEmpty ? null : query.status,
            search: search.isEmpty ? null : search,
          ),
    );
  }

  Future<void> _downloadTemplate() async {
    await downloadAndShare(
      context,
      ref,
      download: () =>
          ref.read(adminRepositoryProvider).downloadUserImportTemplate(),
    );
  }

  Future<void> _importUsers() async {
    final summary = await pickAndImportUsers(context, ref);
    if (summary == null || !mounted) return;
    await showImportSummaryDialog(context, summary);
  }

  Future<void> _openActions(User user) async {
    final l10n = AppLocalizations.of(context);
    final canApprove =
        ref.read(currentPermissionsProvider).contains(Permission.usersApprove);
    final actor = ref.read(authControllerProvider).user;

    final choice = await showModalBottomSheet<_UserActionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _UserActionSheet(
        user: user,
        canApprove: canApprove,
        allowSuperAdmin: actor?.role == UserRole.superAdmin,
      ),
    );
    if (!mounted || choice == null) return;

    final result = await ref.read(adminRepositoryProvider).changeUserStatus(
          user.id,
          action: choice.action,
          reason: choice.reason,
          role: choice.role,
          classId: choice.classId,
        );
    if (!mounted) return;

    switch (result) {
      case Success():
        ref.invalidate(userListProvider);
        ref.invalidate(dashboardProvider);
        showSuccessToast(context, l10n.userStatusUpdated);
      case FailureResult(:final failure):
        showErrorToast(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final query = ref.watch(userListFilterProvider);
    final usersAsync = ref.watch(userListProvider);
    final filter = ref.read(userListFilterProvider.notifier);
    final permissions = ref.watch(currentPermissionsProvider);
    final canExport = permissions.contains(Permission.usersExport);
    final canImport = permissions.contains(Permission.usersImport);

    final statusFilters = <(String, String)>[
      ('', l10n.allStatuses),
      (AccountStatus.pending.value, l10n.statusPending),
      (AccountStatus.active.value, l10n.statusActive),
      (AccountStatus.rejected.value, l10n.statusRejected),
      (AccountStatus.suspended.value, l10n.statusSuspended),
    ];

    final spreadsheetAction = _busy
        ? const AdminBusyIndicator()
        : AdminMenuButton(
            icon: Icons.table_view_rounded,
            tooltip: l10n.excelMenu,
            onSelected: _onSpreadsheetSelected,
            items: [
              if (canExport)
                AdminMenuItem(
                  value: 'export',
                  icon: Icons.download_rounded,
                  label: l10n.exportExcel,
                ),
              if (canImport) ...[
                AdminMenuItem(
                  value: 'import',
                  icon: Icons.upload_rounded,
                  label: l10n.importExcel,
                ),
                AdminMenuItem(
                  value: 'template',
                  icon: Icons.description_outlined,
                  label: l10n.downloadTemplate,
                ),
              ],
            ],
          );

    return GlassScaffold(
      appBar: GlassAppBar(
        title: l10n.users,
        actions: [
          if (canExport || canImport) spreadsheetAction,
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: GlassTextField(
              label: l10n.searchUsers,
              controller: _searchController,
              prefixIcon: Icons.search_rounded,
              textInputAction: TextInputAction.search,
              onFieldSubmitted: filter.setSearch,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                for (final item in statusFilters)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(item.$2),
                      selected: query.status == item.$1,
                      onSelected: (_) => filter.setStatus(item.$1),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: usersAsync.when(
              data: (page) {
                if (page.items.isEmpty) {
                  return MangaEmptyState(
                    title: l10n.noUsers,
                    message: l10n.noUsersDesc,
                    mood: MascotMood.surprised,
                  );
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                  children: [
                    for (final user in page.items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _UserCard(
                          user: user,
                          onTap: () => _openActions(user),
                        ),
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
                title: l10n.users,
                message: error is Failure ? error.message : error.toString(),
                mood: MascotMood.sad,
                actionLabel: l10n.retry,
                onAction: () => ref.invalidate(userListProvider),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pilihan aksi dari sheet detail akun.
class _UserActionResult {
  const _UserActionResult({
    required this.action,
    this.reason,
    this.role,
    this.classId,
  });

  final UserStatusAction action;
  final String? reason;
  final UserRole? role;
  final String? classId;
}

class _UserCard extends StatelessWidget {
  const _UserCard({required this.user, this.onTap});

  final User user;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final glass = GlassTheme.of(context);
    // Akun yang masih menunggu verifikasi ditampilkan dengan role yang
    // diajukan; setelah aktif, role yang ditetapkan admin yang ditampilkan.
    final displayRole = user.isPending ? (user.requestedRole ?? user.role) : user.role;

    return GlassCard(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: glass.accentGradient,
            ),
            child: Center(
              child: Text(
                user.initials,
                style: const TextStyle(
                  fontFamily: AppFonts.display,
                  fontSize: 18,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
                Text(
                  user.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    UserRoleBadge(role: displayRole),
                    UserStatusBadge(status: user.status),
                    if (user.className != null) InfoChip(label: user.className!),
                  ],
                ),
              ],
            ),
          ),
          if (onTap != null)
            Icon(
              Icons.chevron_right_rounded,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
            ),
        ],
      ),
    );
  }
}

/// Sheet detail akun + tombol aksi sesuai status dan permission.
class _UserActionSheet extends ConsumerStatefulWidget {
  const _UserActionSheet({
    required this.user,
    required this.canApprove,
    required this.allowSuperAdmin,
  });

  final User user;
  final bool canApprove;
  final bool allowSuperAdmin;

  @override
  ConsumerState<_UserActionSheet> createState() => _UserActionSheetState();
}

class _UserActionSheetState extends ConsumerState<_UserActionSheet> {
  late UserRole _role = widget.user.requestedRole ?? widget.user.role;
  late String? _classId = widget.user.classId;
  final _reasonController = TextEditingController();
  String? _reasonError;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _submit(UserStatusAction action) {
    if (action == UserStatusAction.reject || action == UserStatusAction.suspend) {
      final reason = _reasonController.text.trim();
      if (reason.isEmpty) {
        setState(() {
          _reasonError = AppLocalizations.of(context).reasonRequired;
        });
        return;
      }
      Navigator.of(context)
          .pop(_UserActionResult(action: action, reason: reason));
      return;
    }

    // Role dan kelas hanya berlaku saat menyetujui; server mengabaikan
    // keduanya untuk aksi lain.
    final isApprove = action == UserStatusAction.approve;
    Navigator.of(context).pop(
      _UserActionResult(
        action: action,
        role: isApprove ? _role : null,
        classId: isApprove && _role == UserRole.siswa ? _classId : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final user = widget.user;
    final classesAsync = ref.watch(schoolClassesProvider);
    final roles = UserRole.values
        .where((role) => widget.allowSuperAdmin || role != UserRole.superAdmin)
        .toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: GlassCard(
          margin: const EdgeInsets.all(12),
          // ListView shrinkWrap: tinggi sheet mengikuti isi, tetapi tetap
          // bisa di-scroll bila isinya melebihi layar.
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            children: [
              Text(l10n.accountDetail, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 14),
              Text(user.name, style: theme.textTheme.titleLarge),
              Text(user.email, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  UserRoleBadge(
                    role: user.isPending
                        ? (user.requestedRole ?? user.role)
                        : user.role,
                  ),
                  UserStatusBadge(status: user.status),
                  if (user.className != null) InfoChip(label: user.className!),
                ],
              ),
              const SizedBox(height: 14),
              if (user.nis != null)
                _DetailRow(label: l10n.nis, value: user.nis!),
              if (user.nip != null)
                _DetailRow(label: l10n.nip, value: user.nip!),
              if (user.phone != null)
                _DetailRow(label: l10n.phone, value: user.phone!),
              if (user.createdAt != null)
                _DetailRow(
                  label: l10n.registeredAt,
                  value: Formatters.date(user.createdAt!, locale),
                ),
              _DetailRow(
                label: l10n.lastLogin,
                value: user.lastLoginAt == null
                    ? l10n.never
                    : Formatters.dateTime(user.lastLoginAt!, locale),
              ),
              if (user.rejectionReason != null)
                _DetailRow(
                  label: l10n.rejectionReason,
                  value: user.rejectionReason!,
                ),
              if (widget.canApprove) ...[
                const SizedBox(height: 18),
                if (user.isPending) ...[
                  SectionHeader(title: l10n.approveTitle),
                  Text(l10n.approveRoleHint, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final role in roles)
                        ChoiceChip(
                          label: Text(role.label(l10n)),
                          selected: _role == role,
                          onSelected: (_) => setState(() => _role = role),
                        ),
                    ],
                  ),
                  if (_role == UserRole.siswa) ...[
                    const SizedBox(height: 12),
                    Text(l10n.classLabel, style: theme.textTheme.labelMedium),
                    const SizedBox(height: 6),
                    classesAsync.when(
                      data: (classes) => Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final schoolClass in classes)
                            ChoiceChip(
                              label: Text(schoolClass.name),
                              selected: _classId == schoolClass.id,
                              onSelected: (_) =>
                                  setState(() => _classId = schoolClass.id),
                            ),
                        ],
                      ),
                      loading: () => const ShimmerBox(height: 36),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                  ],
                  const SizedBox(height: 14),
                  GlassButton(
                    label: l10n.approve,
                    icon: Icons.check_circle_outline_rounded,
                    variant: GlassButtonVariant.success,
                    onPressed: () => _submit(UserStatusAction.approve),
                  ),
                ],
                if (user.isPending || user.isActive) ...[
                  const SizedBox(height: 16),
                  GlassTextField(
                    label: l10n.reason,
                    controller: _reasonController,
                    maxLines: 2,
                    maxLength: 300,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) {
                      if (_reasonError != null) {
                        setState(() => _reasonError = null);
                      }
                    },
                  ),
                  if (_reasonError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        _reasonError!,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: AppColors.danger),
                      ),
                    ),
                  const SizedBox(height: 12),
                  GlassButton(
                    label: user.isPending ? l10n.reject : l10n.suspend,
                    icon: Icons.block_rounded,
                    variant: GlassButtonVariant.danger,
                    onPressed: () => _submit(
                      user.isPending
                          ? UserStatusAction.reject
                          : UserStatusAction.suspend,
                    ),
                  ),
                ],
                if (user.status == AccountStatus.suspended ||
                    user.status == AccountStatus.rejected) ...[
                  const SizedBox(height: 16),
                  GlassButton(
                    label: l10n.activate,
                    icon: Icons.restart_alt_rounded,
                    variant: GlassButtonVariant.success,
                    onPressed: () => _submit(UserStatusAction.activate),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
          ),
          Expanded(child: Text(value, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
