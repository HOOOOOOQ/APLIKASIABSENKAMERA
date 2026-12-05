import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_overlay.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/glass_button.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/glass_scaffold.dart';
import '../../../../core/widgets/glass_text_field.dart';
import '../../domain/entities/auth_session.dart';
import '../providers/auth_providers.dart';

/// Formulir edit profil sendiri (`PUT /users/me`).
class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _bioController;
  late final TextEditingController _addressController;
  late final TextEditingController _avatarController;
  late DateTime? _birthDate;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authControllerProvider).user;
    _nameController = TextEditingController(text: user?.name ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
    _bioController = TextEditingController(text: user?.bio ?? '');
    _addressController = TextEditingController(text: user?.address ?? '');
    _avatarController = TextEditingController(text: user?.avatarUrl ?? '');
    _birthDate = user?.birthDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    _addressController.dispose();
    _avatarController.dispose();
    super.dispose();
  }

  static String? _emptyToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 15),
      firstDate: DateTime(1950),
      lastDate: now,
    );
    if (picked != null) setState(() => _birthDate = picked);
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    // Server hanya menerima angka (dan awalan +), jadi spasi/tanda hubung
    // yang diketik pengguna dibuang sebelum dikirim.
    final phone = _phoneController.text.replaceAll(RegExp(r'[\s\-()]'), '');
    final failure = await ref.read(authControllerProvider.notifier).updateProfile(
          ProfileInput(
            name: _nameController.text.trim(),
            phone: phone.isEmpty ? null : phone,
            bio: _emptyToNull(_bioController.text),
            birthDate: _birthDate,
            address: _emptyToNull(_addressController.text),
            avatarUrl: _emptyToNull(_avatarController.text),
          ),
        );

    if (!mounted) return;
    if (failure != null) {
      showErrorToast(context, failure.message);
      return;
    }
    showSuccessToast(context, l10n.profileUpdated);
    await Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final isSubmitting = ref.watch(
      authControllerProvider.select((state) => state.isSubmitting),
    );

    return GlassScaffold(
      appBar: GlassAppBar(title: l10n.editProfile),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: GlassCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GlassTextField(
                      label: l10n.fullName,
                      controller: _nameController,
                      prefixIcon: Icons.person_outline_rounded,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      validator: (value) {
                        final name = value?.trim() ?? '';
                        if (name.isEmpty) return l10n.fieldRequired;
                        if (name.length < 2) return l10n.nameTooShort;
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    GlassTextField(
                      label: l10n.phone,
                      hintText: l10n.phoneHint,
                      controller: _phoneController,
                      prefixIcon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if ((value?.trim() ?? '').isEmpty) return null;
                        return Validators.phone(
                          value,
                          emptyMessage: l10n.fieldRequired,
                          invalidMessage: l10n.phoneInvalid,
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.birthDate,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickBirthDate,
                            icon: const Icon(
                              Icons.calendar_today_rounded,
                              size: 16,
                            ),
                            label: Text(
                              _birthDate == null
                                  ? l10n.pickDate
                                  : Formatters.date(_birthDate!, locale),
                            ),
                          ),
                        ),
                        if (_birthDate != null)
                          IconButton(
                            onPressed: () => setState(() => _birthDate = null),
                            icon: const Icon(Icons.close_rounded),
                            tooltip: l10n.clear,
                            color: AppColors.danger,
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    GlassTextField(
                      label: l10n.bio,
                      controller: _bioController,
                      prefixIcon: Icons.info_outline_rounded,
                      maxLines: 3,
                      maxLength: 500,
                      textCapitalization: TextCapitalization.sentences,
                    ),
                    const SizedBox(height: 16),
                    GlassTextField(
                      label: l10n.address,
                      controller: _addressController,
                      prefixIcon: Icons.home_outlined,
                      maxLines: 2,
                      maxLength: 500,
                      textCapitalization: TextCapitalization.sentences,
                    ),
                    const SizedBox(height: 16),
                    GlassTextField(
                      label: l10n.avatarUrl,
                      hintText: 'https://',
                      controller: _avatarController,
                      prefixIcon: Icons.image_outlined,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.done,
                      validator: (value) {
                        final url = value?.trim() ?? '';
                        if (url.isEmpty) return null;
                        final uri = Uri.tryParse(url);
                        final valid = uri != null &&
                            (uri.scheme == 'http' || uri.scheme == 'https') &&
                            uri.host.isNotEmpty;
                        return valid ? null : l10n.avatarUrlInvalid;
                      },
                    ),
                    const SizedBox(height: 24),
                    GlassButton(
                      label: l10n.save,
                      icon: Icons.save_outlined,
                      isLoading: isSubmitting,
                      onPressed: _save,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
