import 'package:flutter/material.dart';
import 'package:vector_graphics/vector_graphics.dart' as vector;

/// Decode the prepared vector once, ahead of navigation, and keep it for reuse.
class MapArtwork {
  static const asset = 'assets/images/map_screen/background.vec';
  static vector.PictureInfo? _picture;
  static Future<vector.PictureInfo>? _loading;

  static vector.PictureInfo? get picture => _picture;

  static Future<vector.PictureInfo> prepare() => _loading ??= vector.vg
      .loadPicture(const vector.AssetBytesLoader(asset), null)
      .then((picture) {
        _picture = picture;
        return picture;
      });
}

class MapBackground extends StatelessWidget {
  const MapBackground({super.key});

  Widget _paint(vector.PictureInfo picture) =>
      CustomPaint(painter: _MapPicturePainter(picture), size: Size.infinite);

  @override
  Widget build(BuildContext context) {
    final picture = MapArtwork.picture;
    if (picture != null) return _paint(picture);
    return FutureBuilder<vector.PictureInfo>(
      future: MapArtwork.prepare(),
      builder: (context, snapshot) => snapshot.hasData
          ? _paint(snapshot.data!)
          : const ColoredBox(color: Color(0xff5dc9df)),
    );
  }
}

class _MapPicturePainter extends CustomPainter {
  const _MapPicturePainter(this.picture);
  final vector.PictureInfo picture;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(
      size.width / picture.size.width,
      size.height / picture.size.height,
    );
    canvas.drawPicture(picture.picture);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MapPicturePainter oldDelegate) =>
      oldDelegate.picture != picture;
}
