import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/result.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/platform/file_gateway.dart';
import '../../../../core/widgets/app_overlay.dart';
import '../../domain/entities/export_file.dart';
import '../../domain/entities/import_summary.dart';
import '../providers/admin_providers.dart';

/// Mengunduh file dari server lalu membagikannya lewat lembar sistem.
///
/// Mengembalikan `true` bila file berhasil diunduh (terlepas dari apakah
/// pengguna jadi menyimpannya). Pesan error ditampilkan sebagai toast.
Future<bool> downloadAndShare(
  BuildContext context,
  WidgetRef ref, {
  required Future<Result<ExportFile>> Function() download,
}) async {
  final l10n = AppLocalizations.of(context);
  final result = await download();
  if (!context.mounted) return false;

  switch (result) {
    case Success(:final data):
      try {
        final shared = await ref.read(fileGatewayProvider).share(
              name: data.name,
              bytes: data.bytes,
              mimeType: data.mimeType,
            );
        if (shared && context.mounted) {
          showSuccessToast(context, l10n.fileReady);
        }
        return true;
      } on Object {
        if (context.mounted) showErrorToast(context, l10n.shareFailed);
        return false;
      }
    case FailureResult(:final failure):
      showErrorToast(context, failure.message);
      return false;
  }
}

/// Memilih file .xlsx, mengunggahnya, lalu mengembalikan ringkasan hasilnya.
///
/// Mengembalikan `null` bila pengguna membatalkan atau impor gagal. Daftar
/// akun di layar disegarkan setelah impor berhasil.
Future<ImportSummary?> pickAndImportUsers(
  BuildContext context,
  WidgetRef ref,
) async {
  final l10n = AppLocalizations.of(context);
  final gateway = ref.read(fileGatewayProvider);

  PickedSpreadsheet? picked;
  try {
    picked = await gateway.pickSpreadsheet();
  } on Object {
    if (context.mounted) showErrorToast(context, l10n.pickFileFailed);
    return null;
  }
  final file = picked;
  if (file == null || !context.mounted) return null;

  final result = await ref.read(adminRepositoryProvider).importUsers(
        bytes: file.bytes,
        fileName: file.name,
      );
  if (!context.mounted) return null;

  switch (result) {
    case Success(:final data):
      ref.invalidate(userListProvider);
      ref.invalidate(dashboardProvider);
      return data;
    case FailureResult(:final failure):
      showErrorToast(context, failure.message);
      return null;
  }
}
