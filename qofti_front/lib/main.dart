import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth.dart';
import 'splash_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadAuth();
  final prefs = await SharedPreferences.getInstance();
  final seenLanding = prefs.getBool('seen_landing') ?? false;
  runApp(QoftiApp(seenLanding: seenLanding));
}

class QoftiApp extends StatelessWidget {
  final bool seenLanding;
  const QoftiApp({super.key, required this.seenLanding});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Qofti',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorSchemeSeed: const Color(0xFF2E7D32),
          useMaterial3: true,
        ),
        home: SplashPage(seenLanding: seenLanding),
      );
}