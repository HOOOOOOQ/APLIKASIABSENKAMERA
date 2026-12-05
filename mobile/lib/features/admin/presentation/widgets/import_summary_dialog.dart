import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/glass_button.dart';
import '../../../../core/widgets/glass_dialog.dart';
import '../../domain/entities/import_summary.dart';
import 'admin_widgets.dart';

/// Jumlah baris gagal yang ditampilkan sebelum dipotong.
const int _maxErrorRows = 20;

/// Dialog ringkasan hasil impor akun dari Excel.
Future<void> showImportSummaryDialog(
  BuildContext context,
  ImportSummary summary,
) {
  return showGlassDialog<void>(
    context: context,
    child: _ImportSummaryContent(summary: summary),
  );
}

class _ImportSummaryContent extends StatelessWidget {
  const _ImportSummaryContent({required this.summary});

  final ImportSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final errors = summary.errors.take(_maxErrorRows).toList();
    final hidden = summary.errors.length - errors.length;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.importResultTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            InfoChip(label: '${l10n.importTotal} ${summary.total}'),
            InfoChip(
              label: '${l10n.importCreated} ${summary.created}',
              color: AppColors.mint,
            ),
            InfoChip(
              label: '${l10n.importUpdated} ${summary.updated}',
              color: AppColors.blue,
            ),
            InfoChip(
              label: '${l10n.importFailed} ${summary.failed}',
              color: AppColors.danger,
            ),
          ],
        ),
        if (errors.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(l10n.importFailedRows, style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 220),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: errors.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final error = errors[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.rowNumber(error.row),
                        style: theme.textTheme.labelMedium,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          error.message,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          if (hidden > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                l10n.moreRows(hidden),
                style: theme.textTheme.bodySmall,
              ),
            ),
        ],
        const SizedBox(height: 16),
        GlassButton(
          label: l10n.close,
          variant: GlassButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
