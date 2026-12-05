import '../../../../core/l10n/app_localizations.dart';
import '../../domain/entities/user.dart';

/// Label peran & status yang sudah diterjemahkan.
extension UserRoleLabel on UserRole {
  String label(AppLocalizations l10n) => switch (this) {
        UserRole.superAdmin => l10n.roleSuperAdmin,
        UserRole.kepalaSekolah => l10n.roleKepalaSekolah,
        UserRole.wakasekKurikulum => l10n.roleWakasekKurikulum,
        UserRole.wakasekKesiswaan => l10n.roleWakasekKesiswaan,
        UserRole.waliKelas => l10n.roleWaliKelas,
        UserRole.guruMapel => l10n.roleGuruMapel,
        UserRole.guruBk => l10n.roleGuruBk,
        UserRole.stafTu => l10n.roleStafTu,
        UserRole.ketuaKelas => l10n.roleKetuaKelas,
        UserRole.siswa => l10n.roleSiswa,
        UserRole.orangTua => l10n.roleOrangTua,
      };
}

extension AccountStatusLabel on AccountStatus {
  String label(AppLocalizations l10n) => switch (this) {
        AccountStatus.pending => l10n.statusPending,
        AccountStatus.active => l10n.statusActive,
        AccountStatus.rejected => l10n.statusRejected,
        AccountStatus.suspended => l10n.statusSuspended,
      };
}
