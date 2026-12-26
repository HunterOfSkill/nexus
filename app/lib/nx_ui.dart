import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:nx_icon/nx_icon.dart';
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

/// Einstellungen fürs Aussehen: Transparenz, „Bewegung anhalten“, Startbildschirm und Jahreszeit
class NxLook extends ChangeNotifier {
  double glass = .55; // Transparenz-Regler (wie auf der Webseite: 100 % = ganz durchsichtig)
  bool still = false;
  String splash = 'nexus'; // nexus | leaf | garden
  String season = 'auto'; // auto | spring | summer | autumn | winter
  String icon = 'standard'; // standard | n | name (App-Symbol)

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    glass = p.getDouble('look_glass2') ?? .55;
    still = p.getBool('look_still') ?? false;
    splash = p.getString('look_splash') ?? 'nexus';
    season = p.getString('look_season') ?? 'auto';
    icon = p.getString('look_icon') ?? 'standard';
    notifyListeners();
  }

  /// App-Symbol wechseln (iOS fragt nicht nach, zeigt aber einen kurzen Hinweis)
  Future<bool> setIcon(String v) async {
    final ok = await NxIcon.set(v == 'n' ? 'NexusN' : (v == 'name' ? 'NexusName' : null));
    if (ok) {
      icon = v;
      notifyListeners();
      final p = await SharedPreferences.getInstance();
      await p.setString('look_icon', v);
    }
    return ok;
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

  void _sync() {
    if (look.still) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
    if (_wasStill != look.still) {
      _wasStill = look.still;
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
    return Stack(fit: StackFit.expand, children: [
      const ColoredBox(color: Color(0xFF0B0F14)),
      // Bild schwebt langsam (leichtes Zoomen und Wandern) – bei „Bewegung anhalten“ steht es still
      AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final t = look.still ? 0.0 : _c.value * 2 * math.pi;
          final s = 1.06 + .04 * math.sin(t);
          return Transform.translate(
            offset: Offset(math.sin(t * 2) * 10, math.cos(t) * 14),
            child: Transform.scale(scale: s, child: child),
          );
        },
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          layoutBuilder: (cur, prev) => Stack(fit: StackFit.expand, children: [...prev, if (cur != null) cur]),
          child: Image.asset(path, key: ValueKey(path), fit: BoxFit.cover, alignment: Alignment.topCenter, gaplessPlayback: true),
        ),
      ),
      if (!look.still) IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: _Fx(_c, k), size: Size.infinite))),
      if (widget.scrim > 0) ColoredBox(color: Colors.black.withValues(alpha: widget.scrim)),
      widget.child,
    ]);
  }
}

/// Bewegte Effekte je Kategorie (angelehnt an die Webseite)
class _Fx extends CustomPainter {
  _Fx(this.a, this.cat) : super(repaint: a);
  final Animation<double> a;
  final String cat;
  static final Map<String, TextPainter> _glyphs = {};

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
    final t = a.value; // 0..1 in 60 s
    final sec = t * 60;
    final rnd = math.Random(cat.hashCode);
    switch (cat) {
      case 'alle':
        {
          // schwebende „N“ und funkelnde Sterne
          for (var i = 0; i < 30; i++) {
            final x = rnd.nextDouble() * w, y = rnd.nextDouble() * h, ph = rnd.nextDouble() * 6.3, sp = .5 + rnd.nextDouble();
            final al = .3 + .7 * (.5 + .5 * math.sin(sec * sp * 2 + ph));
            _glow(canvas, Offset(x, y), .9 + rnd.nextDouble() * 1.3, const Color(0xFFBFD4FF), al);
          }
          for (var i = 0; i < 12; i++) {
            final x0 = rnd.nextDouble(), sp = .015 + rnd.nextDouble() * .03, ph = rnd.nextDouble();
            final sz = 18.0 + rnd.nextInt(5) * 10;
            final y = h * (1.1 - _f(sec * sp + ph) * 1.25);
            final x = w * x0 + math.sin(sec * .4 + ph * 6) * 26;
            final tp = _glyph('N', sz, const Color(0xFFD9A066).withValues(alpha: .35));
            canvas.save();
            canvas.translate(x, y);
            canvas.rotate(math.sin(sec * .3 + ph * 6) * .6);
            tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
            canvas.restore();
          }
        }
      case 'messer':
        {
          // Funken steigen aus der Glut, dazu glimmende Glut unten
          final glow = Paint()
            ..shader = ui.Gradient.radial(Offset(w * .5, h * 1.05), h * .45, [const Color(0x66FF6A1A), const Color(0x00FF6A1A)]);
          canvas.drawRect(Offset.zero & size, glow);
          for (var i = 0; i < 46; i++) {
            final x0 = rnd.nextDouble(), sp = .12 + rnd.nextDouble() * .25, ph = rnd.nextDouble(), dx = (rnd.nextDouble() - .5) * 120;
            final life = _f(sec * sp + ph);
            final y = h * (1.02 - life * 1.1);
            final x = w * x0 + dx * life + math.sin(sec * 3 + ph * 9) * 6;
            final al = (1 - life) * (life < .08 ? life / .08 : 1);
            final col = Color.lerp(const Color(0xFFFFF1C4), const Color(0xFFFF6A1A), life)!;
            canvas.drawLine(Offset(x, y), Offset(x - dx * .02, y + 10 + 14 * (1 - life)), Paint()
              ..color = col.withValues(alpha: .8 * al)
              ..strokeWidth = 1.6
              ..strokeCap = StrokeCap.round);
            _glow(canvas, Offset(x, y), 1.6, col, al);
          }
        }
      case 'pflanzen':
        {
          // Glühwürmchen wandern und blinken
          for (var i = 0; i < 40; i++) {
            final x0 = rnd.nextDouble(), y0 = rnd.nextDouble(), sp = .05 + rnd.nextDouble() * .08, ph = rnd.nextDouble() * 6.3;
            final x = w * _f(x0 + math.sin(sec * sp + ph) * .08 + math.sin(sec * sp * 2.3) * .03);
            final y = h * _f(y0 + math.cos(sec * sp * 1.3 + ph) * .06 - sec * .002);
            final blink = math.max(0.0, math.sin(sec * (.8 + sp * 6) + ph));
            _glow(canvas, Offset(x, y), 1.8 + rnd.nextDouble() * 1.4, const Color(0xFFD8FF7A), .15 + .85 * blink * blink);
          }
        }
      case 'filme':
        {
          // Lichtkegel der Projektoren schwenken, Popcorn schwebt
          for (final side in [0, 1]) {
            final ox = side == 0 ? w * .12 : w * .88;
            final ang = -math.pi / 2 + (side == 0 ? .35 : -.35) + math.sin(sec * .25 + side * 2) * .22;
            final len = h * .9, spread = .16;
            final path = Path()
              ..moveTo(ox, h)
              ..lineTo(ox + math.cos(ang - spread) * len, h + math.sin(ang - spread) * len)
              ..lineTo(ox + math.cos(ang + spread) * len, h + math.sin(ang + spread) * len)
              ..close();
            canvas.drawPath(path, Paint()
              ..shader = ui.Gradient.linear(Offset(ox, h), Offset(ox + math.cos(ang) * len, h + math.sin(ang) * len), [const Color(0x40FFF6D8), const Color(0x00FFF6D8)]));
          }
          for (var i = 0; i < 16; i++) {
            final x0 = rnd.nextDouble(), sp = .02 + rnd.nextDouble() * .03, ph = rnd.nextDouble(), sz = 4.0 + rnd.nextDouble() * 5;
            final y = h * (_f(sec * sp + ph) * 1.2 - .1);
            final x = w * x0 + math.sin(sec * .6 + ph * 7) * 20;
            final pp = Paint()..color = const Color(0xFFFFF4D6).withValues(alpha: .85);
            canvas.save();
            canvas.translate(x, y);
            canvas.rotate(sec * .8 + ph * 6);
            canvas.drawCircle(Offset(-sz * .5, 0), sz * .7, pp);
            canvas.drawCircle(Offset(sz * .5, -sz * .2), sz * .6, pp);
            canvas.drawCircle(Offset(0, sz * .5), sz * .55, pp);
            canvas.drawCircle(Offset(sz * .1, sz * .1), sz * .25, Paint()..color = const Color(0xFFE8B04A).withValues(alpha: .7));
            canvas.restore();
          }
        }
      case 'filament':
        {
          // Spulen drehen sich, bunte Filament-Punkte schweben
          const cols = [Color(0xFF3DDC76), Color(0xFFFFC43D), Color(0xFFFF6B5F), Color(0xFF5FB4FF), Color(0xFFEC4899), Color(0xFFFFFFFF)];
          for (var i = 0; i < 4; i++) {
            final o = Offset(w * (.15 + rnd.nextDouble() * .7), h * (.1 + rnd.nextDouble() * .8));
            final r = 26.0 + rnd.nextDouble() * 30;
            final pp = Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..color = cols[i].withValues(alpha: .22);
            for (var k = 0; k < 6; k++) {
              final st = sec * (i.isEven ? .6 : -.5) + k * math.pi / 3;
              canvas.drawArc(Rect.fromCircle(center: o, radius: r), st, .55, false, pp);
            }
          }
          for (var i = 0; i < 34; i++) {
            final x0 = rnd.nextDouble(), sp = .01 + rnd.nextDouble() * .02, ph = rnd.nextDouble();
            final y = h * (1.05 - _f(sec * sp + ph) * 1.1);
            final x = w * x0 + math.sin(sec * .5 + ph * 8) * 18;
            _glow(canvas, Offset(x, y), 1.6 + rnd.nextDouble() * 1.5, cols[i % cols.length], .7);
          }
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
      default:
        {
          // Schuhe und eigene Kategorien: weiche Lichtpunkte ziehen schräg vorbei
          for (var i = 0; i < 30; i++) {
            final x0 = rnd.nextDouble(), y0 = rnd.nextDouble(), sp = .01 + rnd.nextDouble() * .02;
            final x = w * _f(x0 + sec * sp);
            final y = h * _f(y0 + sec * sp * .4 + math.sin(sec * .5 + i) * .01);
            _glow(canvas, Offset(x, y), 1.4 + rnd.nextDouble() * 2, Colors.white, .5);
          }
        }
    }
  }

  @override
  bool shouldRepaint(covariant _Fx old) => old.cat != cat;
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
        filter: ui.ImageFilter.blur(sigmaX: look.blur, sigmaY: look.blur),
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

/// Logo „NEXUS“ der Kategorie (Bild aus der Webseite)
class NxLogo extends StatelessWidget {
  const NxLogo({super.key, required this.cat, this.height = 64});
  final String cat;
  final double height;
  @override
  Widget build(BuildContext context) {
    final k = bgKeys.contains(cat) ? cat : 'alle';
    // Das Bild hat rundum Platz, damit das Leuchten weich ausläuft – der Schriftzug selbst sitzt bündig links
    final h = height * 1.77;
    final pad = h * 30 / 110;
    return SizedBox(
      width: h * 1.58 - pad * 2,
      height: height + 8,
      child: OverflowBox(
        alignment: Alignment.centerLeft,
        minWidth: 0,
        maxWidth: h * 1.8,
        minHeight: 0,
        maxHeight: h,
        child: Transform.translate(
          offset: Offset(-pad, 0),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: Image.asset('assets/logo/$k.png', key: ValueKey(k), height: h, fit: BoxFit.contain, alignment: Alignment.centerLeft),
          ),
        ),
      ),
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
