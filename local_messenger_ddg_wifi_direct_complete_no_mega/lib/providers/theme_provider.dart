
import 'package:flutter/material.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeMode themeMode = ThemeMode.system;
  ThemeData get lightTheme => ThemeData(brightness: Brightness.light, primarySwatch: Colors.blue);
  ThemeData get darkTheme => ThemeData(brightness: Brightness.dark, primarySwatch: Colors.blueGrey);
  void toggleDark() {
    themeMode = themeMode==ThemeMode.dark?ThemeMode.light:ThemeMode.dark;
    notifyListeners();
  }
}
