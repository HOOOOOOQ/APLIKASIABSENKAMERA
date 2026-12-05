import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/router_refresh.dart';
import '../../../../core/storage/local_storage.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/glass_theme.dart';
import '../../../../core/widgets/glass_button.dart';
import '../../../../core/widgets/glass_scaffold.dart';
import '../../../../core/widgets/manga_panel.dart';
import '../../../../core/widgets/mascot_widget.dart';
import '../../../../core/widgets/speech_bubble.dart';

class _OnboardingData {
  const _OnboardingData({
    required this.title,
    required this.description,
    required this.sfx,
    required this.mood,
    required this.color,
    required this.angle,
  });

  final String title;
  final String description;
  final String sfx;
  final MascotMood mood;
  final Color color;
  final double angle;
}

/// Onboarding 3 halaman. Ditampilkan sekali saja sebelum login.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final PageController _pageController = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(localStorageProvider).setHasSeenOnboarding(true);
    ref.read(routerRefreshProvider).refresh();
  }

  void _next(int total) {
    if (_index >= total - 1) {
      _finish();
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final glass = GlassTheme.of(context);

    final pages = <_OnboardingData>[
      _OnboardingData(
        title: l10n.onboardingTitle1,
        description: l10n.onboardingDesc1,
        sfx: 'DOKI!',
        mood: MascotMood.happy,
        color: AppColors.amber,
        angle: -0.02,
      ),
      _OnboardingData(
        title: l10n.onboardingTitle2,
        description: l10n.onboardingDesc2,
        sfx: 'PING!',
        mood: MascotMood.surprised,
        color: AppColors.pink,
        angle: 0.015,
      ),
      _OnboardingData(
        title: l10n.onboardingTitle3,
        description: l10n.onboardingDesc3,
        sfx: 'SUGOI!',
        mood: MascotMood.happy,
        color: AppColors.mint,
        angle: -0.015,
      ),
    ];

    return GlassScaffold(
      body: Column(
        children: [
          Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.only(top: 4, right: 8),
              child: TextButton(
                onPressed: _finish,
                child: Text(
                  l10n.skip,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: pages.length,
              onPageChanged: (index) => setState(() => _index = index),
              itemBuilder: (context, index) => _OnboardingSlide(
                data: pages[index],
                pageNumber: index + 1,
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(pages.length, (index) {
              final active = index == _index;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: active ? 28 : 8,
                height: 8,
                decoration: BoxDecoration(
                  gradient: active ? glass.accentGradient : null,
                  color: active
                      ? null
                      : theme.colorScheme.onSurface.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
          const SizedBox(height: 22),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: GlassButton(
              label: _index == pages.length - 1 ? l10n.start : l10n.next,
              icon: _index == pages.length - 1
                  ? Icons.rocket_launch_rounded
                  : Icons.arrow_forward_rounded,
              onPressed: () => _next(pages.length),
            ),
          ),
          const SizedBox(height: 18),
        ],
      ),
    );
  }
}

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({required this.data, required this.pageNumber});

  final _OnboardingData data;
  final int pageNumber;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 8),
      child: Column(
        children: [
          MangaPanel(
            angle: data.angle,
            caption: '0$pageNumber',
            padding: const EdgeInsets.fromLTRB(20, 34, 20, 20),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: Transform.rotate(
                    angle: 0.18,
                    child: Text(
                      data.sfx,
                      style: TextStyle(
                        fontFamily: AppFonts.display,
                        fontSize: 34,
                        color: data.color,
                        shadows: [
                          Shadow(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.85),
                            offset: const Offset(2, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                MascotWidget(mood: data.mood, size: 190),
              ],
            ),
          ),
          const SizedBox(height: 30),
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineLarge,
          ),
          const SizedBox(height: 16),
          SpeechBubble(
            child: Text(
              data.description,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}
