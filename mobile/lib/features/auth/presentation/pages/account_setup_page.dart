import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/glass_theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_overlay.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/glass_button.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/glass_dialog.dart';
import '../../../../core/widgets/glass_scaffold.dart';
import '../../../../core/widgets/glass_text_field.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../../classes/presentation/providers/class_providers.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/user.dart';
import '../providers/auth_providers.dart';
import '../utils/role_label.dart';

/// Onboarding akun baru: pilih peran, isi NIS/NIP/kelas, lalu menunggu
/// verifikasi admin.
class AccountSetupPage extends ConsumerStatefulWidget {
  const AccountSetupPage({super.key});

  @override
  ConsumerState<AccountSetupPage> createState() => _AccountSetupPageState();
}

class _AccountSetupPageState extends ConsumerState<AccountSetupPage> {
  static const _selectableRoles = [
    UserRole.siswa,
    UserRole.orangTua,
    UserRole.guruMapel,
    UserRole.waliKelas,
    UserRole.guruBk,
    UserRole.stafTu,
  ];

  final _formKey = GlobalKey<FormState>();
  final _nisController = TextEditingController();
  final _nipController = TextEditingController();
  final _phoneController = TextEditingController();
  final _childNisController = TextEditingController();

  UserRole? _role;
  String? _classId;

  @override
  void dispose() {
    _nisController.dispose();
    _nipController.dispose();
    _phoneController.dispose();
    _childNisController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final role = _role;
    if (role == null) {
      showErrorToast(context, l10n.roleRequired);
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (role == UserRole.siswa && _classId == null) {
      showErrorToast(context, l10n.classRequired);
      return;
    }

    final failure = await ref
        .read(authControllerProvider.notifier)
        .submitOnboarding(
          OnboardingInput(
            requestedRole: role,
            nis: _nisController.text.trim(),
            nip: _nipController.text.trim(),
            classId: _classId,
            phone: _phoneController.text.trim(),
            childNis: _childNisController.text.trim(),
          ),
        );

    if (failure != null) {
      showErrorToast(mounted ? context : null, failure.message);
      return;
    }
    showSuccessBurst('PING!');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isSubmitting = ref.watch(
      authControllerProvider.select((state) => state.isSubmitting),
    );
    final classesAsync = ref.watch(schoolClassesProvider);
    final role = _role;

    return GlassScaffold(
      appBar: GlassAppBar(
        title: l10n.setupTitle,
        showBackButton: false,
        actions: [
          IconButton(
            onPressed: isSubmitting
                ? null
                : () => ref.read(authControllerProvider.notifier).logout(),
            icon: const Icon(Icons.logout_rounded),
            tooltip: l10n.logout,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.setupSubtitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 22),
                SectionHeader(title: l10n.chooseRole),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.4,
                  children: _selectableRoles
                      .map(
                        (item) => _RoleCard(
                          role: item,
                          isSelected: role == item,
                          onTap: () => setState(() => _role = item),
                        ),
                      )
                      .toList(),
                ),
                if (role != null) ...[
                  const SizedBox(height: 26),
                  SectionHeader(title: l10n.identityData),
                  GlassCard(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (role == UserRole.siswa) ...[
                            GlassTextField(
                              label: l10n.nis,
                              hintText: l10n.nisHint,
                              controller: _nisController,
                              prefixIcon: Icons.badge_outlined,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              validator: (value) => Validators.idNumber(
                                value,
                                emptyMessage: l10n.fieldRequired,
                                invalidMessage: l10n.idNumberInvalid,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              l10n.classLabel,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.8),
                              ),
                            ),
                            const SizedBox(height: 8),
                            classesAsync.when(
                              data: (classes) => Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: classes
                                    .map(
                                      (schoolClass) => ChoiceChip(
                                        label: Text(schoolClass.name),
                                        selected: _classId == schoolClass.id,
                                        onSelected: (_) => setState(
                                          () => _classId = schoolClass.id,
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                              loading: () => const ShimmerBox(height: 40),
                              error: (error, _) => Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      error.toString(),
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () =>
                                        ref.invalidate(schoolClassesProvider),
                                    icon: const Icon(Icons.refresh_rounded),
                                    tooltip: l10n.retry,
                                  ),
                                ],
                              ),
                            ),
                          ] else if (role.isTeacher ||
                              role == UserRole.stafTu) ...[
                            GlassTextField(
                              label: l10n.nip,
                              hintText: l10n.nipHint,
                              controller: _nipController,
                              prefixIcon: Icons.badge_outlined,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              validator: (value) => Validators.idNumber(
                                value,
                                emptyMessage: l10n.fieldRequired,
                                invalidMessage: l10n.idNumberInvalid,
                              ),
                            ),
                          ] else ...[
                            GlassTextField(
                              label: l10n.childNis,
                              hintText: l10n.nisHint,
                              controller: _childNisController,
                              prefixIcon: Icons.family_restroom_rounded,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              validator: (value) => Validators.idNumber(
                                value,
                                emptyMessage: l10n.fieldRequired,
                                invalidMessage: l10n.idNumberInvalid,
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          GlassTextField(
                            label: l10n.phone,
                            hintText: l10n.phoneHint,
                            controller: _phoneController,
                            prefixIcon: Icons.phone_outlined,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.telephoneNumber],
                            validator: (value) => Validators.phone(
                              value,
                              emptyMessage: l10n.fieldRequired,
                              invalidMessage: l10n.phoneInvalid,
                            ),
                          ),
                          const SizedBox(height: 24),
                          GlassButton(
                            label: l10n.submitSetup,
                            icon: Icons.send_rounded,
                            isLoading: isSubmitting,
                            onPressed: isSubmitting ? null : _submit,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.role,
    required this.isSelected,
    required this.onTap,
  });

  final UserRole role;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final glass = GlassTheme.of(context);

    final (icon, description) = switch (role) {
      UserRole.siswa => (Icons.school_rounded, l10n.roleSiswaDesc),
      UserRole.orangTua => (Icons.family_restroom_rounded, l10n.roleOrangTuaDesc),
      UserRole.guruMapel => (Icons.menu_book_rounded, l10n.roleGuruMapelDesc),
      UserRole.waliKelas => (Icons.groups_rounded, l10n.roleWaliKelasDesc),
      UserRole.guruBk => (Icons.psychology_alt_rounded, l10n.roleGuruBkDesc),
      _ => (Icons.badge_rounded, l10n.roleStafTuDesc),
    };

    return GlassCard(
      padding: const EdgeInsets.all(12),
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: isSelected
              ? Border.all(color: AppColors.violet, width: 2.4)
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: isSelected
                          ? glass.accentGradient
                          : LinearGradient(
                              colors: [
                                theme.colorScheme.onSurface
                                    .withValues(alpha: 0.25),
                                theme.colorScheme.onSurface
                                    .withValues(alpha: 0.1),
                              ],
                            ),
                    ),
                    child: Icon(icon, size: 18, color: Colors.white),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      role.label(l10n),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
