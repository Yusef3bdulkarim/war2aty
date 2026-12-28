import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import 'film_picture.dart';

class FilmReel {
  FilmReel({required this.bundle, required this.pixelsPerUnit});

  final AssetBundle bundle;
  final double pixelsPerUnit;

  final Map<FilmPicture, ui.Image> _pictures = {};
  Set<FilmPicture> _wanted = {};
  bool _isDisposed = false;

  ui.Image? operator [](FilmPicture picture) => _pictures[picture];

  Future<void> hold(Set<FilmPicture> pictures) async {
    _wanted = pictures;
    for (final picture in FilmPicture.values) {
      if (!pictures.contains(picture)) _pictures.remove(picture)?.dispose();
    }
    for (final picture in pictures) {
      if (_isDisposed || !_wanted.contains(picture)) continue;
      if (_pictures.containsKey(picture)) continue;
      final image = await _decode(picture);
      if (_isDisposed ||
          !_wanted.contains(picture) ||
          _pictures.containsKey(picture)) {
        image.dispose();
      } else {
        _pictures[picture] = image;
      }
    }
  }

  void dispose() {
    _isDisposed = true;
    for (final image in _pictures.values) {
      image.dispose();
    }
    _pictures.clear();
  }

  Future<ui.Image> _decode(FilmPicture picture) async {
    final buffer = await bundle.loadBuffer(picture.assetPath);
    final codec = await ui.instantiateImageCodecWithSize(
      buffer,
      getTargetSize: (width, height) => ui.TargetImageSize(
        width: math.min(width, (picture.size.width * pixelsPerUnit).ceil()),
      ),
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }
}
