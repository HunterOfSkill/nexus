import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_state.dart';
import 'catalog.dart';
import 'firebase_options.dart';
import 'iap.dart';
import 'nx_ui.dart' show look;
import 'screens/home.dart';

final iap = Iap();
final app = AppState();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (NexusFirebase.configured) {
    try {
      await Firebase.initializeApp(options: NexusFirebase.ios);
    } catch (_) {}
  }
  GoogleFonts.config.allowRuntimeFetching = true;
  await look.load();
  await Catalog.load();
  await app.init();
  iap.app = app;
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
        textTheme: GoogleFonts.outfitTextTheme(base.textTheme),
        scaffoldBackgroundColor: bg,
        cardColor: card,
        appBarTheme: const AppBarTheme(backgroundColor: Colors.transparent, elevation: 0, scrolledUnderElevation: 0),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white.withValues(alpha: .06),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        ),
      ),
      home: const Home(),
    );
  }
}
