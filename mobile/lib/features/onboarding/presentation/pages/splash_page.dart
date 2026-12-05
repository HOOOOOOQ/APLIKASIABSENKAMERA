import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/glass_theme.dart';
import '../../../../core/widgets/glass_scaffold.dart';
import '../../../../core/widgets/mascot_widget.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../../../core/widgets/speed_lines.dart';

/// Splash screen: maskot muncul dengan efek speed-lines, lalu judul.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..forward();

  late final Animation<double> _mascotScale = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.65, curve: Curves.elasticOut),
  );

  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.3, 0.85, curve: Curves.easeOut),
  );

  late final Animation<double> _lines = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.8, curve: Curves.easeOutCubic),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final glass = GlassTheme.of(context);

    return GlassScaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _lines,
              builder: (context, _) => SpeedLines(
                color: glass.inkColor,
                opacity: 0.1,
                progress: _lines.value,
                innerRadiusFactor: 0.32,
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ScaleTransition(
                  scale: _mascotScale,
                  child: const MascotWidget(
                    mood: MascotMood.happy,
                    size: 210,
                    animate: false,
                  ),
                ),
                const SizedBox(height: 18),
                FadeTransition(
                  opacity: _fade,
                  child: Column(
                    children: [
                      ShaderMask(
                        shaderCallback: (bounds) =>
                            glass.accentGradient.createShader(bounds),
                        child: Text(
                          l10n.appName.toUpperCase(),
                          style: const TextStyle(
                            fontFamily: AppFonts.display,
                            fontSize: 58,
                            letterSpacing: 3,
                            color: Colors.white,
                            height: 1.05,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(l10n.tagline, style: Theme.of(context).textTheme.bodyMedium),
                    ],
                  ),
                ),
                const SizedBox(height: 36),
                FadeTransition(
                  opacity: _fade,
                  child: const SizedBox(
                    width: 150,
                    child: ShimmerBox(height: 8, borderRadius: 4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
