import 'package:flutter/foundation.dart';

/// Links the activity screen with whatever interaction is on the tray.
class ActivityController extends ChangeNotifier {
  ActivityController({this.speakNames = false});
  final bool speakNames;
  bool _ready = false;
  String? _hint;
  int demos = 0, touches = 0;

  /// Set by the interaction. Plays its demonstration and completes when the tray is as it was.
  Future<void> Function()? demo;

  bool get ready => _ready;
  set ready(bool v) {
    if (v != _ready) {
      _ready = v;
      notifyListeners();
    }
  }

  /// Key of a neutral line of guidance, shown quietly and never spoken unasked.
  String? get hint => _hint;
  set hint(String? v) {
    if (v != _hint) {
      _hint = v;
      notifyListeners();
    }
  }

  void touched() => touches++;
}
