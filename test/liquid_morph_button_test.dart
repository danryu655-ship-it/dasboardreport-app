// LiquidMorphButton — animasi cairan ala Reel "Download and Invoice
// animation" (tombol pill -> lingkaran berisi cairan -> centang -> pill
// dengan label baru). Progres datang dari parent, widget tidak menebak.
import 'package:dasboardreport/widgets/liquid_morph_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _teal = Color(0xFF14B8A6);
const _lime = Color(0xFFA3E635);

Widget wrap(Widget child) {
  return MaterialApp(
    home: Scaffold(
      body: SizedBox(width: 320, child: child),
    ),
  );
}

void main() {
  group('LiquidMorphButton', () {
    testWidgets('idle: menampilkan label + ikon', (tester) async {
      await tester.pumpWidget(
        wrap(
          const LiquidMorphButton(
            label: 'Ekspor Data',
            doneLabel: 'Buka File',
            icon: Icons.download_rounded,
            accent: _teal,
            phase: LiquidPhase.idle,
          ),
        ),
      );
      expect(find.text('Ekspor Data'), findsOneWidget);
      expect(find.byIcon(Icons.download_rounded), findsOneWidget);
      expect(find.text('Buka File'), findsNothing);
    });

    testWidgets('running progress 1.0: menampilkan centang', (tester) async {
      await tester.pumpWidget(
        wrap(
          const LiquidMorphButton(
            label: 'Impor 12 Baris',
            doneLabel: 'Lihat Data',
            icon: Icons.upload_file_rounded,
            accent: _lime,
            phase: LiquidPhase.running,
            progress: 1.0,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    });

    testWidgets('done: setelah jeda centang, menampilkan doneLabel',
        (tester) async {
      await tester.pumpWidget(
        wrap(
          const LiquidMorphButton(
            label: 'Ekspor Data',
            doneLabel: 'Buka File',
            icon: Icons.download_rounded,
            accent: _teal,
            phase: LiquidPhase.idle,
          ),
        ),
      );
      // Pindah ke fase done: lingkaran + centang ditahan 650ms dulu.
      await tester.pumpWidget(
        wrap(
          const LiquidMorphButton(
            label: 'Ekspor Data',
            doneLabel: 'Buka File',
            icon: Icons.download_rounded,
            accent: _teal,
            phase: LiquidPhase.done,
            progress: 1.0,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Buka File'), findsOneWidget);
    });

    testWidgets('done ditekan: memanggil onDonePressed', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        wrap(
          LiquidMorphButton(
            label: 'Impor 3 Baris',
            doneLabel: 'Lihat Data',
            icon: Icons.upload_file_rounded,
            accent: _lime,
            phase: LiquidPhase.done,
            progress: 1.0,
            onDonePressed: () => tapped = true,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Lihat Data'));
      expect(tapped, isTrue);
    });
  });
}
