import 'package:flutter/widgets.dart';

/// Bricolage Grotesque, the headings of smileyface.dev.
const headingFont = 'packages/smileyface_feedback/BricolageGrotesque';

/// Figtree, the text of smileyface.dev.
const textFont = 'packages/smileyface_feedback/Figtree';

/// The inks to draw on the screenshot with, the first by default.
const inks = [
  Color(0xFFEF4444),
  Color(0xFFFFC93C),
  Color(0xFF3B82F6),
  Color(0xFFFFFFFF),
  Color(0xFF141414),
];

/// The look of smileyface, as smileyface-dev's tokens, apart from the app's
/// theme: light is ink #141414 on cream #FBFAF6 with white cards and line
/// #E4DFD2, dark #EDEDEF on ink #0A0A0B with cards #111113 and line #232326,
/// the yellow #FFC93C of the smiley in both. Light or dark as the device is.
enum FeedbackPalette {
  light(
    background: Color(0xFFFBFAF6),
    surface: Color(0xFFFFFFFF),
    text: Color(0xFF141414),
    muted: Color(0xFF5C5C62),
    line: Color(0xFFE4DFD2),
    shadow: Color(0x29141414),
    barrier: Color(0x520A0A0B),
    accent: Color(0xFFFFC93C),
    accentPressed: Color(0xFFFFD76A),
    onAccent: Color(0xFF141414),
    error: Color(0xFFD92D20),
    onError: Color(0xFFFFFFFF),
    focus: Color(0xFF141414),
    focusRing: Color(0x47B45309),
  ),
  dark(
    background: Color(0xFF0A0A0B),
    surface: Color(0xFF111113),
    text: Color(0xFFEDEDEF),
    muted: Color(0xFFA1A1A6),
    line: Color(0xFF232326),
    shadow: Color(0x80000000),
    barrier: Color(0x99050506),
    accent: Color(0xFFFFC93C),
    accentPressed: Color(0xFFFFD76A),
    onAccent: Color(0xFF0A0A0B),
    error: Color(0xFFFF6467),
    onError: Color(0xFF0A0A0B),
    focus: Color(0xFFEDEDEF),
    focusRing: Color(0x47FFC93C),
  );

  new({
    required this.background,
    required this.surface,
    required this.text,
    required this.muted,
    required this.line,
    required this.shadow,
    required this.barrier,
    required this.accent,
    required this.accentPressed,
    required this.onAccent,
    required this.error,
    required this.onError,
    required this.focus,
    required this.focusRing,
  });

  static FeedbackPalette of(BuildContext context) =>
      MediaQuery.platformBrightnessOf(context) == Brightness.dark
      ? dark
      : light;

  /// Behind the page, and the field of the message.
  final Color background;

  /// Cards and bars.
  final Color surface;

  final Color text;

  final Color muted;

  final Color line;

  final Color shadow;

  /// Over the app behind a dialog.
  final Color barrier;

  /// The yellow of smileyface.dev, of the send button and the smiley.
  final Color accent;

  /// The accent while Send is pressed or hovered.
  final Color accentPressed;

  /// What stands on [accent].
  final Color onAccent;

  final Color error;

  /// What stands on [error], e.g. the microphone while it listens.
  final Color onError;

  /// The border of the message while it has the focus.
  final Color focus;

  /// The ring around the message while it has the focus.
  final Color focusRing;
}
