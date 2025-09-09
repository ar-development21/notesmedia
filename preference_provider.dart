import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PreferenceProvider extends ChangeNotifier {
  String? _userPreference;
  String? get userPreference => _userPreference;

  PreferenceProvider() {
    _loadPreference();
  }

  /// Loads the user's preference from SharedPreferences when the app starts.
  Future<void> _loadPreference() async {
    final prefs = await SharedPreferences.getInstance();
    _userPreference = prefs.getString('userPreference');
    notifyListeners();
  }

  /// Updates the user's preference, saves it to SharedPreferences,
  /// and notifies any listening widgets about the change.
  Future<void> updatePreference(String newPreference) async {
    // Only update if the preference has actually changed.
    if (_userPreference == newPreference) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userPreference', newPreference);
    _userPreference = newPreference;

    // This is the crucial part that informs other widgets to rebuild.
    notifyListeners();
  }
}
