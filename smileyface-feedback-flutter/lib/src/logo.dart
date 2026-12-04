import 'dart:ui';

/// The logo of smileyface, as smileyface-web and smileyface-app draw it: the
/// winking face on a yellow square, its corners rounded by 0.2237 of its side
/// as iOS rounds an icon's. Its face is in the logo's units, a square of 32
/// from 1 to 33: the left eye open, the right one winking, the smile.
abstract final class FeedbackLogo {
  /// How round the square's corners are, of its side.
  static const corner = 0.2237;

  static const yellow = Color(0xFFFFC93C);

  static const ink = Color(0xFF141414);

  /// The square of the logo that fills [rect].
  static RRect square(Rect rect) => RRect.fromRectAndRadius(
    rect,
    Radius.circular(rect.shortestSide * corner),
  );

  /// The face on the square of [rect] in [ink]: its left eye open by [open],
  /// from 0, closed, to 1, the wink and the smile.
  static void paintFace(
    Canvas canvas,
    Rect rect, {
    Color ink = ink,
    double open = 1,
  }) {
    final unit = rect.shortestSide / 32;
    Offset at(double u, double v) =>
        rect.topLeft + Offset((u - 1) * unit, (v - 1) * unit);
    Path curve(List<double> points) {
      final [u0, v0, u1, v1, u2, v2, u3, v3] = points;
      final start = at(u0, v0);
      final first = at(u1, v1);
      final second = at(u2, v2);
      final end = at(u3, v3);
      return Path()
        ..moveTo(start.dx, start.dy)
        ..cubicTo(first.dx, first.dy, second.dx, second.dy, end.dx, end.dy);
    }

    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2 * unit
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawOval(
        Rect.fromCenter(
          center: at(12, 14),
          width: 4 * unit,
          height: 4 * unit * open,
        ),
        Paint()..color = ink,
      )
      ..drawPath(
        curve(const [20, 14.9, 20.5, 12.3, 23.5, 12.3, 24, 14.9]),
        stroke,
      )
      ..drawPath(
        curve(const [10.5, 20.5, 14, 24.5, 20, 24.5, 23.5, 20.5]),
        stroke,
      );
  }
}
