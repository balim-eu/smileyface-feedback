import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The bottom right corner of the window, where the smiley starts.
const corner = Offset(1, 1);

/// What the feedback keeps on the device, for the app: where the tester put
/// the smiley and whether the intro is to show. Without storage, e.g. where
/// the platform has none, it keeps nothing: the smiley starts in its corner
/// and the intro shows as if for the first time.
class FeedbackStore {
  new _(this._preferences);

  /// The store of the device, or one that keeps nothing.
  static Future<FeedbackStore> load() async {
    try {
      return FeedbackStore._(await SharedPreferences.getInstance());
    } on Object {
      return FeedbackStore._(null);
    }
  }

  static const _x = 'smileyface-feedback.position.x';
  static const _y = 'smileyface-feedback.position.y';
  static const _introHidden = 'smileyface-feedback.intro-hidden';

  /// Whether the intro showed since the app started: it shows as the app
  /// opens, not again on every screen.
  static var _introShown = false;

  final SharedPreferences? _preferences;

  /// Where the tester put the smiley, from 0 to 1 of the room it has, the
  /// corner unless they moved it.
  Offset get position {
    final x = _preferences?.getDouble(_x);
    final y = _preferences?.getDouble(_y);
    if (x == null || y == null || !_unit(x) || !_unit(y)) return corner;
    return Offset(x, y);
  }

  /// Keeps where the tester put the smiley; the corner forgets it.
  void keepPosition(Offset position) {
    final preferences = _preferences;
    if (preferences == null) return;
    if (position == corner) {
      unawaited(preferences.remove(_x));
      unawaited(preferences.remove(_y));
    } else {
      unawaited(preferences.setDouble(_x, position.dx));
      unawaited(preferences.setDouble(_y, position.dy));
    }
  }

  /// Whether the intro is to show as the app opens: until the tester ticks
  /// "Don't show again", once each time the app starts.
  bool get introDue =>
      !_introShown && _preferences?.getBool(_introHidden) != true;

  /// The intro showed since the app started.
  void markIntroShown() => _introShown = true;

  /// The tester ticked "Don't show again".
  void hideIntro() {
    final preferences = _preferences;
    if (preferences != null) unawaited(preferences.setBool(_introHidden, true));
  }

  /// The intro as if the app just started, for tests through
  /// SmileyfaceFeedback.resetIntro.
  static void resetLaunch() => _introShown = false;

  static bool _unit(double value) => value >= 0 && value <= 1;
}
