import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:nx_icon/nx_icon.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalog.dart';
import 'nx_fx.dart';
import 'nx_theme.dart';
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
const bgKeys = ['alle', 'messer', 'pflanzen', 'filme', 'schuhe', 'filament', 'werkzeug', 'rezepte', 'sammelkarten', 'games', 'buecher', 'figuren'];

Color baseOf(NxCategory? c) => catBase[c?.key] ?? c?.color ?? const Color(0xFFB8893A);
Color lighter(Color c, double t) => Color.lerp(c, Colors.white, t)!;

/// Einstellungen fürs Aussehen: Transparenz, „Bewegung anhalten“, Startbildschirm und Jahreszeit
class NxLook extends ChangeNotifier {
  double glass = .55; // Transparenz-Regler (wie auf der Webseite: 100 % = ganz durchsichtig)
  bool still = false;
  String splash = 'nexus'; // nexus | leaf | garden
  String season = 'auto'; // auto | spring | summer | autumn | winter
  String icon = 'standard'; // standard | n | name (App-Symbol)
  bool hintHold = true; // Sprechblase „Halten, um zu löschen“ bei den Kategorien
  bool hintCards = true; // … und bei den Karten
  List<String> pills = const []; // eigene Reihenfolge der Knöpfe (Ansicht, Sortieren, Suchen …)
  String theme = 'standard';
  Map<String, String> catBg = {}; // eigenes Hintergrundfoto je Kategorie (Foto-ID) // Design: standard = Hintergrund je Kategorie, sonst ein Farbverlauf aus nxThemes

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    glass = p.getDouble('look_glass2') ?? .55;
    still = p.getBool('look_still') ?? false;
    splash = p.getString('look_splash') ?? 'nexus';
    season = p.getString('look_season') ?? 'auto';
    icon = p.getString('look_icon') ?? 'standard';
    hintHold = p.getBool('look_hint_hold') ?? true;
    hintCards = p.getBool('look_hint_cards') ?? true;
    pills = p.getStringList('look_pills') ?? const [];
    theme = p.getString('look_theme') ?? 'standard';
    try {
      catBg = Map<String, String>.from(jsonDecode(p.getString('look_catbg') ?? '{}') as Map);
    } catch (_) {}
    notifyListeners();
  }

  /// App-Symbol wechseln (iOS fragt nicht nach, zeigt aber einen kurzen Hinweis)
  Future<bool> setIcon(String v) async {
    // im Browser (Vorschau) gibt es kein Home-Bildschirm-Symbol: nur die Auswahl merken
    final ok = kIsWeb ? true : await NxIcon.set(v == 'n' ? 'NexusN' : (v == 'name' ? 'NexusName' : null));
    if (ok) {
      icon = v;
      notifyListeners();
      final p = await SharedPreferences.getInstance();
      await p.setString('look_icon', v);
    }
    return ok;
  }

  Future<void> setCatBg(String cat, String? id) async {
    catBg = {...catBg};
    if (id == null) {
      catBg.remove(cat);
    } else {
      catBg[cat] = id;
    }
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('look_catbg', jsonEncode(catBg));
  }

  Future<void> setTheme(String v) async {
    theme = v;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('look_theme', v);
  }

  Future<void> setPills(List<String> v) async {
    pills = v;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setStringList('look_pills', v);
  }

  Future<void> setGlass(double v) async {
    glass = v.clamp(0.0, 1.0);
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setDouble('look_glass2', glass);
  }

  Future<void> setStill(bool v) async {
    still = v;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool('look_still', v);
  }

  Future<void> setSplash(String v) async {
    splash = v;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('look_splash', v);
  }

  Future<void> setSeason(String v) async {
    season = v;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('look_season', v);
  }

  Future<void> setHintCards(bool v) async {
    hintCards = v;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool('look_hint_cards', v);
  }

  Future<void> setHintHold(bool v) async {
    hintHold = v;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool('look_hint_hold', v);
  }

  /// Jahreszeit nach Monat (Winter ab Dezember)
  static String autoSeason() {
    final m = DateTime.now().month;
    if (m == 12 || m <= 2) return 'winter';
    if (m <= 5) return 'spring';
    if (m <= 8) return 'summer';
    return 'autumn';
  }

  String get seasonNow => season == 'auto' ? autoSeason() : season;

  /// Deckkraft der Flächen wie auf der Webseite: --gl = 1 − Transparenz
  double get gl => 1 - glass;

  /// Deckkraft einer Glasfläche (bei 55 % genau wie auf der Webseite)
  double a(double atDefault) => (atDefault * gl / .45).clamp(0.0, 0.96);

  /// Unschärfe hinter den Flächen (wie --bl auf der Webseite)
  double get blur => math.min(16.0, gl * 35) / 2;
}

final look = NxLook();

/// Hintergrund der Kategorie (fertiges Bild wie auf der Webseite), langsam schwebend, mit bewegten Effekten
class NxBackground extends StatefulWidget {
  const NxBackground({super.key, required this.cat, required this.child, this.scrim = 0});
  final String cat;
  final Widget child;
  final double scrim;
  @override
  State<NxBackground> createState() => _NxBackgroundState();
}

class _NxBackgroundState extends State<NxBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 60));

  @override
  void initState() {
    super.initState();
    _wasStill = look.still;
    look.addListener(_sync);
    _sync();
  }

  bool _wasStill = false;
  String _wasTheme = 'standard';
  Map<String, String> _wasBg = const {};

  void _sync() {
    if (look.still) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
    if (_wasStill != look.still || _wasTheme != look.theme || _wasBg != look.catBg) {
      _wasStill = look.still;
      _wasTheme = look.theme;
      _wasBg = look.catBg;
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    look.removeListener(_sync);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final pad = w >= 600;
    final k = bgKeys.contains(widget.cat) ? widget.cat : 'alle';
    final path = 'assets/bg/${pad ? 'pad' : 'phone'}_$k.jpg';
    // eigenes Foto als Hintergrund dieser Kategorie (z. B. Garten mit Futterstelle) – echt statt gezeichnet
    final own = look.catBg[widget.cat];
    if (own != null && nxPhoto != null) {
      return Stack(fit: StackFit.expand, children: [
        const ColoredBox(color: Color(0xFF0B0F14)),
        IgnorePointer(child: nxPhoto!(own)),
        // leicht abdunkeln, oben und unten etwas mehr, damit Schrift und Karten gut lesbar bleiben
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x99000000), Color(0x33000000), Color(0x80000000)], stops: [0, .45, 1])),
          ),
        ),
        if (widget.scrim > 0) ColoredBox(color: Colors.black.withValues(alpha: widget.scrim)),
        widget.child,
      ]);
    }
    // eigenes Design: ruhiger Farbverlauf statt Kategorie-Hintergrund
    final th = nxThemes.where((t) => t.key == look.theme).firstOrNull;
    if (th != null) {
      return Stack(fit: StackFit.expand, children: [
        IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: _ThemeBg(_c, th), size: Size.infinite))),
        if (widget.scrim > 0) ColoredBox(color: Colors.black.withValues(alpha: widget.scrim)),
        widget.child,
      ]);
    }
    return Stack(fit: StackFit.expand, children: [
      const ColoredBox(color: Color(0xFF0B0F14)),
      // Hintergrundbild steht still (wie auf der Webseite) – bewegt werden nur die Effekte darüber
      Builder(
        builder: (context) => AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          layoutBuilder: (cur, prev) => Stack(fit: StackFit.expand, children: [...prev, if (cur != null) cur]),
          child: Image.asset(path, key: ValueKey(path), fit: BoxFit.cover, alignment: Alignment.topCenter, gaplessPlayback: true),
        ),
      ),
      if (k == 'filme') IgnorePointer(child: _FilmReels(anim: _c, still: look.still)),
      // eigene Kategorien: Grundbild „Alle“, in ihrer Farbe eingefärbt
      if (!bgKeys.contains(widget.cat) && nxCatColor?.call(widget.cat) != null)
        IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [nxCatColor!(widget.cat)!.withValues(alpha: .30), nxCatColor!(widget.cat)!.withValues(alpha: .12), Colors.black.withValues(alpha: .25)])))),
      if (!look.still || k == 'schuhe' || k == 'filament' || k == 'pflanzen') IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: _Fx(_c, bgKeys.contains(widget.cat) ? k : widget.cat, still: look.still), size: Size.infinite))),
      if (widget.scrim > 0) ColoredBox(color: Colors.black.withValues(alpha: widget.scrim)),
      widget.child,
    ]);
  }
}

/// Drei große Filmrollen drehen sich langsam (wie #reels auf der Webseite)
class _FilmReels extends StatelessWidget {
  const _FilmReels({required this.anim, required this.still});
  final Animation<double> anim;
  final bool still;
  @override
  Widget build(BuildContext context) {
    final sz = MediaQuery.sizeOf(context);
    final w = sz.width, h = sz.height;
    Widget reel(double size, double sec, double dir) => AnimatedBuilder(
          animation: anim,
          builder: (context, child) => Transform.rotate(angle: still ? 0 : dir * (anim.value * 60 / sec) * 2 * math.pi, child: child),
          child: Opacity(opacity: .3, child: Image.asset('assets/bg/reel.png', width: size, height: size)),
        );
    final r1 = math.min(w * .6, 380.0), r2 = math.min(w * .4, 250.0), r3 = math.min(w * .34, 210.0);
    return Stack(clipBehavior: Clip.hardEdge, children: [
      Positioned(right: -w * .14, top: h * .12, child: reel(r1, 60, 1)),
      Positioned(left: -w * .12, top: h * .48, child: reel(r2, 60, -1)),
      Positioned(right: w * .08, bottom: -h * .06, child: reel(r3, 60, 1)),
    ]);
  }
}

/// Bewegte Effekte je Kategorie (angelehnt an die Webseite)
class _Fx extends CustomPainter {
  _Fx(this.a, this.cat, {this.still = false}) : super(repaint: a);
  final Animation<double> a;
  final String cat;
  final bool still;
  static final Map<String, TextPainter> _glyphs = {};
  static final AlleNet _alle = AlleNet();
  static final FilmFx _film = FilmFx();
  static final ForgeFx _forge = ForgeFx();
  static final FilamentFx _fil = FilamentFx();
  static final LacesFx _laces = LacesFx();
  static final RainFx _rain = RainFx();
  static final FireflyFx _ffly = FireflyFx();
  static final HoloFx _holo = HoloFx();
  static final FloatFx _float = FloatFx();
  static final FeatherFx _feather = FeatherFx();
  static final ComicWordsFx _comic = ComicWordsFx();
  static final GamesFx _games = GamesFx();
  static String _lastCat = '';

  TextPainter _glyph(String ch, double size, Color col) {
    final key = '$ch$size${col.toARGB32()}';
    return _glyphs.putIfAbsent(key, () {
      final tp = TextPainter(text: TextSpan(text: ch, style: TextStyle(fontSize: size, color: col, fontWeight: FontWeight.w700)), textDirection: TextDirection.ltr);
      tp.layout();
      return tp;
    });
  }

  double _f(double x) => x - x.floorToDouble();

  void _glow(Canvas c, Offset o, double r, Color col, double al) {
    final p = Paint()
      ..color = col.withValues(alpha: .22 * al)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
    c.drawCircle(o, r * 3.2, p);
    c.drawCircle(o, r, Paint()..color = col.withValues(alpha: .9 * al));
  }

  void _gear(Canvas c, Offset o, double r, int teeth, double rot, Paint p) {
    final path = Path();
    final n = teeth * 2;
    for (var i = 0; i <= n * 2; i++) {
      final ang = rot + i * math.pi / n;
      final rr = (i ~/ 2).isEven ? r : r * 1.14;
      final pt = Offset(o.dx + math.cos(ang) * rr, o.dy + math.sin(ang) * rr);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    c.drawPath(path, p);
    c.drawCircle(o, r * .35, p);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final t = a.value; // 0..1 in 60 s (nur Takt fürs Neuzeichnen)
    final sec = nxClock(); // durchlaufende Zeit – kein Sprung mehr nach 60 s
    final rnd = math.Random(cat.hashCode);
    switch (cat) {
      case 'alle':
        {
          // genau wie auf der Webseite: Lichtnetz und schwebende geschwungene N
          _alle.paint(canvas, size, sec);
        }
      case 'messer':
        {
          // wie auf der Webseite: Funkenregen beim Öffnen, dann Dauerfunken und aufsteigende Glut
          if (_lastCat != 'messer') _forge.restart();
          _forge.paint(canvas, size, sec);
        }
      case 'pflanzen':
        {
          // wie auf der Webseite: hängende Ranken wachsen beim Öffnen nach unten, Pflanzen unten wachsen beim Scrollen, Glühwürmchen
          if (_lastCat != 'pflanzen') _rain.restart();
          _rain.paint(canvas, size, sec, still: still, logoRight: 16 + (w >= 600 ? 60.0 : 46.0) * 2.7);
          _ffly.paint(canvas, size, sec, still: still);
        }
      case 'filme':
        {
          // wie auf der Webseite: Filmstreifen, Filmband, Kinostrahler und schwebendes Popcorn
          _film.paint(canvas, size, sec);
        }
      case 'filament':
        {
          // wie auf der Webseite: schwebende, drehende Spulen und ein druckendes Hotend mit Lüfter
          _fil.paint(canvas, size, sec, still: still);
        }
      case 'sammelkarten':
        {
          _holo.paint(canvas, size, sec, still: still);
        }
      case 'schuhe':
        {
          // wie auf der Webseite: Schnürsenkel fädeln sich beim Öffnen durch die Ösen
          if (_lastCat != 'schuhe') _laces.restart();
          _laces.paint(canvas, size, sec, still: still);
        }
      case 'werkzeug':
        {
          // Bauplan: Zahnräder drehen sich, eine Abtastlinie wandert nach unten
          final gp = Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = const Color(0x55CFE8FF);
          final g1 = Offset(w * .78, h * .3), g2 = Offset(w * .78 + 64, h * .3 + 52), g3 = Offset(w * .2, h * .72);
          _gear(canvas, g1, 40, 10, sec * .5, gp);
          _gear(canvas, g2, 26, 7, -sec * .5 * 40 / 26 + .2, gp);
          _gear(canvas, g3, 34, 9, -sec * .35, gp);
          final ly = h * _f(sec / 14);
          canvas.drawRect(Rect.fromLTWH(0, ly - 40, w, 40), Paint()
            ..shader = ui.Gradient.linear(Offset(0, ly - 40), Offset(0, ly), [const Color(0x00BFE3FF), const Color(0x26BFE3FF)]));
          canvas.drawLine(Offset(0, ly), Offset(w, ly), Paint()
            ..color = const Color(0x66BFE3FF)
            ..strokeWidth = 1);
          for (var i = 0; i < 14; i++) {
            final x = rnd.nextDouble() * w, y = rnd.nextDouble() * h, ph = rnd.nextDouble() * 6.3;
            final al = .3 + .5 * (.5 + .5 * math.sin(sec + ph));
            final cp = Paint()
              ..color = const Color(0xFFBFE3FF).withValues(alpha: al * .6)
              ..strokeWidth = 1;
            canvas.drawLine(Offset(x - 5, y), Offset(x + 5, y), cp);
            canvas.drawLine(Offset(x, y - 5), Offset(x, y + 5), cp);
          }
        }
      case 'rezepte':
        {
          // Dampf steigt auf, Gewürzkörnchen schweben
          for (var i = 0; i < 7; i++) {
            final x0 = w * (.1 + rnd.nextDouble() * .8), sp = .05 + rnd.nextDouble() * .04, ph = rnd.nextDouble();
            final life = _f(sec * sp + ph);
            final base = h * (1.0 - life * .7);
            final path = Path();
            for (var k = 0; k <= 20; k++) {
              final yy = base - k * 9.0;
              final xx = x0 + math.sin(k * .5 + sec * 1.4 + ph * 6) * (6 + k * .9);
              if (k == 0) {
                path.moveTo(xx, yy);
              } else {
                path.lineTo(xx, yy);
              }
            }
            canvas.drawPath(path, Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 7
              ..strokeCap = StrokeCap.round
              ..color = Colors.white.withValues(alpha: .10 * math.sin(life * math.pi))
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
          }
          for (var i = 0; i < 24; i++) {
            final x0 = rnd.nextDouble(), sp = .01 + rnd.nextDouble() * .02, ph = rnd.nextDouble();
            final y = h * (_f(sec * sp + ph) * 1.1 - .05);
            final x = w * x0 + math.sin(sec * .7 + ph * 9) * 14;
            _glow(canvas, Offset(x, y), 1.4 + rnd.nextDouble(), const Color(0xFFFFD9A0), .55);
          }
        }
      case 'games':
        // Gras-Klötzchen, Abzeichen, Münzen, Herzen, Edelsteine
        _games.paint(canvas, size, sec, still: still);
      case 'buecher':
        _float.paint(canvas, size, sec, cat, still: still);
        _comic.paint(canvas, size, sec, still: still); // POW! BAM! im Stil des Comic-Logos
      case 'figuren':
        _float.paint(canvas, size, sec, cat, still: still);
      default:
        if (!bgKeys.contains(cat)) {
          // Vögel: Federn segeln von oben herab (eine schimmert wie bei der Elster)
          if (nxIsBirds(cat)) {
            _feather.paint(canvas, size, sec, still: still);
            break;
          }
          // eigene Kategorien: zum Namen passende Gegenstände schweben (wie auf der Webseite)
          _float.paint(canvas, size, sec, cat, still: still);
          break;
        }
        {
          // weiche Lichtpunkte ziehen schräg vorbei
          for (var i = 0; i < 30; i++) {
            final x0 = rnd.nextDouble(), y0 = rnd.nextDouble(), sp = .01 + rnd.nextDouble() * .02;
            final x = w * _f(x0 + sec * sp);
            final y = h * _f(y0 + sec * sp * .4 + math.sin(sec * .5 + i) * .01);
            _glow(canvas, Offset(x, y), 1.4 + rnd.nextDouble() * 2, Colors.white, .5);
          }
        }
    }
    _lastCat = cat;
  }

  @override
  bool shouldRepaint(covariant _Fx old) => old.cat != cat || old.still != still;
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
          filter: ui.ImageFilter.blur(sigmaX: look.blur + 2, sigmaY: look.blur + 2),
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
/// Höhe der Kategorie-Leisten (kompakt, damit unten mehr Karten zu sehen sind)
const catBarH = 44.0;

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
      borderRadius: BorderRadius.circular(13),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: look.blur, sigmaY: look.blur),
        child: Container(
          height: catBarH,
          decoration: catDeco(b),
          child: Row(children: [
            Container(width: 4, color: lighter(b, .25)),
            Expanded(
              child: InkWell(
                onTap: onOpen,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    // ein Wort wird nie mitten getrennt: zu lange Namen werden etwas kleiner geschrieben
                    child: cat.name.length <= 9
                        ? FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('${cat.name} ($count)', maxLines: 1, softWrap: false, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500, height: 1.15)))
                        : Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(cat.name, maxLines: 1, softWrap: false, style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w500, height: 1.1))),
                            Text('($count)', style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w500, height: 1.1)),
                          ]),
                  ),
                ),
              ),
            ),
            InkWell(
              onTap: onAdd,
              child: Container(
                width: 44,
                decoration: BoxDecoration(
                  color: b.withValues(alpha: .26),
                  border: Border(left: BorderSide(color: b.withValues(alpha: .55))),
                ),
                child: const Center(child: Icon(Icons.add, color: Colors.white, size: 22)),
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
        filter: ui.ImageFilter.blur(sigmaX: look.blur, sigmaY: look.blur),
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

/// Daten der Logo-Animationen (aus der Webseite aufgenommen): Bilderzahl, Abstand, Größe und Lage des Schriftzugs
class LogoMeta {
  LogoMeta(this.frames, this.ms, this.w, this.h, this.h1);
  final int frames;
  final int ms;
  final double w, h;
  final List<double> h1; // links, oben, rechts, unten des Schriftzugs im Bild (CSS-Pixel)
  static final Map<String, LogoMeta> all = {};

  static Future<void> load() async {
    try {
      final m = jsonDecode(await rootBundle.loadString('assets/logo/anim/meta.json')) as Map<String, dynamic>;
      m.forEach((k, v) {
        final x = v as Map<String, dynamic>;
        all[k] = LogoMeta((x['frames'] as num).toInt(), (x['ms'] as num).toInt(), (x['w'] as num).toDouble(), (x['h'] as num).toDouble(),
            [for (final e in x['h1'] as List) (e as num).toDouble()]);
      });
    } catch (_) {}
  }
}

/// Logo „NEXUS“ der Kategorie – mit der Entstehungs-Animation wie auf der Webseite
/// (Filmrolle rollt ab, Schuhkarton klappt auf, 3D-Drucker druckt, Kochbuch öffnet sich …)
class NxLogo extends StatefulWidget {
  const NxLogo({super.key, required this.cat, this.height = 50});
  final String cat;
  final double height; // Höhe des Schriftzugs
  @override
  State<NxLogo> createState() => _NxLogoState();
}

class _NxLogoState extends State<NxLogo> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);
  String _k = 'alle';
  bool _pre = false;

  String get _key => LogoMeta.all.containsKey(widget.cat) ? widget.cat : 'alle';
  String _path(int i) => 'assets/logo/anim/$_k/${i.toString().padLeft(3, '0')}.webp';

  @override
  void initState() {
    super.initState();
    _k = _key;
    _c.addListener(() => setState(() {}));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_pre) {
      _pre = true;
      _start();
    }
  }

  @override
  void didUpdateWidget(covariant NxLogo old) {
    super.didUpdateWidget(old);
    if (_key != _k) {
      _k = _key;
      _start();
    }
  }

  void _start() {
    final m = LogoMeta.all[_k];
    if (m == null) return;
    for (var i = 0; i < m.frames; i++) {
      precacheImage(AssetImage(_path(i)), context);
    }
    _c.duration = Duration(milliseconds: m.frames * m.ms);
    if (look.still) {
      _c.value = 1;
    } else {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  // Filme: linke Kante des Filmstreifens je Bild (in Pixeln von 860) – der Schriftzug erscheint erst, wenn der Streifen darüber läuft
  // Platz unter dem Schriftzug, den das Logo braucht (Schuhkarton, Druckbett, Buch …), damit nichts den Untertitel überdeckt
  static const _below = {'pflanzen': 15.5, 'filme': 1.0, 'schuhe': 28.0, 'filament': 8.0, 'werkzeug': 17.0, 'rezepte': 40.0};

  static const _filmEdge = [860, 860, 860, 330, 288, 249, 211, 178, 151, 128, 109, 91, 76, 64, 53, 45, 37, 29, 24, 17, 16, 8, 8, 0];

  Widget _filmReveal(int i, Widget img) {
    final e = i < _filmEdge.length ? _filmEdge[i] : 0;
    if (e <= 0) return img;
    final a = math.min(e + 40, 300) / 860.0;
    final b = math.min(a + 90 / 860.0, 1.0);
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (r) => LinearGradient(colors: const [Colors.transparent, Colors.transparent, Colors.white, Colors.white], stops: [0, a, b, 1]).createShader(r),
      child: img,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Kategorien ohne gezeichnete Logo-Animation: NEXUS passend zur Kategorie gestaltet
    if (widget.cat != 'alle' && (widget.cat == 'messer' || !LogoMeta.all.containsKey(widget.cat))) {
      final themed = ThemedLogo(key: ValueKey('tl${widget.cat}'), cat: widget.cat, height: widget.height, still: look.still);
      if (DateTime.now().month != 12) return themed;
      final hh = widget.height;
      final hw = hh * .78;
      return Stack(clipBehavior: Clip.none, children: [
        themed,
        Positioned(left: hh * .3 - hw * .5, top: 4 + hh * .1 - hw * .78, child: IgnorePointer(child: Transform.rotate(angle: -.24, alignment: Alignment.bottomCenter, child: CustomPaint(size: Size(hw, hw * .82), painter: _SantaHat())))),
      ]);
    }
    final m = LogoMeta.all[_k];
    if (m == null) return SizedBox(height: widget.height);
    final i = math.min(m.frames - 1, (_c.value * m.frames).floor());
    // gleicher Maßstab für alle Kategorien (wie auf der Webseite: Filament hat eine kleinere Schrift)
    final s = widget.height / 50.39;
    final extra = _below[_k] ?? 0;
    final hh = (m.h1[3] - m.h1[1]) * s;
    // im Dezember: Weihnachtsmütze auf dem N (nicht bei Rezepte – dort trägt das N schon die Kochmütze)
    final xmas = DateTime.now().month == 12 && _k != 'rezepte';
    final drop = Curves.easeOutBack.transform(math.min(1.0, _c.value * 2.2));
    final logo = SizedBox(
      width: (m.h1[2] - m.h1[0]) * s,
      height: (m.h1[3] - m.h1[1] + extra) * s + 8,
      child: OverflowBox(
        alignment: Alignment.topLeft,
        minWidth: 0,
        maxWidth: m.w * s,
        minHeight: 0,
        maxHeight: m.h * s,
        child: Transform.translate(
          offset: Offset(-m.h1[0] * s, -m.h1[1] * s + 4),
          child: _k == 'filme' ? _filmReveal(i, Image.asset(_path(i), width: m.w * s, height: m.h * s, fit: BoxFit.fill, gaplessPlayback: true)) : Image.asset(_path(i), width: m.w * s, height: m.h * s, fit: BoxFit.fill, gaplessPlayback: true),
        ),
      ),
    );
    if (!xmas) return logo;
    final hw = hh * .78;
    return Stack(clipBehavior: Clip.none, children: [
      logo,
      Positioned(
        left: hh * .3 - hw * .5,
        top: 4 + hh * .26 - hw * .78 - 26 * (1 - drop),
        child: IgnorePointer(
          child: Opacity(
            opacity: drop.clamp(0.0, 1.0),
            child: Transform.rotate(angle: -.24, alignment: Alignment.bottomCenter, child: CustomPaint(size: Size(hw, hw * .82), painter: _SantaHat())),
          ),
        ),
      ),
    ]);
  }
}

/// Sprechblase „Ziehen zum Löschen“ mit Pfeil nach unten – grau durchscheinend, bleibt 3 Sekunden und verschwindet dann
class HoldHint extends StatefulWidget {
  const HoldHint({super.key});
  @override
  State<HoldHint> createState() => _HoldHintState();
}

/// wird true, sobald der Startbildschirm weg ist – erst dann laufen die 3 Sekunden der Tipps
final splashDone = ValueNotifier<bool>(false);

class _HoldHintState extends State<HoldHint> {
  bool show = false;
  bool gone = false;
  bool started = false;

  @override
  void initState() {
    super.initState();
    if (splashDone.value) {
      _start();
    } else {
      splashDone.addListener(_wait);
    }
  }

  void _wait() {
    if (splashDone.value) {
      splashDone.removeListener(_wait);
      _start();
    }
  }

  @override
  void dispose() {
    splashDone.removeListener(_wait);
    super.dispose();
  }

  void _start() {
    if (started) return;
    started = true;
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) setState(() => show = true);
    });
    Future.delayed(const Duration(milliseconds: 3150), () {
      if (mounted) setState(() => show = false);
    });
    Future.delayed(const Duration(milliseconds: 3700), () {
      if (mounted) setState(() => gone = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (gone) return const SizedBox.shrink();
    const bg = Color(0x99606A74);
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: show ? 1 : 0,
        duration: const Duration(milliseconds: 400),
        child: AnimatedSlide(
          offset: show ? Offset.zero : const Offset(0, .15),
          duration: const Duration(milliseconds: 400),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 18, 10),
                  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white30)),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.touch_app_rounded, size: 22, color: Colors.white),
                    SizedBox(width: 8),
                    Text('Ziehen zum Löschen', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ),
            Padding(padding: const EdgeInsets.only(left: 30), child: CustomPaint(size: const Size(24, 14), painter: _Tail())),
          ]),
        ),
      ),
    );
  }
}

class _Tail extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(s.width, 0)
      ..lineTo(s.width / 2, s.height)
      ..close();
    c.drawPath(p, Paint()..color = const Color(0x99606A74));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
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
  // limitierte Stücke hervorheben (Messer, Figuren, Bücher/Comics …)
  if (d['limitiert'] == 'ja') {
    final a = d['auflage'] ?? '', n = d['limnr'] ?? '';
    ch('⭐', 'Limitiert${n.isNotEmpty && a.isNotEmpty ? ' · $n/$a' : (a.isNotEmpty ? ' · $a Stück' : (n.isNotEmpty ? ' · Nr. $n' : ''))}', hi: true);
  }
  if (it.cat == 'buecher' && has('baende')) ch('📚', 'Bände ${d['baende']}${has('anzahl') ? ' (${d['anzahl']})' : ''}');
  switch (it.cat) {
    case 'filme': {
      if (has('teil')) ch('🎞️', 'Teil ${d['teil']}', hi: true);
      if (has('jahr')) ch('📅', d['jahr']!);
      ch('⏱️', _dur(d['laenge']));
      if (has('fsk')) ch('🔞', 'FSK ${d['fsk']}');
      if (has('genre')) ch('🎭', _opt(c, it, 'genre'));
      if (has('format')) ch(d['format'] == 'digital' ? '☁' : '💿', _opt(c, it, 'format') + (d['format'] == 'digital' && has('anbieter') ? ' · ${d['anbieter']}' : ''));
      if (d['gesehen'] == 'ja') ch('✅', 'Gesehen', ok: true);
    }
    case 'pflanzen': {
      final g = (d['gattung'] ?? '').replaceAll(RegExp(r'\s*\(.*\)\s*$'), '').trim();
      if (g.isNotEmpty) ch('🌿', g, hi: true);
      if (has('familie')) ch('🧬', d['familie']!);
      if (has('standort')) ch('☀️', _opt(c, it, 'standort').replaceAll(', kein direktes Sonnenlicht', ' · indirekt'));
      if (has('wasser')) ch('💧', _opt(c, it, 'wasser'));
      if (d['winterhart'] == 'ja') ch('❄️', 'Winterhart', ok: true);
    }
    case 'rezepte': {
      if (has('gang')) ch('🍽️', _opt(c, it, 'gang'), hi: true);
      ch('⏱️', _dur(d['zeit']));
      if (has('portionen')) ch('👥', '${d['portionen']} Port.');
      if (has('schwierigkeit')) ch('📊', _opt(c, it, 'schwierigkeit'));
      if (has('kueche')) ch('🌍', d['kueche']!);
    }
    case 'werkzeug': {
      if (has('edition')) ch('⭐', '${d['edition']}${has('edjahr') ? ' ${d['edjahr']}' : ''}', ok: true);
      if (has('typ')) ch('🔧', _opt(c, it, 'typ'), hi: true);
      if (has('groesse')) ch('📏', '${d['groesse']} mm');
      if (has('hersteller')) ch('🏷️', d['hersteller']!);
      if (has('artnr')) ch('🔢', d['artnr']!);
    }
    case 'messer': {
      if (has('hersteller')) ch('🏷️', d['hersteller']!, hi: true);
      if (p42a != null && p42a.isNotEmpty) {
        final ok = p42a == 'ja';
        ch(ok ? '✅' : '⛔', ok ? '§ 42a-konform' : (p42a == 'verbot' ? 'Verbotener Gegenstand' : '§ 42a: Führverbot'), ok: ok, bad: !ok);
      }
      var ty = has('typ') ? _opt(c, it, 'typ') : '';
      final ba = d['bauart'] == 'full' ? 'Full Tang' : (d['bauart'] == 'steck' ? 'Steckangel' : '');
      if (ty.isEmpty && has('bauart')) {
        ty = _opt(c, it, 'bauart');
      } else if (ty.isNotEmpty && ba.isNotEmpty) {
        ty = '$ty · $ba';
      }
      if (ty.isNotEmpty) ci.kv.add(['', '🔪 $ty']);
      if (has('laenge')) ci.kv.add(['📏 Klinge', '${d['laenge']} mm']);
      if (has('stahl')) ci.kv.add(['⚙️ Stahl', d['stahl']!]);
      if (has('gewicht')) ci.kv.add(['⚖️ Gewicht', '${d['gewicht']} g']);
    }
    case 'sammelkarten': {
      if (has('spiel')) ch('🃏', _opt(c, it, 'spiel'), hi: true);
      final gr = d['grading'] ?? '';
      if (gr.isNotEmpty && gr != 'none') ch('🏅', '${_opt(c, it, 'grading')}${has('note') ? ' ${d['note']}' : ''}', hi: true);
      if (has('set')) ch('📚', d['set']! + (has('nummer') ? ' · #${d['nummer']}' : ''));
      if (!has('set') && has('nummer')) ch('🔢', '#${d['nummer']}');
      if (has('seltenheit')) ch('💎', _opt(c, it, 'seltenheit'));
      if (has('variante') && d['variante'] != 'normal') ch('✨', _opt(c, it, 'variante'));
      if ((gr.isEmpty || gr == 'none') && has('zustand')) ch('🔍', _opt(c, it, 'zustand'));
      if (has('sprache')) ch('🌐', _opt(c, it, 'sprache') + (has('jahr') ? ' · ${d['jahr']}' : ''));
      if (!has('sprache') && has('jahr')) ch('📅', d['jahr']!);
      final n = int.tryParse(d['anzahl'] ?? '') ?? 0;
      if (n > 1) ch('📦', '$n Stück');
      final wv = double.tryParse((d['wert'] ?? '').replaceAll(',', '.'));
      if (wv != null && wv > 0) ch('📈', 'Wert ca. ${wv.toStringAsFixed(2).replaceAll('.', ',')} €');
    }
    case 'games': {
      if (has('plattform')) ch('🎮', _opt(c, it, 'plattform'), hi: true);
      if (has('genre')) ch('🎭', _opt(c, it, 'genre'));
      if (has('edition') && d['edition'] != 'standard') ch('⭐', _opt(c, it, 'edition') + (has('limnr') ? ' · Nr. ${d['limnr']}' : ''), hi: true);
      if (has('format')) ch(d['format'] == 'digital' ? '☁️' : '💿', _opt(c, it, 'format') + (has('vollst') ? ' · ${_opt(c, it, 'vollst')}' : ''));
      if (has('inhalt')) ch('🎁', d['inhalt']!);
      if (!has('format') && has('vollst')) ch('📦', _opt(c, it, 'vollst'));
      if (has('zustand')) ch('🔍', _opt(c, it, 'zustand'));
      final r = [if (has('region')) _opt(c, it, 'region').split(' ').first, if (has('jahr')) d['jahr']!, if (has('usk')) 'USK ${d['usk']}'];
      if (r.isNotEmpty) ch('🌍', r.join(' · '));
      if (has('publisher')) ch('🏢', d['publisher']!);
      if (d['gespielt'] == 'durch' || d['gespielt'] == 'platin') ch('🏆', _opt(c, it, 'gespielt'), ok: true);
      if (d['gespielt'] == 'laeuft') ch('▶️', 'Spiele gerade');
    }
    case 'buecher': {
      if (has('art')) ch(d['art'] == 'manga' || d['art'] == 'comic' || d['art'] == 'graphic' ? '💥' : (d['art'] == 'hoer' ? '🎧' : '📖'), _opt(c, it, 'art'), hi: true);
      if (has('autor')) ch('✍️', d['autor']!);
      if (has('reihe')) ch('📚', d['reihe']! + (has('band') ? ' · Band ${d['band']}' : ''));
      if (!has('reihe') && has('band')) ch('🔢', 'Band ${d['band']}');
      if (has('verlag')) ch('🏢', d['verlag']! + (has('jahr') ? ' · ${d['jahr']}' : ''));
      if (!has('verlag') && has('jahr')) ch('📅', d['jahr']!);
      if (has('einband')) ch('📘', _opt(c, it, 'einband'));
      if (has('besonders')) ch('⭐', _opt(c, it, 'besonders'), ok: true);
      if (has('zustand')) ch('🔍', _opt(c, it, 'zustand'));
      if (d['gelesen'] == 'ja') ch('✅', 'Gelesen', ok: true);
      if (d['gelesen'] == 'laeuft') ch('🔖', 'Lese gerade');
    }
    case 'figuren': {
      if (has('typ')) ch('🗿', _opt(c, it, 'typ') + (has('nummer') ? ' #${d['nummer']}' : ''), hi: true);
      if (has('serie')) ch('🎬', d['serie']!);
      if (has('hersteller')) ch('🏭', d['hersteller']!);
      final g = [if (has('groesse')) '${d['groesse']} cm', if (has('massstab')) d['massstab']!];
      if (g.isNotEmpty) ch('📏', g.join(' · '));
      if (has('verpackung')) ch('📦', _opt(c, it, 'verpackung'));
      if (has('besonders')) ch('⭐', _opt(c, it, 'besonders'), ok: true);
      if (has('zustand')) ch('🔍', _opt(c, it, 'zustand'));
      if (has('jahr')) ch('📅', d['jahr']!);
    }
    case 'schuhe': {
      if (has('groesse')) ch('📐', 'EU ${d['groesse']}', hi: true);
      if (has('typ')) ch('👟', _opt(c, it, 'typ') + (has('hoehe') ? ' · ${_opt(c, it, 'hoehe')}' : ''));
      if (has('farbe')) ch('🎨', d['farbe']!);
      if (has('material')) ch('🧵', d['material']!);
      if (d['limitiert'] == 'ja') ch('⭐', 'Limitiert', ok: true);
    }
    case 'filament': {
      if (has('material')) ch('🧪', _opt(c, it, 'material'), hi: true);
      if (has('farbe')) ch('🎨', d['farbe']!);
      if (has('gewicht')) ch('⚖️', '${d['gewicht']} g');
      final st = int.tryParse(d['stueck'] ?? '') ?? 0;
      if (st > 0) ch('📦', '$st Stück');
    }
    default: {
      // eigene Kategorien: passendes Emoji je nach Feldname
      var n = 0;
      for (final k in (c?.group ?? const <String>[])) {
        final v = _opt(c, it, k);
        if (v.isEmpty) continue;
        final f = c?.fields.where((x) => x.key == k).firstOrNull;
        ch(fieldEmoji(f?.label ?? k), v, hi: n == 0);
        if (++n >= 4) break;
      }
    }
  }
  return ci;
}

String fieldEmoji(String label) {
  final l = label.toLowerCase();
  const m = [
    ['art|typ|sorte|gattung', '🏷️'], ['herkunft|land|region|ort', '🌍'], ['größe|groesse|länge|laenge|höhe|breite|maß', '📏'],
    ['gewicht', '⚖️'], ['farbe', '🎨'], ['material|stoff', '🧵'], ['jahr|datum|alter', '📅'], ['marke|hersteller', '🏭'],
    ['zustand', '✨'], ['anzahl|stück|menge', '📦'], ['notiz|info|beschreibung', '📝'], ['zeit|dauer', '⏱️'],
    ['geschlecht', '⚥'], ['futter|nahrung', '🍽️'], ['ring|nummer|nr', '🔢'], ['preis|wert', '💶'],
  ];
  for (final e in m) {
    if (RegExp(e[0]).hasMatch(l)) return e[1];
  }
  return '🔹';
}

String priceText(Item it) {
  final p = it.price;
  if (p == null) return '';
  return '${p.toStringAsFixed(2).replaceAll('.', ',')} €';
}

/// Nach unten wischen (am oberen Ende der Liste) schließt die Seite – die Seite rutscht dabei mit nach unten
class PullToClose extends StatefulWidget {
  const PullToClose({super.key, required this.child, this.limit = 110});
  final Widget child;
  final double limit;
  @override
  State<PullToClose> createState() => _PullToCloseState();
}

class _PullToCloseState extends State<PullToClose> {
  double pull = 0;
  bool closing = false;

  void _close() {
    if (closing) return;
    closing = true;
    Navigator.of(context).maybePop();
  }

  bool _on(ScrollNotification n) {
    if (n.depth != 0 || closing) return false;
    if (n.metrics.axis != Axis.vertical) return false;
    var p = pull;
    if (n is ScrollUpdateNotification) {
      if (n.metrics.pixels < 0) {
        p = -n.metrics.pixels; // iPhone: Liste federt oben nach
      } else if (n.dragDetails != null && pull > 0 && n.metrics.pixels <= 0) {
        p = math.max(0, pull - (n.scrollDelta ?? 0));
      } else if (n.metrics.pixels > 0) {
        p = 0;
      }
      if (n.dragDetails != null && p > widget.limit) _close();
    } else if (n is OverscrollNotification) {
      if (n.overscroll < 0 && n.dragDetails != null) p = pull - n.overscroll; // Browser/Android: Überwischen oben
      if (p > widget.limit) _close();
    } else if (n is ScrollEndNotification) {
      if (p > widget.limit) {
        _close();
      } else {
        p = 0;
      }
    }
    if (p != pull) setState(() => pull = p);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final shown = math.min(pull, 260.0);
    return NotificationListener<ScrollNotification>(
      onNotification: _on,
      child: Transform.translate(
        offset: Offset(0, shown * .6),
        child: Opacity(opacity: (1 - shown / 500).clamp(.5, 1.0), child: widget.child),
      ),
    );
  }
}

/// Weihnachtsmütze (rot mit weißem Rand und Bommel, Spitze nach rechts hängend)
class _SantaHat extends CustomPainter {
  @override
  void paint(Canvas c, Size z) {
    final w = z.width, h = z.height;
    c.drawShadow(Path()..addOval(Rect.fromLTWH(w * .05, h * .7, w * .9, h * .26)), Colors.black, 3, false);
    final cone = Path()
      ..moveTo(w * .1, h * .8)
      ..cubicTo(w * .16, h * .4, w * .42, h * .06, w * .7, h * .08)
      ..quadraticBezierTo(w * .9, h * .1, w * .94, h * .42)
      ..quadraticBezierTo(w * .8, h * .26, w * .68, h * .3)
      ..cubicTo(w * .82, h * .46, w * .88, h * .62, w * .9, h * .8)
      ..close();
    c.drawPath(cone, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: const [Color(0xFFE53935), Color(0xFFB71C1C), Color(0xFF7F0E0E)]).createShader(Offset.zero & z));
    c.drawPath(
        Path()
          ..moveTo(w * .22, h * .7)
          ..cubicTo(w * .26, h * .42, w * .42, h * .2, w * .6, h * .14),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * .05
          ..strokeCap = StrokeCap.round
          ..color = const Color(0x40FFFFFF));
    final band = RRect.fromRectAndRadius(Rect.fromLTWH(0, h * .7, w, h * .26), Radius.circular(h * .13));
    final fur = Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFFFFF), Color(0xFFDCE3EA)]).createShader(band.outerRect);
    c.drawRRect(band, fur);
    c.drawCircle(Offset(w * .93, h * .44), w * .11, Paint()..color = const Color(0xFFDCE3EA));
    c.drawCircle(Offset(w * .91, h * .42), w * .09, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}


/// Designs (Einstellungen → Aussehen → Design): Farbverläufe statt der Kategorie-Hintergründe
class NxTheme {
  const NxTheme(this.key, this.name, this.colors, {this.glow = const []});
  final String key, name;
  final List<Color> colors;
  final List<Color> glow; // weiche Lichtflecken, die langsam wandern
}

const nxThemes = <NxTheme>[
  NxTheme('mitternacht', 'Mitternacht', [Color(0xFF0F2027), Color(0xFF203A43), Color(0xFF2C5364)], glow: [Color(0xFF4FC3F7)]),
  NxTheme('ozean', 'Ozean', [Color(0xFF0B1E4A), Color(0xFF1A4F8B), Color(0xFF138A9E)], glow: [Color(0xFF26D0CE), Color(0xFF5FB4FF)]),
  NxTheme('aurora', 'Aurora', [Color(0xFF0B1026), Color(0xFF2C1A5A), Color(0xFF0E5A4E)], glow: [Color(0xFF00C9A7), Color(0xFF845EC2)]),
  NxTheme('wald', 'Wald', [Color(0xFF0D2A26), Color(0xFF134E5E), Color(0xFF3E7A4F)], glow: [Color(0xFF71B280)]),
  NxTheme('sonnenuntergang', 'Sonnenuntergang', [Color(0xFF2B0F2E), Color(0xFF8E2B4A), Color(0xFFD9653B)], glow: [Color(0xFFFF9A3C), Color(0xFFFF4E7A)]),
  NxTheme('lava', 'Lava', [Color(0xFF14020A), Color(0xFF4A0612), Color(0xFF8A1A0C)], glow: [Color(0xFFFF5A1F)]),
  NxTheme('grafit', 'Grafit', [Color(0xFF151719), Color(0xFF26292D), Color(0xFF3A3E44)], glow: [Color(0xFF9AA4B0)]),
  NxTheme('rose', 'Rosé', [Color(0xFF2A1420), Color(0xFF5E2A45), Color(0xFFB0607A)], glow: [Color(0xFFFFB3C7)]),
  // Farben im Stil von Vice City (GTA VI): Sonnenuntergang über Miami, Neon bei Nacht
  NxTheme('vice_sunset', 'Vice Sunset', [Color(0xFF2A0B4A), Color(0xFFC2185B), Color(0xFFFF7A1A)], glow: [Color(0xFFFF2D95), Color(0xFFFFB347)]),
  NxTheme('vice_night', 'Vice Night', [Color(0xFF0A0420), Color(0xFF4B0F7A), Color(0xFF0A6C8C)], glow: [Color(0xFFFF2D95), Color(0xFF00E5FF)]),
  NxTheme('vice_beach', 'Vice Beach', [Color(0xFF0F3B5C), Color(0xFF1FA2B8), Color(0xFFFF8FB1)], glow: [Color(0xFFFFE29A), Color(0xFFFF4FA3)]),
];

class _ThemeBg extends CustomPainter {
  _ThemeBg(this.a, this.t) : super(repaint: a);
  final Animation<double> a;
  final NxTheme t;
  @override
  void paint(Canvas c, Size s) {
    final p = a.value * 2 * math.pi;
    // Verlauf dreht sich ganz langsam (eine Runde pro Minute, kaum merklich)
    final ang = .9 + .25 * math.sin(p);
    final d = Offset(math.cos(ang), math.sin(ang)) * (s.longestSide * .6);
    final ctr = s.center(Offset.zero);
    c.drawRect(Offset.zero & s, Paint()..shader = ui.Gradient.linear(ctr - d, ctr + d, t.colors, [for (var i = 0; i < t.colors.length; i++) i / (t.colors.length - 1)]));
    for (var i = 0; i < t.glow.length; i++) {
      final q = p + i * 2.3;
      final o = Offset(s.width * (.5 + .38 * math.sin(q * (i.isEven ? 1 : -1) + i)), s.height * (.45 + .32 * math.cos(q * .7 + i * 1.7)));
      final r = s.shortestSide * (.55 + .1 * math.sin(q * 1.3));
      c.drawCircle(o, r, Paint()..shader = ui.Gradient.radial(o, r, [t.glow[i].withValues(alpha: .28), t.glow[i].withValues(alpha: 0)]));
    }
    // feine Körnung oben dunkler, damit Schrift gut lesbar bleibt
    c.drawRect(Offset.zero & s, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, s.height), const [Color(0x40000000), Color(0x00000000), Color(0x59000000)], const [0, .45, 1]));
  }

  @override
  bool shouldRepaint(covariant _ThemeBg o) => o.t != t;
}
