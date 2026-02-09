import 'package:flutter/foundation.dart';

class ModalInsetsController {
  ModalInsetsController._();

  static final ValueNotifier<int> _activeCount = ValueNotifier<int>(0);

  static ValueListenable<int> get activeCount => _activeCount;

  static void push() {
    _activeCount.value += 1;
  }

  static void pop() {
    if (_activeCount.value > 0) {
      _activeCount.value -= 1;
    }
  }
}
