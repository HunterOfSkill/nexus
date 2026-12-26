import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalog.dart';
import 'store.dart';

/// Design wie auf der Webseite: Hintergrund je Kategorie, Glas-Knöpfe, farbige Leisten, Karten.

/// Grundfarben der Kategorien (wie die Leisten und Knöpfe auf der Webseite)
const catBase = <String, Color>{
  'messer': Color(0xFF8A4B2A),
  'pflanzen': Color(0xFF2F7D3A),
  'filme': Color(0xFF5A4A9C),
  'schuhe': Color(0xFFC8201A),
  'filament': Color(0xFF00AE42),
  'werkzeug': Color(0xFF2F7FD6),
  'rezepte': Color(0xFFB5651D),
};
const nxFg = Color(0xFFF1F5F3);
const nxGold = Color(0xFFF2C94C);
const bgKeys = ['alle', 'messer', 'pflanzen', 'filme', 'schuhe', 'filament', 'werkzeug', 'rezepte'];

Color baseOf(NxCategory? c) => catBase[c?.key] ?? c?.color ?? const Color(0xFFB8893A);
Color lighter(Color c, double t) => Color.lerp(c, Colors.white, t)!;

/// Einstellungen fürs Aussehen: Transparenz der Glasflächen und „Bewegung anhalten“
class NxLook extends ChangeNotifier {
  double glass = .55;
  bool still = false;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    glass = p.getDouble('look_glass') ?? .55;
    still = p.getBool('look_still') ?? false;
    notifyListeners();
  }

  Future<void> setGlass(double v) async {
    glass = v.clamp(0.0, 1.0);
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setDouble('look_glass', glass);
  }

  Future<void> setStill(bool v) async {
    still = v;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool('look_still', v);
  }

  /// Deckkraft einer Glasfläche (bei 55 % genau wie auf der Webseite)
  double a(double atDefault) => (atDefault * (0.25 + glass * 1.36)).clamp(0.04, 0.95);
}

final look = NxLook();

/// Hintergrund der Kategorie (fertiges Bild wie auf der Webseite) mit leichter Bewegung
class NxBackground extends StatelessWidget {
  const NxBackground({super.key, required this.cat, required this.child, this.scrim = 0});
  final String cat;
  final Widget child;
  final double scrim;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final pad = w >= 600;
    final k = bgKeys.contains(cat) ? cat : 'alle';
    final path = 'assets/bg/${pad ? 'pad' : 'phone'}_$k.jpg';
    return Stack(fit: StackFit.expand, children: [
      const ColoredBox(color: Color(0xFF0B0F14)),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        layoutBuilder: (cur, prev) => Stack(fit: StackFit.expand, children: [...prev, if (cur != null) cur]),
        child: Image.asset(path, key: ValueKey(path), fit: BoxFit.cover, alignment: Alignment.topCenter, gaplessPlayback: true),
      ),
      ListenableBuilder(
        listenable: look,
        builder: (context, _) => look.still ? const SizedBox.shrink() : IgnorePointer(child: RepaintBoundary(child: NxParticles(cat: k))),
      ),
      if (scrim > 0) ColoredBox(color: Colors.black.withValues(alpha: scrim)),
      child,
    ]);
  }
}

/// Schwebende Lichtpunkte (Glühwürmchen, Funken, Staub …) in der Farbe der Kategorie
class NxParticles extends StatefulWidget {
  const NxParticles({super.key, required this.cat});
  final String cat;
  @override
  State<NxParticles> createState() => _NxParticlesState();
}

class _NxParticlesState extends State<NxParticles> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 40))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _Dots(_c, widget.cat), size: Size.infinite);
  }
}

class _Dots extends CustomPainter {
  _Dots(this.a, this.cat) : super(repaint: a);
  final Animation<double> a;
  final String cat;
  static const _col = <String, Color>{
    'alle': Color(0xFFFFD27A),
    'messer': Color(0xFFFF8A2C),
    'pflanzen': Color(0xFFD8FF7A),
    'filme': Color(0xFFFFF1C4),
    'schuhe': Color(0xFFFFFFFF),
    'filament': Color(0xFF7DFFA8),
    'werkzeug': Color(0xFFBFE3FF),
    'rezepte': Color(0xFFFFD9A0),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final col = _col[cat] ?? const Color(0xFFFFD27A);
    final rnd = math.Random(cat.hashCode);
    final t = a.value;
    final up = cat == 'messer'; // Funken steigen auf, sonst sanftes Schweben
    final p = Paint();
    for (var i = 0; i < 26; i++) {
      final x0 = rnd.nextDouble(), y0 = rnd.nextDouble(), sp = .4 + rnd.nextDouble() * .9, ph = rnd.nextDouble() * 6.283;
      final r = 1.2 + rnd.nextDouble() * 2.2;
      double x, y;
      if (up) {
        y = (y0 - t * sp * 3) % 1.0;
        x = x0 + math.sin(t * 20 * sp + ph) * .02;
      } else {
        y = (y0 + math.sin(t * 6.283 * sp * 2 + ph) * .05) % 1.0;
        x = (x0 + math.cos(t * 6.283 * sp + ph) * .04) % 1.0;
      }
      final glow = .35 + .65 * (.5 + .5 * math.sin(t * 6.283 * 6 * sp + ph));
      final o = Offset(x * size.width, y * size.height);
      p.color = col.withValues(alpha: .18 * glow);
      p.maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawCircle(o, r * 3, p);
      p.maskFilter = null;
      p.color = col.withValues(alpha: .85 * glow);
      canvas.drawCircle(o, r, p);
    }
  }

  @override
  bool shouldRepaint(covariant _Dots old) => old.cat != cat;
}

/// Glasfläche (verschwommener Hintergrund, heller Rand) wie die Knöpfe auf der Webseite
class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.radius = 999, this.padding = EdgeInsets.zero, this.tint, this.onTap, this.alpha = .38, this.borderColor});
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color? tint;
  final VoidCallback? onTap;
  final double alpha;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(radius);
    return ListenableBuilder(
      listenable: look,
      builder: (context, _) => ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: br,
              child: Container(
                padding: padding,
                decoration: BoxDecoration(
                  color: (tint ?? const Color(0xFF0E141E)).withValues(alpha: look.a(alpha)),
                  border: Border.all(color: borderColor ?? Colors.white.withValues(alpha: .28)),
                  borderRadius: br,
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Runder Glas-Knopf mit Symbol und Text („Ansicht · Raster mittel“, „Sortieren“ …)
class NxPill extends StatelessWidget {
  const NxPill({super.key, required this.label, this.icon, this.onTap, this.on = false, this.dense = false});
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool on;
  final bool dense;
  @override
  Widget build(BuildContext context) {
    return Glass(
      onTap: onTap,
      alpha: .45,
      tint: on ? const Color(0xFF1E4A2E) : const Color(0xFF0E1813),
      borderColor: on ? const Color(0xFF6CC17A) : null,
      padding: EdgeInsets.symmetric(horizontal: dense ? 14 : 18, vertical: dense ? 9 : 12),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: dense ? 18 : 20, color: nxFg), SizedBox(width: dense ? 6 : 9)],
        Text(label, style: TextStyle(color: nxFg, fontSize: dense ? 14 : 16)),
      ]),
    );
  }
}

/// Farbverlauf einer Kategorie (Leisten und „+ … hinzufügen“)
BoxDecoration catDeco(Color base, {double r = 16}) => BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [base.withValues(alpha: look.a(.48)), base.withValues(alpha: look.a(.15))],
      ),
      border: Border.all(color: lighter(base, .12).withValues(alpha: .83)),
      borderRadius: BorderRadius.circular(r),
      boxShadow: [BoxShadow(color: base.withValues(alpha: .28), blurRadius: 22, offset: const Offset(0, 6))],
    );

/// Leiste „Messer (3)  +“ in der Übersicht „Alle Kategorien“
class CatBar extends StatelessWidget {
  const CatBar({super.key, required this.cat, required this.count, required this.onOpen, required this.onAdd});
  final NxCategory cat;
  final int count;
  final VoidCallback onOpen;
  final VoidCallback onAdd;
  @override
  Widget build(BuildContext context) {
    final b = baseOf(cat);
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          height: 58,
          decoration: catDeco(b),
          child: Row(children: [
            Container(width: 4, color: lighter(b, .25)),
            Expanded(
              child: InkWell(
                onTap: onOpen,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('${cat.name} ($count)', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w500, height: 1.15)),
                  ),
                ),
              ),
            ),
            InkWell(
              onTap: onAdd,
              child: Container(
                width: 54,
                decoration: BoxDecoration(
                  color: b.withValues(alpha: .26),
                  border: Border(left: BorderSide(color: b.withValues(alpha: .55))),
                ),
                child: const Center(child: Icon(Icons.add, color: Colors.white, size: 26)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Großer Knopf „+ Messer hinzufügen“ in einer Kategorie
class AddBar extends StatelessWidget {
  const AddBar({super.key, required this.cat, required this.onTap});
  final NxCategory cat;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Container(
              height: 60,
              decoration: catDeco(baseOf(cat), r: 18),
              alignment: Alignment.center,
              child: Text('+ ${cat.addLabel}', style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w500)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Logo „NEXUS“ der Kategorie (Bild aus der Webseite)
class NxLogo extends StatelessWidget {
  const NxLogo({super.key, required this.cat, this.height = 64});
  final String cat;
  final double height;
  @override
  Widget build(BuildContext context) {
    final k = bgKeys.contains(cat) ? cat : 'alle';
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      child: Image.asset('assets/logo/$k.png', key: ValueKey(k), height: height, fit: BoxFit.contain, alignment: Alignment.centerLeft),
    );
  }
}

/* ---------- Karten-Inhalt wie auf der Webseite ---------- */

class NxChip {
  const NxChip(this.icon, this.text, {this.hi = false, this.ok = false, this.bad = false});
  final String icon;
  final String text;
  final bool hi;
  final bool ok;
  final bool bad;
}

class CardInfo {
  final chips = <NxChip>[];
  final kv = <List<String>>[]; // [Bezeichnung, Wert]; Bezeichnung leer = fette Zeile
  String summary = '';
}

String _opt(NxCategory? c, Item it, String k) {
  final v = it.data[k] ?? '';
  if (v.isEmpty || c == null) return '';
  return c.field(k)?.show(v) ?? v;
}

String _dur(String? v) {
  final m = double.tryParse((v ?? '').replaceAll(',', '.')) ?? 0;
  if (m <= 0) return '';
  final h = m ~/ 60, r = (m % 60).round();
  return '${h > 0 ? '$h h ' : ''}${r > 0 ? '$r min' : ''}'.trim();
}

/// Gleiche Auswahl wie die Webseite (chips() / summary())
CardInfo cardInfo(Item it, NxCategory? c, String? p42a) {
  final ci = CardInfo();
  final d = it.data;
  void ch(String ic, String t, {bool hi = false, bool ok = false, bool bad = false}) {
    if (t.trim().isNotEmpty) ci.chips.add(NxChip(ic, t, hi: hi, ok: ok, bad: bad));
  }

  bool has(String k) => (d[k] ?? '').isNotEmpty;
  switch (it.cat) {
    case 'filme': {
      if (has('teil')) ch('#', 'Teil ${d['teil']}', hi: true);
      if (has('jahr')) ch('📅', d['jahr']!);
      ch('⏱', _dur(d['laenge']));
      if (has('fsk')) ch('', 'FSK ${d['fsk']}');
      if (has('genre')) ch('🎭', _opt(c, it, 'genre'));
      if (has('format')) ch(d['format'] == 'digital' ? '☁' : '💿', _opt(c, it, 'format') + (d['format'] == 'digital' && has('anbieter') ? ' · ${d['anbieter']}' : ''));
      if (d['gesehen'] == 'ja') ch('✓', 'Gesehen', ok: true);
    }
    case 'pflanzen': {
      final g = (d['gattung'] ?? '').replaceAll(RegExp(r'\s*\(.*\)\s*$'), '').trim();
      if (g.isNotEmpty) ch('🌿', g, hi: true);
      if (has('familie')) ch('', d['familie']!);
      if (has('standort')) ch('☀', _opt(c, it, 'standort').replaceAll(', kein direktes Sonnenlicht', ' · indirekt'));
      if (has('wasser')) ch('💧', _opt(c, it, 'wasser'));
      if (d['winterhart'] == 'ja') ch('❄', 'Winterhart', ok: true);
    }
    case 'rezepte': {
      if (has('gang')) ch('🍽', _opt(c, it, 'gang'), hi: true);
      ch('⏱', _dur(d['zeit']));
      if (has('portionen')) ch('👥', '${d['portionen']} Port.');
      if (has('schwierigkeit')) ch('📊', _opt(c, it, 'schwierigkeit'));
      if (has('kueche')) ch('🌍', d['kueche']!);
    }
    case 'werkzeug': {
      if (has('edition')) ch('★', '${d['edition']}${has('edjahr') ? ' ${d['edjahr']}' : ''}', ok: true);
      if (has('typ')) ch('🔧', _opt(c, it, 'typ'), hi: true);
      if (has('groesse')) ch('📏', '${d['groesse']} mm');
      if (has('hersteller')) ch('🏷', d['hersteller']!);
      if (has('artnr')) ch('#', d['artnr']!);
    }
    case 'messer': {
      if (has('hersteller')) ch('🏷', d['hersteller']!, hi: true);
      if (p42a != null && p42a.isNotEmpty) {
        final ok = p42a == 'ja';
        ch(ok ? '✓' : '✗', ok ? '§ 42a-konform' : (p42a == 'verbot' ? 'Verbotener Gegenstand' : '§ 42a: Führverbot'), ok: ok, bad: !ok);
      }
      var ty = has('typ') ? _opt(c, it, 'typ') : '';
      final ba = d['bauart'] == 'full' ? 'Full Tang' : (d['bauart'] == 'steck' ? 'Steckangel' : '');
      if (ty.isEmpty && has('bauart')) {
        ty = _opt(c, it, 'bauart');
      } else if (ty.isNotEmpty && ba.isNotEmpty) {
        ty = '$ty · $ba';
      }
      if (ty.isNotEmpty) ci.kv.add(['', ty]);
      if (has('laenge')) ci.kv.add(['Klinge', '${d['laenge']} mm']);
      if (has('stahl')) ci.kv.add(['Stahl', d['stahl']!]);
      if (has('gewicht')) ci.kv.add(['Gewicht', '${d['gewicht']} g']);
    }
    case 'schuhe': {
      if (has('groesse')) ch('📐', 'EU ${d['groesse']}', hi: true);
      if (has('typ')) ch('👟', _opt(c, it, 'typ') + (has('hoehe') ? ' · ${_opt(c, it, 'hoehe')}' : ''));
      if (has('farbe')) ch('🎨', d['farbe']!);
      if (has('material')) ch('🧵', d['material']!);
      if (d['limitiert'] == 'ja') ch('★', 'Limitiert', ok: true);
    }
    case 'filament': {
      final o = <String>[];
      if (has('farbe')) o.add(d['farbe']!);
      if (has('material')) o.add(_opt(c, it, 'material'));
      if (has('gewicht')) o.add('${d['gewicht']} g');
      final st = int.tryParse(d['stueck'] ?? '') ?? 0;
      if (st > 0) o.add('$st×');
      ci.summary = o.join(' · ');
    }
    default: {
      final o = <String>[];
      for (final k in (c?.group ?? const <String>[])) {
        final v = _opt(c, it, k);
        if (v.isNotEmpty) o.add(v);
        if (o.length >= 3) break;
      }
      ci.summary = o.join(' · ');
    }
  }
  return ci;
}

String priceText(Item it) {
  final p = it.price;
  if (p == null) return '';
  return '${p.toStringAsFixed(2).replaceAll('.', ',')} €';
}
