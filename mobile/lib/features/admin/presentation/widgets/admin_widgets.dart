import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/domain/entities/user.dart';
import '../../../auth/presentation/utils/role_label.dart';

/// Warna badge status akun.
Color accountStatusColor(AccountStatus status) => switch (status) {
      AccountStatus.active => AppColors.mint,
      AccountStatus.pending => AppColors.amber,
      AccountStatus.rejected => AppColors.danger,
      AccountStatus.suspended => AppColors.pink,
    };

/// Badge status akun (Menunggu / Aktif / Ditolak / Ditangguhkan).
class UserStatusBadge extends StatelessWidget {
  const UserStatusBadge({super.key, required this.status});

  final AccountStatus status;

  @override
  Widget build(BuildContext context) {
    final color = accountStatusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
      child: Text(
        status.label(AppLocalizations.of(context)),
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Badge peran akun.
class UserRoleBadge extends StatelessWidget {
  const UserRoleBadge({super.key, required this.role, this.color});

  final UserRole role;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final accent = color ?? AppColors.violet;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.7)),
      ),
      child: Text(
        role.label(AppLocalizations.of(context)),
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Chip informasi netral (kelas, NIS, dan sejenisnya).
class InfoChip extends StatelessWidget {
  const InfoChip({super.key, required this.label, this.color});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final accent = color ?? AppColors.blue;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall,
      ),
    );
  }
}

/// Navigasi halaman (Sebelumnya / Berikutnya).
class PaginationBar extends StatelessWidget {
  const PaginationBar({
    super.key,
    required this.page,
    required this.totalPages,
    required this.onPrevious,
    required this.onNext,
  });

  final int page;
  final int totalPages;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    // OverflowBar: tombol dan label berjajar dalam satu baris bila muat,
    // lalu otomatis ditumpuk ke bawah (tanpa overflow) bila ruangnya sempit,
    // misalnya pada layar kecil atau saat ukuran teks diperbesar.
    return OverflowBar(
      alignment: MainAxisAlignment.spaceBetween,
      overflowAlignment: OverflowBarAlignment.center,
      spacing: 8,
      overflowSpacing: 4,
      children: [
        TextButton.icon(
          onPressed: onPrevious,
          icon: const Icon(Icons.chevron_left_rounded),
          label: Text(l10n.previous),
        ),
        Text(
          l10n.pageOf(page, totalPages),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        TextButton.icon(
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right_rounded),
          label: Text(l10n.nextPage),
        ),
      ],
    );
  }
}

/// Satu butir menu di [AdminMenuButton].
class AdminMenuItem {
  const AdminMenuItem({
    required this.value,
    required this.icon,
    required this.label,
  });

  final String value;
  final IconData icon;
  final String label;
}

/// Tombol menu di app bar halaman admin (mis. impor/ekspor Excel).
class AdminMenuButton extends StatelessWidget {
  const AdminMenuButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.items,
    required this.onSelected,
  });

  final IconData icon;
  final String tooltip;
  final List<AdminMenuItem> items;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: Icon(icon),
      tooltip: tooltip,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final item in items)
          PopupMenuItem<String>(
            value: item.value,
            child: Row(
              children: [
                Icon(item.icon, size: 20),
                const SizedBox(width: 12),
                Text(item.label),
              ],
            ),
          ),
      ],
    );
  }
}

/// Indikator kecil di app bar saat proses impor/ekspor sedang berjalan.
class AdminBusyIndicator extends StatelessWidget {
  const AdminBusyIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 14),
      child: SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2.2),
      ),
    );
  }
}
