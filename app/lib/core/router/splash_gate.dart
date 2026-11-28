import 'package:flutter/foundation.dart';

/// Opens when the splash has been shown long enough (or was tapped). The
/// router listens to it: leaving the splash needs the gate open AND the
/// session known (authRedirect). The minimum time never delays the session
/// check, which runs at the same time.
class SplashGate extends ChangeNotifier {
  SplashGate({this._finished = false});

  bool _finished;
  bool get finished => _finished;

  void finish() {
    if (_finished) return;
    _finished = true;
    notifyListeners();
  }
}
