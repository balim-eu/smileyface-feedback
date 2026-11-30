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

/// The look of smileyface.dev, apart from the app's theme: ink #141414, cream
/// #FBFAF6, paper #FFFFFF, line #E6E3DA and yellow #FFC93C. Dark mode follows
/// the dark sections of the website: ink background, cream text and yellow
/// buttons.
enum FeedbackPalette {
  light(
    background: Color(0xFFFBFAF6),
    surface: Color(0xFFFFFFFF),
    text: Color(0xFF141414),
    muted: Color(0xFF6E6B62),
    line: Color(0xFFE6E3DA),
    shadow: Color(0x29141414),
    barrier: Color(0x52141414),
    accent: Color(0xFFFFC93C),
    onAccent: Color(0xFF141414),
    error: Color(0xFFD92D20),
    focus: Color(0xFFD9A300),
    focusRing: Color(0x59FFC93C),
  ),
  dark(
    background: Color(0xFF141414),
    surface: Color(0xFF1E1D1B),
    text: Color(0xFFFBFAF6),
    muted: Color(0xFFB8B4A8),
    line: Color(0xFF3A3833),
    shadow: Color(0x80000000),
    barrier: Color(0x99000000),
    accent: Color(0xFFFFC93C),
    onAccent: Color(0xFF141414),
    error: Color(0xFFFF6467),
    focus: Color(0xFFFFC93C),
    focusRing: Color(0x40FFC93C),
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
    required this.onAccent,
    required this.error,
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

  /// What stands on [accent].
  final Color onAccent;

  final Color error;

  /// The border of the message while it has the focus.
  final Color focus;

  /// The ring around the message while it has the focus.
  final Color focusRing;
}
