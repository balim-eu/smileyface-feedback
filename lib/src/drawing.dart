import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

typedef FeedbackStroke = ({Color color, List<Offset> points});

/// The lines drawn on the screenshot, each point from 0 to 1 of its width and
/// height.
class FeedbackDrawing extends ChangeNotifier {
  final _strokes = <FeedbackStroke>[];

  List<FeedbackStroke> get strokes => List.unmodifiable(_strokes);

  bool get isEmpty => _strokes.isEmpty;

  void start(Offset point, Color color) {
    _strokes.add((color: color, points: [point]));
    notifyListeners();
  }

  void extend(Offset point) {
    if (_strokes.isEmpty) return;
    _strokes.last.points.add(point);
    notifyListeners();
  }

  void undo() {
    if (_strokes.isEmpty) return;
    _strokes.removeLast();
    notifyListeners();
  }

  /// The [screenshot] with the lines on it, as a PNG in its resolution.
  Future<Uint8List> render(ui.Image screenshot) async {
    final size = Size(
      screenshot.width.toDouble(),
      screenshot.height.toDouble(),
    );
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..drawImage(screenshot, Offset.zero, Paint());
    FeedbackPainter(this).paint(canvas, size);
    final picture = recorder.endRecording();
    final image = await picture.toImage(screenshot.width, screenshot.height);
    picture.dispose();
    try {
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      return png!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }
}

class FeedbackPainter extends CustomPainter {
  new(this.drawing) : super(repaint: drawing);

  final FeedbackDrawing drawing;

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in drawing.strokes) {
      final points = [
        for (final point in stroke.points)
          Offset(point.dx * size.width, point.dy * size.height),
      ];
      final paint = Paint()
        ..color = stroke.color
        ..strokeWidth = size.shortestSide * 0.016
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      if (points.length == 1) {
        canvas.drawCircle(
          points.first,
          paint.strokeWidth / 2,
          paint..style = PaintingStyle.fill,
        );
        continue;
      }
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 1; i < points.length - 1; i++) {
        final middle = Offset.lerp(points[i], points[i + 1], 0.5)!;
        path.quadraticBezierTo(
          points[i].dx,
          points[i].dy,
          middle.dx,
          middle.dy,
        );
      }
      path.lineTo(points.last.dx, points.last.dy);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(FeedbackPainter oldDelegate) =>
      oldDelegate.drawing != drawing;
}
