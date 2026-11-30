/// What the feedback says, English unless given.
class SmileyfaceFeedbackTexts {
  const new({
    this.title = 'Feedback',
    this.cancel = 'Cancel',
    this.send = 'Send',
    this.sending = 'Sending…',
    this.message = 'What should be different?',
    this.hint = 'Draw on the screenshot',
    this.undo = 'Undo',
    this.dictate = 'Dictate',
    this.stopDictating = 'Stop dictating',
    this.listening = 'Listening…',
    this.speechUnavailable = 'Speech recognition is not available.',
    this.failed = 'It could not be sent. Try again.',
    this.open = 'Send feedback',
    this.close = 'Close',
  });

  /// The title of the page, and of the smiley while the pointer is on it.
  final String title;

  /// The button that closes the page without sending.
  final String cancel;

  /// The button that sends the feedback.
  final String send;

  /// The send button while it sends.
  final String sending;

  /// The hint of the message field.
  final String message;

  /// What the screenshot says until the tester draws on it.
  final String hint;

  /// The button that takes the last line back.
  final String undo;

  /// The microphone button, for screen readers.
  final String dictate;

  /// The microphone button while it listens, for screen readers.
  final String stopDictating;

  /// What the page says while it listens.
  final String listening;

  /// What the page says when the platform has no speech recognition.
  final String speechUnavailable;

  /// What the page says when sending failed.
  final String failed;

  /// The smiley of desktops and the web, for screen readers.
  final String open;

  /// The close button of the dialog, for screen readers.
  final String close;
}
