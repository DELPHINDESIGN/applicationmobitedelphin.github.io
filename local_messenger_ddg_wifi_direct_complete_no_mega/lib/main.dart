
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/home.dart';
import 'services/db.dart';
import 'models/user.dart';
import 'providers/theme_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await DatabaseService.init();
  runApp(MyApp(databaseService: db));
}

class MyApp extends StatelessWidget {
  final DatabaseService databaseService;
  MyApp({required this.databaseService});
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: Consumer<ThemeProvider>(builder: (context, theme, _) {
        return MaterialApp(
          title: 'Local Messenger (DDG)',
          theme: theme.lightTheme,
          darkTheme: theme.darkTheme,
          themeMode: theme.themeMode,
          home: HomeScreen(databaseService: databaseService),
        );
      }),
    );
  }
}
