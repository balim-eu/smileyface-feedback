import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Turns what the tester says into text at the end of the message, with the
/// speech recognition of the platform.
class Dictation extends ChangeNotifier {
  // One instance per app, which takes its listeners on the first initialize
  // only: each dictation sets and removes them itself.
  final _speech = SpeechToText();

  var _listening = false;

  var _unavailable = false;

  var _disposed = false;

  bool get listening => _listening;

  /// Whether the platform has no speech recognition, found on the first start.
  bool get unavailable => _unavailable;

  Future<void> start(TextEditingController message) async {
    try {
      _unavailable = !(_speech.isAvailable || await _speech.initialize());
    } on Object {
      _unavailable = true;
    }
    if (_disposed) return;
    if (_unavailable) {
      notifyListeners();
      return;
    }
    _speech
      ..statusListener = ((status) =>
          _set(listening: status == SpeechToText.listeningStatus))
      ..errorListener = ((_) => _set(listening: false));
    final before = message.text.trimRight();
    try {
      await _speech.listen(
        onResult: (result) {
          if (_disposed) return;
          final text = [
            if (before.isNotEmpty) before,
            result.recognizedWords,
          ].join(' ');
          message.value = TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          );
        },
        listenOptions: SpeechListenOptions(
          listenMode: ListenMode.dictation,
          cancelOnError: true,
        ),
      );
    } on Object {
      _set(listening: false);
    }
  }

  Future<void> stop() => _speech.stop();

  void _set({required bool listening}) {
    if (_disposed || _listening == listening) return;
    _listening = listening;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _speech
      ..statusListener = null
      ..errorListener = null;
    unawaited(_speech.cancel());
    super.dispose();
  }
}
