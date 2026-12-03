import 'dart:math' as math;

import 'package:dasboardreport/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Warna kartu mengikuti aksen (2.9.36): keempat kartu Ringkasan Beranda
/// memakai gradasi aksen pilihan user, bukan lagi warna tetap
/// ungu/biru/hijau/oranye. Murni logika warna — tidak menyentuh widget.

double _linearize(double s) =>
    s <= 0.03928 ? s / 12.92 : math.pow((s + 0.055) / 1.055, 2.4).toDouble();

double _luminance(Color c) =>
    0.2126 * _linearize(c.r) +
    0.7152 * _linearize(c.g) +
    0.0722 * _linearize(c.b);

/// Rasio kontras WCAG antara dua warna (1..21).
double _contrast(Color a, Color b) {
  final l1 = _luminance(a);
  final l2 = _luminance(b);
  final hi = math.max(l1, l2);
  final lo = math.min(l1, l2);
  return (hi + 0.05) / (lo + 0.05);
}

/// Jarak hue melingkar dalam derajat (0..180).
double _hueDistance(double a, double b) {
  final d = (a - b).abs() % 360;
  return d > 180 ? 360 - d : d;
}

void main() {
  group('summaryCardColors (kartu ikut aksen, 2.9.36)', () {
    for (final accent in AppAccent.options) {
      test('aksen ${accent.labelKey}: 4 warna, berbeda, makin gelap', () {
        final colors = summaryCardColors(accent.color);
        expect(colors.length, 4);
        // Kartu pertama = aksen utuh.
        expect(colors[0], accent.color);
        // Keempatnya jelas berbeda satu sama lain.
        expect(colors.toSet().length, 4);
        // Tangga lightness menurun (makin gelap).
        final lightness = colors
            .map((c) => HSLColor.fromColor(c).lightness)
            .toList();
        for (var i = 0; i < lightness.length - 1; i++) {
          expect(lightness[i], greaterThan(lightness[i + 1]));
        }
        // Hue tetap dekat dengan hue aksen (gradasi, bukan warna lain).
        final accentHue = HSLColor.fromColor(accent.color).hue;
        for (final c in colors) {
          expect(
            _hueDistance(HSLColor.fromColor(c).hue, accentHue),
            lessThanOrEqualTo(15),
          );
        }
        // Teks putih tetap terbaca di semua kartu (kontras >= 2.5 —
        // aksen dasar sendiri di desain lama sudah dipakai dengan teks
        // putih, dan semua turunan lebih gelap).
        for (final c in colors) {
          expect(_contrast(Colors.white, c), greaterThanOrEqualTo(2.5));
        }
      });
    }

    test('aksen berbeda menghasilkan palet kartu berbeda', () {
      final purple = summaryCardColors(AppColors.purple);
      final green = summaryCardColors(AppColors.green);
      expect(purple, isNot(equals(green)));
      // Kartu pertama selalu aksennya masing-masing.
      expect(purple[0], AppColors.purple);
      expect(green[0], AppColors.green);
    });
  });

  group('balanceGradientColors (kartu saldo ikut aksen, 2.9.36)', () {
    test('gradasi aksen -> aksen digelapkan', () {
      for (final accent in AppAccent.options) {
        final gradient = balanceGradientColors(accent.color);
        expect(gradient.length, 2);
        expect(gradient[0], accent.color);
        expect(
          HSLColor.fromColor(gradient[1]).lightness,
          lessThan(HSLColor.fromColor(gradient[0]).lightness),
        );
        // Teks putih terbaca di kedua ujung gradasi.
        for (final c in gradient) {
          expect(_contrast(Colors.white, c), greaterThanOrEqualTo(2.5));
        }
      }
    });
  });
}
