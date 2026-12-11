import 'package:flutter/material.dart';
import 'screens.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.instance.load();
  runApp(const EsApp());
}

class EsApp extends StatelessWidget {
  const EsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FLC ES',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: Store.instance.setupDone ? const HomeScreen() : const SetupScreen(),
    );
  }
}
