import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/glass_scaffold.dart';
import '../../../../core/widgets/manga_empty_state.dart';
import '../../../../core/widgets/mascot_widget.dart';

/// Tab jadwal — placeholder sampai Fase 4.
class SchedulePage extends StatelessWidget {
  const SchedulePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return GlassScaffold(
      appBar: GlassAppBar(title: l10n.schedule, showBackButton: false),
      body: Padding(
        padding: const EdgeInsets.only(bottom: 90),
        child: MangaEmptyState(
          title: l10n.scheduleEmptyTitle,
          message: l10n.scheduleEmptyDesc,
          mood: MascotMood.surprised,
          sfx: 'PING!',
        ),
      ),
    );
  }
}

/// Tab chat — placeholder sampai Fase 5.
class ChatPage extends StatelessWidget {
  const ChatPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return GlassScaffold(
      appBar: GlassAppBar(title: l10n.chat, showBackButton: false),
      body: Padding(
        padding: const EdgeInsets.only(bottom: 90),
        child: MangaEmptyState(
          title: l10n.chatEmptyTitle,
          message: l10n.chatEmptyDesc,
          mood: MascotMood.happy,
          sfx: 'DOKI!',
        ),
      ),
    );
  }
}
