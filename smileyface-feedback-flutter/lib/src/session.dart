import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:smileyface_feedback/src/dictation.dart';
import 'package:smileyface_feedback/src/drawing.dart';
import 'package:smileyface_feedback/src/palette.dart';

typedef FeedbackSend = Future<bool> Function(
  String message,
  Uint8List screenshot,
);

/// One feedback, from the screenshot to sending it: the lines on the
/// screenshot, the message, typed or dictated, and whether it is being sent.
class FeedbackSession extends ChangeNotifier {
  new({required this.screenshot, required this._send}) {
    message.addListener(notifyListeners);
    focus.addListener(notifyListeners);
    dictation.addListener(notifyListeners);
  }

  /// The screenshot of the app, which the session disposes.
  final ui.Image screenshot;

  final FeedbackSend _send;

  final drawing = FeedbackDrawing();

  final message = TextEditingController();

  final focus = FocusNode();

  final dictation = Dictation();

  var _ink = inks.first;

  var _sending = false;

  var _failed = false;

  var _disposed = false;

  /// The color new lines are drawn with.
  Color get ink => _ink;

  set ink(Color value) {
    _ink = value;
    notifyListeners();
  }

  bool get sending => _sending;

  /// Whether the last send failed.
  bool get failed => _failed;

  /// Whether there is a message and nothing that stands in the way.
  bool get canSend =>
      !_sending && !dictation.listening && message.text.trim().isNotEmpty;

  /// Sends the message and the screenshot with its lines; whether it was
  /// sent. It stays sending once sent, until whoever shows it closes it.
  Future<bool> send() async {
    if (!canSend) return false;
    _sending = true;
    _failed = false;
    notifyListeners();
    final png = await drawing.render(screenshot);
    final sent = await _send(message.text.trim(), png);
    if (!sent && !_disposed) {
      _sending = false;
      _failed = true;
      notifyListeners();
    }
    return sent;
  }

  @override
  void dispose() {
    _disposed = true;
    screenshot.dispose();
    drawing.dispose();
    message.dispose();
    focus.dispose();
    dictation.dispose();
    super.dispose();
  }
}
