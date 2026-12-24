import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'catalog.dart';
import 'firebase_options.dart';
import 'iap.dart';
import 'screens/home.dart';
import 'screens/login.dart';

final iap = Iap();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: NexusFirebase.ios);
  await Catalog.load();
  iap.init();
  runApp(const NexusApp());
}

const bg = Color(0xFF0D1117);
const card = Color(0xFF161C24);
const gold = Color(0xFFE8B04A);

class NexusApp extends StatelessWidget {
  const NexusApp({super.key});
  @override
  Widget build(BuildContext context) {
    final base = ThemeData(brightness: Brightness.dark, useMaterial3: true, colorSchemeSeed: gold);
    return MaterialApp(
      title: 'Nexus',
      debugShowCheckedModeBanner: false,
      theme: base.copyWith(
        scaffoldBackgroundColor: bg,
        cardColor: card,
        appBarTheme: const AppBarTheme(backgroundColor: bg, elevation: 0, scrolledUnderElevation: 0),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white.withValues(alpha: .06),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        ),
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          final u = snap.data;
          if (u == null) return const LoginScreen();
          return Home(key: ValueKey(u.uid), user: u);
        },
      ),
    );
  }
}
