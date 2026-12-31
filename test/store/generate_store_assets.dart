/// Renders the Play Store feature graphic (F27-T21).
///
///     flutter test test/store/generate_store_assets.dart --update-goldens
///     dart run tool/store/finalize_store_assets.dart
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// The brand, from CLAUDE.md's design system (Waraqti.dc.html).
const Color _brandTeal = Color(0xFF0E7C86);
const Color _deepTeal = Color(0xFF0A5C64);
const Color _mint = Color(0xFF34D0B4);

const double _featureWidth = 1024;
const double _featureHeight = 500;

void main() {
  testWidgets('feature graphic (1024 x 500)', (tester) async {
    // Exactly Play's size, scaled down for several placements — so device
    // pixel ratio 1 and no retina trickery.
    tester.view.physicalSize = const Size(_featureWidth, _featureHeight);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final mark = await _decode(
      tester,
      File('assets/images/3.0x/brand_mark.png'),
    );

    await tester.pumpWidget(_FeatureGraphic(mark: mark));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(_FeatureGraphic),
      matchesGoldenFile('../../store/feature-graphic.png'),
    );
  });
}

/// Decodes an image off disk into a `ui.Image`.
///
/// Read as a file rather than through `Image.file` on purpose: an image
/// decodes asynchronously, and in a widget test that decode never completes
/// unless it is driven inside `runAsync` — the trap that makes golden tests
/// render a blank box where a picture should be. Decoding here, once, and
/// handing the finished image to `RawImage` leaves nothing asynchronous in the
/// widget tree at all.
Future<ui.Image> _decode(WidgetTester tester, File file) async {
  final bytes = file.readAsBytesSync();
  late ui.Image image;
  await tester.runAsync(() async {
    final codec = await ui.instantiateImageCodec(bytes);
    image = (await codec.getNextFrame()).image;
  });
  return image;
}

// ── The feature graphic ───────────────────────────────────────────────────

/// The mark, the name, and what the app is for.
///
/// Right-to-left, because the listing it heads is Arabic. Everything is kept
/// well inside the edges: Play crops this image differently in different
/// placements, and anything near a border is the first thing to be lost.
class _FeatureGraphic extends StatelessWidget {
  const _FeatureGraphic({required this.mark});

  final ui.Image mark;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SizedBox(
        width: _featureWidth,
        height: _featureHeight,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [_brandTeal, _deepTeal],
            ),
          ),
          child: Stack(
            children: [
              // A soft glow behind the mark, the device the launch screen
              // uses, so the two read as one brand rather than two designs.
              Positioned(right: 60, top: 40, child: _glow(420, 0.22)),
              Padding(
                padding: const EdgeInsets.fromLTRB(72, 56, 72, 56),
                child: Row(
                  children: [
                    SizedBox(
                      width: 240,
                      height: 240,
                      child: RawImage(image: mark, fit: BoxFit.contain),
                    ),
                    const SizedBox(width: 56),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ورقتي بتقول إيه؟',
                            style: _text(68, FontWeight.w800, Colors.white),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'صوّر ورقتك، والتطبيق يقراها ويشرحهالك',
                            style: _text(
                              32,
                              FontWeight.w600,
                              Colors.white.withValues(alpha: 0.92),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'المواعيد والمبالغ والمطلوب منك، بالعربي',
                            style: _text(
                              26,
                              FontWeight.w500,
                              Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The soft mint glow both the feature graphic and the panels use.
Widget _glow(double size, double strength) => Container(
  width: size,
  height: size,
  decoration: BoxDecoration(
    shape: BoxShape.circle,
    gradient: RadialGradient(
      colors: [
        _mint.withValues(alpha: strength),
        _mint.withValues(alpha: 0),
      ],
    ),
  ),
);

TextStyle _text(double size, FontWeight weight, Color color) => TextStyle(
  fontFamily: 'Cairo',
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: 1.4,
  // No `MaterialApp` above these widgets, so nothing else would turn the
  // underline off.
  decoration: TextDecoration.none,
);
