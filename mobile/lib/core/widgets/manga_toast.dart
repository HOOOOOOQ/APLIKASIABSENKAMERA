import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'speech_bubble.dart';

enum MangaToastType { success, error, info }

/// Toast bergaya balon ucapan yang muncul dari atas layar.
class MangaToast {
  MangaToast._();

  static void show(
    BuildContext context, {
    required String message,
    MangaToastType type = MangaToastType.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final overlay = Overlay.of(context, rootOverlay: true);
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _ToastEntry(message: message, type: type),
    );
    overlay.insert(entry);
    Future<void>.delayed(duration, () {
      if (entry.mounted) entry.remove();
    });
  }
}

class _ToastEntry extends StatelessWidget {
  const _ToastEntry({required this.message, required this.type});

  final String message;
  final MangaToastType type;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutBack,
              builder: (context, value, child) => Transform.translate(
                offset: Offset(0, -48 * (1 - value)),
                child: Opacity(
                  opacity: value.clamp(0.0, 1.0),
                  child: child,
                ),
              ),
              child: _ToastBody(message: message, type: type),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToastBody extends StatelessWidget {
  const _ToastBody({required this.message, required this.type});

  final String message;
  final MangaToastType type;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (accent, icon) = switch (type) {
      MangaToastType.success => (AppColors.mint, Icons.check_circle_rounded),
      MangaToastType.error => (AppColors.danger, Icons.error_rounded),
      MangaToastType.info => (AppColors.violet, Icons.info_rounded),
    };

    return Semantics(
      liveRegion: true,
      child: SpeechBubble(
        tail: BubbleTail.none,
        borderColor: accent,
        borderWidth: 2.4,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: accent, size: 22),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
