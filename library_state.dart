import 'package:flutter/material.dart';

class LibraryState extends ChangeNotifier {
  bool _needsRefresh = false;

  bool get needsRefresh => _needsRefresh;

  void triggerRefresh() {
    _needsRefresh = true;
    notifyListeners();
  }

  void clearRefresh() {
    _needsRefresh = false;
  }
}