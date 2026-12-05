import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'glass_button.dart';
import 'manga_panel.dart';
import 'mascot_widget.dart';
import 'speech_bubble.dart';

/// Empty state bergaya manga: maskot + balon ucapan + panel bergaris tinta.
class MangaEmptyState extends StatelessWidget {
  const MangaEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.mood = MascotMood.surprised,
    this.sfx,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final MascotMood mood;

  /// Onomatopoeia kecil di sudut panel, mis. "PING!".
  final String? sfx;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MangaPanel(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (sfx != null)
                    Align(
                      alignment: Alignment.topRight,
                      child: Transform.rotate(
                        angle: 0.2,
                        child: Text(
                          sfx!,
                          style: const TextStyle(
                            fontFamily: AppFonts.display,
                            fontSize: 26,
                            color: AppColors.pink,
                          ),
                        ),
                      ),
                    ),
                  MascotWidget(mood: mood, size: 170),
                  const SizedBox(height: 12),
                  SpeechBubble(
                    child: Text(
                      message,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium,
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 20),
              GlassButton(
                label: actionLabel!,
                onPressed: onAction,
                expand: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
