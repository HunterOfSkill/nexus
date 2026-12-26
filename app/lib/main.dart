import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'app_state.dart';
import 'catalog.dart';
import 'firebase_options.dart';
import 'iap.dart';
import 'nx_fx.dart' show LacesFx;
import 'sensor.dart';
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
  if (Uri.base.queryParameters['sntest'] == '1') {
    final now = DateTime.now().millisecondsSinceEpoch;
    Map<String, dynamic> hh(int start, double rate) {
      final m = <String, dynamic>{};
      final sl = now ~/ Sensors.slot;
      for (var i = 0; i < 120; i++) {
        if (i > 40 && i < 46) continue;
        final v = (start - (i * rate) % 60).round().clamp(1, 100);
        m['k$i'] = (sl - 119 + i) * 1000 + v;
      }
      return m;
    }
    sensors.test = true;
    sensors.feed = SensorFeed({
      'a0': {'m': 18, 'n': 'Nr. 1', 'at': now - 600000, 'b': 15, 't': 21.4},
      'a1': {'m': 48, 'n': 'Nr. 2', 'at': now - 900000, 'b': 80},
      'a2': {'m': 33, 'n': 'Nr. 3', 'at': now - 20 * 3600000},
    }, {'a1': now - 86400000}, {'a0': hh(70, .4), 'a1': hh(90, .3), 'a2': hh(60, .2)});
  }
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
