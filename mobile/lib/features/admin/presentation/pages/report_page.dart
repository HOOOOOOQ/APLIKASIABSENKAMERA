import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/glass_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/glass_dialog.dart';
import '../../../../core/widgets/glass_scaffold.dart';
import '../../../../core/widgets/manga_empty_state.dart';
import '../../../../core/widgets/mascot_widget.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../domain/entities/attendance_report.dart';
import '../../domain/permissions.dart';
import '../providers/admin_providers.dart';
import '../utils/spreadsheet_flow.dart';
import '../widgets/admin_widgets.dart';

/// Laporan rekap absensi per siswa & per hari untuk rentang tanggal.
class ReportPage extends ConsumerStatefulWidget {
  const ReportPage({super.key});

  @override
  ConsumerState<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends ConsumerState<ReportPage> {
  /// Sedang mengunduh laporan.
  bool _busy = false;

  /// Mengunduh rekap untuk rentang tanggal yang sedang dipilih.
  Future<void> _export(String format) async {
    if (_busy) return;
    setState(() => _busy = true);
    final query = ref.read(reportFilterProvider);
    try {
      await downloadAndShare(
        context,
        ref,
        download: () =>
            ref.read(adminRepositoryProvider).exportAttendanceReport(
                  from: Formatters.isoDate(query.from),
                  to: Formatters.isoDate(query.to),
                  format: format,
                ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _onExportSelected(String value) => unawaited(_export(value));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final query = ref.watch(reportFilterProvider);
    final reportAsync = ref.watch(attendanceReportProvider);
    final filter = ref.read(reportFilterProvider.notifier);
    final canExport =
        ref.watch(currentPermissionsProvider).contains(Permission.reportsExport);

    final exportAction = _busy
        ? const AdminBusyIndicator()
        : AdminMenuButton(
            icon: Icons.download_rounded,
            tooltip: l10n.exportMenu,
            onSelected: _onExportSelected,
            items: [
              AdminMenuItem(
                value: 'xlsx',
                icon: Icons.table_view_rounded,
                label: l10n.exportExcel,
              ),
              AdminMenuItem(
                value: 'pdf',
                icon: Icons.picture_as_pdf_rounded,
                label: l10n.exportPdf,
              ),
            ],
          );

    return GlassScaffold(
      appBar: GlassAppBar(
        title: l10n.reports,
        actions: [if (canExport) exportAction],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: _DateButton(
                    label: l10n.fromDate,
                    value: query.from,
                    locale: locale,
                    onPicked: (date) => filter.setRange(date, query.to),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DateButton(
                    label: l10n.toDate,
                    value: query.to,
                    locale: locale,
                    onPicked: (date) => filter.setRange(query.from, date),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: reportAsync.when(
              data: (report) => _ReportBody(report: report),
              loading: () => const ShimmerListPlaceholder(),
              error: (error, _) => MangaEmptyState(
                title: l10n.reports,
                message: error is Failure ? error.message : error.toString(),
                mood: MascotMood.sad,
                actionLabel: l10n.retry,
                onAction: () => ref.invalidate(attendanceReportProvider),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.label,
    required this.value,
    required this.locale,
    required this.onPicked,
  });

  final String label;
  final DateTime value;
  final String locale;
  final ValueChanged<DateTime> onPicked;

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: value,
      firstDate: DateTime(now.year - 3),
      lastDate: now,
    );
    if (picked != null) onPicked(picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _pick(context),
            icon: const Icon(Icons.calendar_today_rounded, size: 16),
            label: Text(
              Formatters.shortDate(value, locale),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }
}

class _ReportBody extends StatelessWidget {
  const _ReportBody({required this.report});

  final AttendanceReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    if (report.students.isEmpty) {
      return MangaEmptyState(
        title: l10n.noReport,
        message: l10n.noReportDesc,
        mood: MascotMood.surprised,
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
      children: [
        _SummaryCard(report: report),
        if (report.daily.isNotEmpty) ...[
          const SizedBox(height: 22),
          SectionHeader(title: l10n.dailyRecap),
          _DailyChart(daily: report.daily),
        ],
        const SizedBox(height: 22),
        SectionHeader(title: l10n.studentRecap),
        for (final row in report.students)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _StudentRowTile(row: row),
          ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.report});

  final AttendanceReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final summary = report.summary;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.attendanceRate, style: theme.textTheme.labelMedium),
          const SizedBox(height: 4),
          Text(
            '${report.summaryPersenHadir.toStringAsFixed(1)}%',
            style: theme.textTheme.displaySmall,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _MiniStat(
                label: l10n.totalRecords,
                value: '${report.summaryTotal}',
              ),
              _MiniStat(
                label: l10n.students,
                value: '${report.studentCount}',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              InfoChip(
                label: '${l10n.statusPresent} ${summary.hadir}',
                color: AppColors.mint,
              ),
              InfoChip(
                label: '${l10n.statusLate} ${summary.terlambat}',
                color: AppColors.amber,
              ),
              InfoChip(
                label: '${l10n.statusLeave} ${summary.izin}',
                color: AppColors.blue,
              ),
              InfoChip(
                label: '${l10n.statusSick} ${summary.sakit}',
                color: AppColors.violet,
              ),
              InfoChip(
                label: '${l10n.statusAbsent} ${summary.alpa}',
                color: AppColors.danger,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$value ', style: theme.textTheme.titleMedium),
        Text(label, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

/// Grafik batang sederhana: jumlah catatan absensi per hari.
class _DailyChart extends StatelessWidget {
  const _DailyChart({required this.daily});

  final List<DailyAttendance> daily;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final glass = GlassTheme.of(context);
    // Batasi 14 hari terakhir supaya batang tetap terbaca.
    final items =
        daily.length > 14 ? daily.sublist(daily.length - 14) : daily;
    final maxTotal =
        items.fold<int>(1, (max, item) => item.total > max ? item.total : max);

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
      child: SizedBox(
        height: 150,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final item in items)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text('${item.total}', style: theme.textTheme.labelSmall),
                      const SizedBox(height: 4),
                      Container(
                        height: 4 + 96 * item.total / maxTotal,
                        decoration: BoxDecoration(
                          gradient: glass.accentGradient,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.date.length >= 10
                            ? item.date.substring(8, 10)
                            : item.date,
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StudentRowTile extends StatelessWidget {
  const _StudentRowTile({required this.row});

  final StudentAttendanceRow row;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final counts = row.counts;

    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  row.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              Text(
                '${row.persenHadir.toStringAsFixed(1)}%',
                style: theme.textTheme.titleMedium
                    ?.copyWith(color: AppColors.mint),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${row.className} • ${row.nis.isEmpty ? '-' : row.nis}',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              InfoChip(
                label: '${l10n.statusPresent} ${counts.hadir}',
                color: AppColors.mint,
              ),
              InfoChip(
                label: '${l10n.statusLate} ${counts.terlambat}',
                color: AppColors.amber,
              ),
              InfoChip(
                label: '${l10n.statusLeave} ${counts.izin}',
                color: AppColors.blue,
              ),
              InfoChip(
                label: '${l10n.statusSick} ${counts.sakit}',
                color: AppColors.violet,
              ),
              InfoChip(
                label: '${l10n.statusAbsent} ${counts.alpa}',
                color: AppColors.danger,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
