import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absen/core/widgets/glass_bottom_nav.dart';
import 'package:smart_absen/core/widgets/glass_button.dart';
import 'package:smart_absen/core/widgets/glass_card.dart';
import 'package:smart_absen/core/widgets/glass_text_field.dart';
import 'package:smart_absen/core/widgets/manga_empty_state.dart';
import 'package:smart_absen/core/widgets/manga_panel.dart';
import 'package:smart_absen/core/widgets/shimmer.dart';
import 'package:smart_absen/core/widgets/speech_bubble.dart';

import '../helpers/test_harness.dart';

void main() {
  group('GlassButton', () {
    testWidgets('memanggil onPressed saat ditekan', (tester) async {
      var pressed = 0;

      await tester.pumpWidget(
        buildTestApp(
          child: Scaffold(
            body: Center(
              child: GlassButton(
                label: 'Masuk',
                onPressed: () => pressed++,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Masuk'), findsOneWidget);
      await tester.tap(find.text('Masuk'));
      await tester.pump();

      expect(pressed, 1);

      await finishTestApp(tester);
    });

    testWidgets('menampilkan loading dan tidak bisa ditekan', (tester) async {
      var pressed = 0;

      await tester.pumpWidget(
        buildTestApp(
          child: Scaffold(
            body: Center(
              child: GlassButton(
                label: 'Simpan',
                isLoading: true,
                onPressed: () => pressed++,
              ),
            ),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.text('Simpan'), warnIfMissed: false);
      await tester.pump();

      expect(pressed, 0);

      await finishTestApp(tester);
    });
  });

  group('MangaEmptyState', () {
    testWidgets('menampilkan judul, pesan, dan tombol aksi', (tester) async {
      var tapped = 0;

      await tester.pumpWidget(
        buildTestApp(
          child: Scaffold(
            body: MangaEmptyState(
              title: 'Belum ada data',
              message: 'Yuk mulai absen!',
              sfx: 'PING!',
              actionLabel: 'Coba Lagi',
              onAction: () => tapped++,
            ),
          ),
        ),
      );

      expect(find.text('Belum ada data'), findsOneWidget);
      expect(find.text('Yuk mulai absen!'), findsOneWidget);
      expect(find.text('PING!'), findsOneWidget);

      await tester.tap(find.text('Coba Lagi'));
      await tester.pump();

      expect(tapped, 1);

      await finishTestApp(tester);
    });
  });

  group('Komponen dasar', () {
    testWidgets('SpeechBubble, MangaPanel, GlassCard, dan Shimmer tampil',
        (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          child: Scaffold(
            body: ListView(
              children: const [
                SpeechBubble(child: Text('Halo!')),
                MangaPanel(caption: '01', child: Text('Panel manga')),
                GlassCard(child: Text('Kartu kaca')),
                ShimmerBox(width: 120, height: 12),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Halo!'), findsOneWidget);
      expect(find.text('Panel manga'), findsOneWidget);
      expect(find.text('Kartu kaca'), findsOneWidget);
      expect(find.byType(ShimmerBox), findsOneWidget);

      await finishTestApp(tester);
    });

    testWidgets('GlassBottomNav memanggil onTap dengan indeks benar',
        (tester) async {
      var tappedIndex = -1;

      await tester.pumpWidget(
        buildTestApp(
          child: Scaffold(
            bottomNavigationBar: GlassBottomNav(
              items: const [
                GlassNavItem(
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  label: 'Beranda',
                ),
                GlassNavItem(
                  icon: Icons.chat_outlined,
                  activeIcon: Icons.chat_rounded,
                  label: 'Chat',
                ),
              ],
              currentIndex: 0,
              onTap: (index) => tappedIndex = index,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Chat'));
      await tester.pump();

      expect(tappedIndex, 1);

      await finishTestApp(tester);
    });

    testWidgets('GlassTextField menampilkan pesan validasi', (tester) async {
      final formKey = GlobalKey<FormState>();

      await tester.pumpWidget(
        buildTestApp(
          child: Scaffold(
            body: Form(
              key: formKey,
              child: GlassTextField(
                label: 'Email',
                validator: (value) =>
                    (value == null || value.isEmpty) ? 'Wajib diisi' : null,
              ),
            ),
          ),
        ),
      );

      expect(formKey.currentState!.validate(), isFalse);
      await tester.pump();

      expect(find.text('Wajib diisi'), findsOneWidget);

      await finishTestApp(tester);
    });
  });
}
