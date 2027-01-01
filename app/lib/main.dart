import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'app_state.dart';
import 'catalog.dart';
import 'firebase_options.dart';
import 'iap.dart';
import 'nx_fx.dart' show LacesFx, RainFx;
import 'nx_theme.dart' show nxCatName, nxCatColor, nxPhoto;
import 'screens/home.dart' show ItemThumb;
import 'nx_ui.dart' show look, LogoMeta;
import 'screens/splash.dart';

final iap = Iap();
final app = AppState();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (NexusFirebase.configured) {
    try {
      await Firebase.initializeApp(options: NexusFirebase.current).timeout(const Duration(seconds: 8));
      NexusFirebase.ready = true;
    } catch (_) {}
  }
  await look.load();
  await LogoMeta.load();
  await LacesFx.load(rootBundle.loadString);
  await RainFx.load(rootBundle.loadString);
  await Catalog.load();
  await app.init();
  iap.app = app;
  // Name und Farbe der Kategorien für Hintergründe und NEXUS-Schriftzug (auch eigene Kategorien)
  nxCatName = (k) => app.store.cat(k)?.name ?? k;
  nxPhoto = (id) => ItemThumb(store: app.store, id: id, full: true, fit: BoxFit.cover);
  nxCatColor = (k) => app.store.cat(k)?.color;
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
        appBarTheme: const AppBarTheme(backgroundColor: Colors.transparent, elevation: 0, scrolledUnderElevation: 0),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white.withValues(alpha: .06),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        ),
      ),
      home: const NxStart(),
    );
  }
}
