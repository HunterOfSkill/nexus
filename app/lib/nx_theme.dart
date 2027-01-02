// Kategorie-Themen für Kategorien ohne eigene gezeichnete Animation:
// schwebende, zum Thema passende Gegenstände im Hintergrund und ein passend gestalteter NEXUS-Schriftzug.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

/// Von der App gesetzt: Name und Farbe einer Kategorie (auch eigener Kategorien)
String Function(String key)? nxCatName;
Color? Function(String key)? nxCatColor;

const nxThemeEmoji = <String, List<String>>{
  'games': ['🎮', '🕹️', '👾', '💿', '🏆', '🎲', '⭐'],
  'buecher': ['📚', '📖', '📕', '✒️', '🔖', '📜', '💭'],
  'figuren': ['🦸', '🦹', '🥷', '🦸\u200d♀️', '🧙', '🧛', '🦸\u200d♂️', '🧟', '🧚', '🐲', '🧞', '🦄', '🤖', '👾', '🦖'],
};

const nxEmoMap = <List<Object>>[
  [r'tasche|rucksack|bag\b|koffer', ["👜", "🎒", "🧳"]],
  [r'brille|glasses|sonnenbrill', ["👓", "🕶️"]],
  [r'hut\b|hüte|mütze|kappe|\bcaps?\b|hats?\b', ["🧢", "🎩", "👒"]],
  [r'parfum|duft|perfume', ["🧴", "🌸", "💐"]],
  [r'kerze|candle', ["🕯️", "✨"]],
  [r'schlüssel|key\b|keys\b', ["🗝️", "🔑"]],
  [r'stift|füller|kugelschreiber|pen\b|pens\b', ["🖊️", "✒️", "🖋️"]],
  [r'werkzeug|tool|hammer|schraub|bohr', ["🔧", "🔨", "🪛", "🔩"]],
  [r'angel|fishing', ["🎣", "🐟"]],
  [r'camping|zelt|tent', ["⛺", "🔥", "🌲"]],
  [r'wander|berg|hiking|mountain', ["⛰️", "🥾", "🌲"]],
  [r'pilz|mushroom', ["🍄", "🌲"]],
  [r'käse|cheese', ["🧀", "🥖"]],
  [r'bonbon|candy|süßigkeit|gummibär', ["🍬", "🍭", "🍫"]],
  [r'pizza|burger|pasta|nudel', ["🍕", "🍔", "🍝"]],
  [r'eis\b|ice cream|eiscreme', ["🍦", "🍨"]],
  [r'brot|bread|bäcker', ["🥖", "🥐", "🍞"]],
  [r'obst|frucht|fruit|apfel|apple', ["🍎", "🍊", "🍇", "🍓"]],
  [r'teddy|puppe|plüsch|stofftier|doll', ["🧸", "🎀", "⭐"]],
  [r'ritter|mittelalter|knight|schwert|sword|schild', ["🛡️", "⚔️", "🏰"]],
  [r'pirat|pirate', ["🏴‍☠️", "⚓", "💰"]],
  [r'dino', ["🦖", "🦕", "🌿"]],
  [r'flugzeug|flieger|plane|aviation|luftfahrt', ["✈️", "☁️", "🛩️"]],
  [r'schiff|boot|ship|boat|segel', ["⛵", "🚢", "⚓"]],
  [r'zug\b|eisenbahn|train|lok', ["🚂", "🚃", "🛤️"]],
  [r'rakete|rocket', ["🚀", "⭐"]],
  [r'globus|reise|travel|urlaub|souvenir|länder', ["🌍", "✈️", "🧳", "🗺️"]],
  [r'magnet', ["🧲", "⭐"]],
  [r'sticker|aufkleber', ["⭐", "🌈", "💫"]],
  [r'pin\b|pins\b|anstecker|button', ["📍", "⭐", "📌"]],
  [r'medaille|pokal|trophäe|trophy|orden\b|auszeichnung', ["🏆", "🥇", "🎖️"]],
  [r'schnee|winter|snow', ["❄️", "⛄", "☃️"]],
  [r'feuer|fire|feuerzeug|lighter', ["🔥", "✨"]],
  [r'muschel|strand|beach|shell', ["🐚", "🌊", "🏖️"]],
  [r'sonne|sun\b|solar', ["☀️", "🌤️"]],
  [r'regenschirm|umbrella', ["☂️", "🌧️"]],
  [r'ostern|easter|\bei\b|eier', ["🥚", "🐣", "🐰"]],
  [r'weihnacht|christmas|xmas', ["🎄", "⭐", "🎁"]],
  [r'halloween|kürbis|pumpkin', ["🎃", "👻", "🦇"]],
  [r'herz|liebe|love|heart', ["❤️", "💕", "💖"]],
  [r'kleid|mode|fashion|shirt|kleidung|jacke|hose|clothes', ["👕", "👗", "🧥"]],
  [r'socke|sock', ["🧦", "🧶"]],
  [r'wolle|strick|knit|häkel|nähen|stoff', ["🧶", "🧵", "🪡"]],
  [r'blume|flower|blüte|garten|garden', ["🌸", "🌼", "🌷", "🌻"]],
  [r'baum|tree|wald|forest', ["🌲", "🌳", "🍂"]],
  [r'vogel|vögel|bird', ["🐦", "🪶"]],
  [r'biene|bee|honig|honey', ["🐝", "🍯"]],
  [r'zahn|dental', ["🦷", "✨"]],
  [r'medizin|arzt|health|gesundheit', ["💊", "🩺", "❤️"]],
  [r'kamera|camera|foto|photo', ["📷", "🎞️", "📸"]],
  [r'radio|funk', ["📻", "📡"]],
  [r'telefon|phone', ["📞", "📱"]],
  [r'lampe|licht|lamp|light', ["💡", "✨"]],
  [r'waffe|weapon|pistole', ["🎯", "🛡️"]],
  [r'tarot|magie|magic|zauber|hexe|witch', ["🔮", "✨", "🌙"]],
  [r'spiegel|mirror', ["🪞", "✨"]],
  [r'vase|keramik|ceramic|töpfer|pottery', ["🏺", "🌿"]],
  [r'kunst|painting|gemälde', ["🎨", "🖼️"]],
  [r'film|kino|movie', ["🎬", "🍿"]],
  [r'anime|japan|asia|asien', ["🎌", "🍣", "🏮"]],
  [r'hund|dog', ["🐶", "🦴"]],
  [r'katze|cat\b', ["🐱", "🐟"]],
  [r'pferd|horse', ["🐴", "🍎"]],
];

/// Kategorie über Vögel? (eigene Kategorie, am Namen erkannt)
bool nxIsBirds(String key) => RegExp(r'vogel|vögel|bird').hasMatch((nxCatName?.call(key) ?? key).toLowerCase());

/// zeigt ein gespeichertes Foto (wird in main.dart gesetzt – braucht den Speicher)
Widget Function(String id)? nxPhoto;

List<String> nxEmojiFor(String key) {
  final t = nxThemeEmoji[key];
  if (t != null) return t;
  final n = (nxCatName?.call(key) ?? key).toLowerCase();
  for (final e in nxEmoMap) {
    if (RegExp(e[0] as String).hasMatch(n)) return [...(e[1] as List).cast<String>(), '✨'];
  }
  return const ['⭐', '✨', '💫'];
}

/// schwebende Gegenstände (Emoji) – steigen langsam auf, schaukeln und drehen sich leicht

/// durchgehende Uhr für alle Hintergründe (springt nie zurück)
final Stopwatch _nxSw = Stopwatch()..start();
double nxClock() => _nxSw.elapsedMicroseconds / 1e6;

/// ein frei schwebendes Teilchen: ungleichmäßiges Tempo, verschlungenes Pendeln, beim Neueintritt
/// jedes Mal neue Position/Größe/Art – dadurch wiederholt sich nichts an derselben Stelle.
class Drifter {
  double x = 0, y = 0, s = 0, v = 0, sw = 0, ph = 0, rot = 0;
  int k = 0;

  void spawn(math.Random r, {required bool initial, required bool up, required int kinds, required double minS, required double maxS, int avoid = -1}) {
    x = .03 + r.nextDouble() * .94;
    y = initial ? r.nextDouble() * 1.2 - .1 : (up ? 1.1 + r.nextDouble() * .15 : -.1 - r.nextDouble() * .15);
    s = minS + math.pow(r.nextDouble(), 1.6) * (maxS - minS); // eher kleine, ab und zu große
    v = .018 + r.nextDouble() * .03;
    sw = 10 + r.nextDouble() * 34;
    ph = r.nextDouble() * 100;
    rot = (r.nextDouble() - .5) * .9;
    k = kinds <= 1 ? 0 : r.nextInt(kinds);
    if (k == avoid && kinds > 1) k = (k + 1 + r.nextInt(kinds - 1)) % kinds;
  }

  /// true, wenn das Teilchen den Bildschirm verlassen hat
  bool step(double dt, double t, bool up) {
    final speed = v * (1 + .45 * math.sin(t * .31 + ph) + .2 * math.sin(t * .83 + ph * 1.7)); // mal schneller, mal langsamer
    y += (up ? -1 : 1) * speed * dt;
    return up ? y < -.15 : y > 1.15;
  }

  Offset pos(Size size, double t) => Offset(x * size.width + math.sin(t * .43 + ph) * sw + math.sin(t * .17 + ph * 2.3) * sw * .8, y * size.height + math.sin(t * .29 + ph * .7) * 8);
  double angle(double t) => rot + math.sin(t * .5 + ph) * .22 + math.sin(t * .21 + ph * 1.3) * .16;
}

/// Takt-Helfer: liefert die vergangene Zeit seit dem letzten Bild (gedeckelt, nie negativ)
class _Dt {
  double? last;
  double call(double sec) {
    var dt = last == null ? .016 : sec - last!;
    if (dt < 0 || dt > .1) dt = .016;
    last = sec;
    return dt;
  }
}

class FloatFx {
  String _key = '';
  List<String> _em = const [];
  final List<Drifter> _p = [];
  final _clk = _Dt();
  double _w = 0;
  final _r = math.Random(9);
  final Map<String, ui.Picture> _pics = {};
  double acc = 0;
  double? last;
  int _lastClear = -1;
  double _since = 0;

  // Im Browser fehlen oft passende Emoji-Schriften (Kästchen) – dort mitgelieferte Emoji-Bilder zeichnen.
  static final Map<String, ui.Image?> _imgs = {};
  static String _emName(String e) => e.runes.where((r) => r != 0xFE0F).map((r) => r.toRadixString(16)).join('_');
  ui.Image? _img(String e) {
    if (_imgs.containsKey(e)) return _imgs[e];
    _imgs[e] = null;
    rootBundle.load('assets/emoji/${_emName(e)}.png').then((d) async {
      final codec = await ui.instantiateImageCodec(d.buffer.asUint8List());
      _imgs[e] = (await codec.getNextFrame()).image;
    }).catchError((_) {});
    return null;
  }

  ui.Picture _pic(String e, double s) => _pics.putIfAbsent('$e$s', () {
        final r = ui.PictureRecorder();
        final c = Canvas(r);
        final tp = TextPainter(text: TextSpan(text: e, style: TextStyle(fontSize: s)), textDirection: TextDirection.ltr)..layout();
        tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
        return r.endRecording();
      });

  void paint(Canvas c, Size size, double tt, String key, {bool still = false}) {
    if (key != _key) {
      _key = key;
      _since = 0;
      _lastClear = -1;
      _em = nxEmojiFor(key);
      _p.clear();
    }
    final big = size.width >= 600;
    final n = key == 'buecher' ? (big ? 20 : 14) : (big ? 30 : 20); // Bücher: Platz für die Comic-Wörter
    if (_p.length != n || _w != size.width) {
      _w = size.width;
      _p.clear();
      for (var i = 0; i < n; i++) {
        _p.add(Drifter()..spawn(_r, initial: true, up: true, kinds: _em.length, minS: big ? 30 : 24, maxS: big ? 74 : 56));
      }
    }
    final ms = tt * 1000;
    var dt = last == null ? 16.0 : ms - last!;
    if (dt < 0 || dt > 50) dt = dt < 0 ? 16 : 50;
    last = ms;
    if (!still) acc += dt / 1000;
    // Im Browser lädt die Emoji-Schrift erst nach – zwischengespeicherte Bilder
    // in den ersten 30 s regelmäßig neu zeichnen, sonst bleiben leere Kästchen stehen.
    _since += dt / 1000;
    if (_since < 30 && (_since * 2).floor() != _lastClear) {
      _lastClear = (_since * 2).floor();
      _pics.clear();
    }
    final T = acc, W = size.width;
    final col = nxCatColor?.call(key) ?? const Color(0xFFE6C34A);
    final step = still ? 0.0 : _clk(tt);
    for (final q in _p) {
      if (q.step(step, T, true)) q.spawn(_r, initial: false, up: true, kinds: _em.length, minS: W >= 600 ? 30 : 24, maxS: W >= 600 ? 74 : 56, avoid: q.k);
      final o = q.pos(size, T);
      final px = o.dx, py = o.dy;
      final s = q.s;
      // weicher Schein in Kategoriefarbe hinter dem Gegenstand
      c.drawCircle(Offset(px, py), s * .9, Paint()..shader = ui.Gradient.radial(Offset(px, py), s * .9, [col.withValues(alpha: .22), col.withValues(alpha: 0)]));
      c.save();
      c.translate(px, py);
      c.rotate(q.angle(T));
      c.saveLayer(Rect.fromCircle(center: Offset.zero, radius: s), Paint()..color = const Color(0x8C000000));
      final e = _em[q.k % _em.length];
      if (kIsWeb) {
        final im = _img(e);
        if (im != null) {
          final d = s * 1.05;
          c.drawImageRect(im, Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()), Rect.fromCenter(center: Offset.zero, width: d, height: d), Paint()..filterQuality = FilterQuality.medium);
        }
      } else {
        c.drawPicture(_pic(e, s));
      }
      c.restore();
      c.restore();
    }
  }
}

/// NEXUS-Schriftzug passend zur Kategorie (für Kategorien ohne eigene Logo-Animation)
class ThemedLogo extends StatefulWidget {
  const ThemedLogo({super.key, required this.cat, required this.height, this.still = false});
  final String cat;
  final double height;
  final bool still;
  @override
  State<ThemedLogo> createState() => _ThemedLogoState();
}

class _ThemedLogoState extends State<ThemedLogo> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 8)); // eine volle Farbrunde – nahtlos, ohne Sprung

  final Stopwatch _sw = Stopwatch()..start(); // Zeit seit dem Einblenden (Intro-Animation)

  @override
  void initState() {
    super.initState();
    if (!widget.still) _c.repeat();
  }

  @override
  void didUpdateWidget(covariant ThemedLogo old) {
    super.didUpdateWidget(old);
    if (old.cat != widget.cat) _sw
      ..reset()
      ..start();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  ({List<Color> cols, List<Shadow> glow, FontWeight w, double ls, String? family}) _style() {
    switch (widget.cat) {
      case 'sammelkarten':
        return (cols: const [Color(0xFFFF6FD8), Color(0xFFFFE066), Color(0xFF7CFFB2), Color(0xFF6FD3FF), Color(0xFFB48CFF), Color(0xFFFF6FD8)], glow: const [Shadow(color: Color(0x99FFFFFF), blurRadius: 14)], w: FontWeight.w900, ls: 3, family: null);
      case 'games':
        return (cols: const [Color(0xFF39F3FF), Color(0xFFB04DFF), Color(0xFFFF3DCB), Color(0xFF39F3FF)], glow: const [Shadow(color: Color(0xCC39F3FF), blurRadius: 16), Shadow(color: Color(0x99FF3DCB), blurRadius: 28)], w: FontWeight.w900, ls: 5, family: 'monospace');
      case 'buecher':
        return (cols: const [Color(0xFF8A6420), Color(0xFFF7DD8A), Color(0xFFB8862B), Color(0xFFFFF1C2), Color(0xFF8A6420)], glow: const [Shadow(color: Color(0x88000000), blurRadius: 4, offset: Offset(0, 2)), Shadow(color: Color(0x66E8C060), blurRadius: 14)], w: FontWeight.w800, ls: 4, family: 'serif');
      case 'figuren':
        return (cols: const [Color(0xFFFF5FA8), Color(0xFFFFC2E0), Color(0xFFFF8A3D), Color(0xFFFF5FA8)], glow: const [Shadow(color: Color(0x99FF5FA8), blurRadius: 16)], w: FontWeight.w900, ls: 3, family: null);
      default:
        final c = nxCatColor?.call(widget.cat) ?? const Color(0xFFE6C34A);
        final hi = Color.lerp(c, Colors.white, .55)!, lo = Color.lerp(c, Colors.black, .25)!;
        return (cols: [lo, hi, c, hi, lo], glow: [Shadow(color: c.withValues(alpha: .6), blurRadius: 16)], w: FontWeight.w900, ls: 3, family: null);
    }
  }

  /// Bücher/Comics: NEXUS knallt im Comic-Stil heraus –
  /// roter Sprechblasen-Stern mit Rasterpunkten, dicke schwarze Kontur, Buchstaben hüpfen nacheinander herein
  Widget _book(TextStyle base, ({List<Color> cols, List<Shadow> glow, FontWeight w, double ls, String? family}) st, double t, double p) {
    const word = 'NEXUS';
    final h = widget.height;
    final burst = Curves.elasticOut.transform(((t - .1) / .9).clamp(0.0, 1.0));
    final fs = h * .86;
    final txt = base.copyWith(fontSize: fs, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, letterSpacing: 1, height: 1);
    // alle ~8 s ein kleiner „Pop“: Stern zuckt, Buchstaben hüpfen kurz
    final pph = t > 2.5 ? (t - 2.5) % 8.0 : 9.0;
    final pop = pph < .7 ? math.sin(pph / .7 * math.pi) : 0.0; // weich rein und raus (kein Ruck)
    return Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.center, children: [
      SizedBox(width: h * .3),
      Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
        // Sprechblasen-Stern hinter der Schrift
        Positioned.fill(
          left: -h * .35,
          right: -h * .35,
          top: -h * .18,
          bottom: -h * .18,
          child: Transform.scale(
            scale: burst * (1 + pop * .08),
            child: Transform.rotate(angle: math.sin(t * .8) * .03 - .04, child: CustomPaint(painter: _ComicBurst(t))),
          ),
        ),
        Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < word.length; i++)
            Builder(builder: (_) {
              final li = Curves.elasticOut.transform(((t - .35 - i * .12) / .8).clamp(0.0, 1.0));
              final bob = math.sin(t * 2.4 + i * .9) * h * .025 - pop * math.sin(i * 1.3 + 1) * h * .08;
              return Transform.translate(
                offset: Offset(0, bob),
                child: Transform.rotate(
                  angle: (i.isEven ? -.06 : .05) * li,
                  child: Transform.scale(
                    scale: li,
                    child: Stack(children: [
                      // versetzter Schatten + dicke schwarze Kontur, darüber gelb-orange Füllung
                      Transform.translate(offset: Offset(h * .05, h * .05), child: Text(word[i], style: txt.copyWith(foreground: Paint()..style = PaintingStyle.stroke..strokeWidth = h * .16..color = const Color(0xFF1A0E08)))),
                      Text(word[i], style: txt.copyWith(foreground: Paint()..style = PaintingStyle.stroke..strokeWidth = h * .13..strokeJoin = StrokeJoin.round..color = const Color(0xFF1A0E08))),
                      ShaderMask(
                        blendMode: BlendMode.srcIn,
                        shaderCallback: (r) => const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFF36B), Color(0xFFFFC21A), Color(0xFFFF7A1A)], stops: [0, .55, 1]).createShader(r),
                        child: Text(word[i], style: txt.copyWith(color: Colors.white)),
                      ),
                      // Glanzlicht oben links
                      ClipRect(clipper: _TopHalf(), child: Text(word[i], style: txt.copyWith(color: Colors.white.withValues(alpha: .28)))),
                    ]),
                  ),
                ),
              );
            }),
        ]),
      ]),
    ]);
  }

  /// Figuren: echte Glasvitrine – Rahmen erscheint, Innenbeleuchtung flackert an, die Buchstaben werden
  /// wie Figuren auf den Glasboden gestellt, dann gleitet die Glastür zu (Spiegelungen, Griff). Schimmer alle 6 s.
  Widget _figures(TextStyle base, ({List<Color> cols, List<Shadow> glow, FontWeight w, double ls, String? family}) st, double t, double p) {
    const word = 'NEXUS';
    final h = widget.height;
    final col = nxCatColor?.call(widget.cat) ?? const Color(0xFFFF5FA8);
    final light = Color.lerp(col, Colors.white, .55)!, dark = Color.lerp(col, Colors.black, .45)!;
    final txt = base.copyWith(fontSize: h * .62, fontWeight: FontWeight.w900, height: 1, letterSpacing: 0);
    final lw = h * .5; // Breite pro Figur
    final pad = h * .14;
    final W = lw * word.length + pad * 2, H = h + 8;
    final frame = Curves.easeOutCubic.transform((t / .45).clamp(0.0, 1.0));
    final ls = t - .45; // Licht flackert an
    final lamp = ls < 0 ? 0.0 : (ls < .4 ? ((ls * 30).floor() % 3 == 0 ? .25 : 1.0) : 1.0);
    final door = Curves.easeInOutCubic.transform(((t - 2.0) / .6).clamp(0.0, 1.0));
    final sweep = t > 3.0 ? ((t - 3.0) % 6.0) / 1.0 : -1.0;
    return SizedBox(
      width: W,
      height: H,
      child: Opacity(
        opacity: frame,
        child: Transform.scale(
          scale: .9 + .1 * frame,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(child: CustomPaint(painter: _CabinetBack(lamp, light))),
            for (var i = 0; i < word.length; i++)
              Builder(builder: (_) {
                final dt = t - .9 - i * .17;
                if (dt <= 0) return const SizedBox.shrink();
                final f = Curves.easeOutBack.transform((dt / .4).clamp(0.0, 1.0));
                final pose = t > 4 && ((t - 4 - i * .15) % 8.0) < .5 ? math.sin(((t - 4 - i * .15) % 8.0) / .5 * math.pi) : 0.0;
                return Positioned(
                  left: pad + i * lw,
                  width: lw,
                  bottom: H * .17,
                  child: Opacity(
                    opacity: (dt / .2).clamp(0.0, 1.0),
                    child: Transform.translate(
                      offset: Offset(0, -h * .35 * (1 - f) - pose * h * .12),
                      child: Transform.rotate(
                        angle: pose * (i.isEven ? .15 : -.15),
                        alignment: Alignment.bottomCenter,
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Stack(children: [
                            ShaderMask(
                              blendMode: BlendMode.srcIn,
                              shaderCallback: (r) => LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [light, col, dark], stops: const [0, .5, 1]).createShader(r),
                              child: Text(word[i], style: txt.copyWith(color: Colors.white)),
                            ),
                            ClipRect(clipper: _TopHalf(), child: Text(word[i], style: txt.copyWith(color: Colors.white.withValues(alpha: .3 * (.4 + .6 * lamp))))),
                          ]),
                          // Figurensockel
                          Container(width: lw * .78, height: h * .07, decoration: BoxDecoration(borderRadius: BorderRadius.circular(h), gradient: const LinearGradient(colors: [Color(0xFF15151C), Color(0xFF4C4C5C), Color(0xFF15151C)]), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .5), blurRadius: 3, offset: const Offset(0, 2))])),
                        ]),
                      ),
                    ),
                  ),
                );
              }),
            // Glastür gleitet von rechts zu
            Positioned(
              top: H * .06,
              bottom: H * .06,
              left: pad * .55 + (W - pad * 1.1) * (1 - door),
              width: W - pad * 1.1,
              child: IgnorePointer(child: CustomPaint(painter: _CabinetGlass(door, sweep))),
            ),
            Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _CabinetFrame(col)))),
          ]),
        ),
      ),
    );
  }

  /// Sammelkarten: 5 Karten werden verdeckt ausgeteilt, drehen sich nacheinander um und zeigen je einen
  /// Buchstaben auf einer Holo-Karte; Regenbogen-Schimmer wandert, alle 8 s kippen die Karten kurz ins Licht.
  Widget _cards(TextStyle base, ({List<Color> cols, List<Shadow> glow, FontWeight w, double ls, String? family}) st, double t, double p) {
    const word = 'NEXUS';
    final h = widget.height;
    final ch = h * 1.0, cw = h * .7, gap = h * .07;
    const holo = [Color(0xFFFF6FD8), Color(0xFFFFE066), Color(0xFF7CFFB2), Color(0xFF6FD3FF), Color(0xFFB48CFF), Color(0xFFFF6FD8)];
    final txt = base.copyWith(fontSize: h * .6, fontWeight: FontWeight.w900, height: 1, letterSpacing: 0);
    return SizedBox(
      height: h + 8,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < word.length; i++)
          Builder(builder: (_) {
            final deal = Curves.easeOutCubic.transform(((t - i * .12) / .45).clamp(0.0, 1.0)); // austeilen
            final fl = Curves.easeInOutCubic.transform(((t - 1.0 - i * .22) / .5).clamp(0.0, 1.0)); // umdrehen
            final tc = t - 4.0 - i * .12;
            final tilt = tc > 0 && (tc % 8.0) < .8 ? math.sin((tc % 8.0) / .8 * math.pi) : 0.0; // ins Licht kippen
            final ang = fl * math.pi + tilt * .5;
            final front = fl >= .5;
            final lift = math.sin(fl * math.pi) * h * .12;
            final sh = t * .3 + i * .12; // Holo-Verlauf wandert stufenlos
            final face = ClipRRect(
              borderRadius: BorderRadius.circular(h * .08),
              child: SizedBox(
                width: cw,
                height: ch,
                child: front
                    ? Stack(alignment: Alignment.center, children: [
                        Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF241A3A), Color(0xFF120C22)]))),
                        // Holo-Folie
                        Opacity(
                          opacity: .28,
                          child: Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: holo, tileMode: TileMode.mirror, transform: _GradSlide(sh)))),
                        ),
                        ShaderMask(
                          blendMode: BlendMode.srcIn,
                          shaderCallback: (r) => LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: holo, tileMode: TileMode.mirror, transform: _GradSlide(-sh)).createShader(r),
                          child: Text(word[i], style: txt.copyWith(color: Colors.white, shadows: const [Shadow(color: Color(0x88FFFFFF), blurRadius: 8)])),
                        ),
                        // Glanz: weicher diagonaler Lichtschein, blendet an den Enden aus
                        Builder(builder: (_) {
                          final gp = (t * .28 + i * .14) % 1.0;
                          final ga = math.sin(gp * math.pi) * (.35 + tilt * .35);
                          final c0 = (gp * 1.6 - .3);
                          return Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Colors.white.withValues(alpha: 0), Colors.white.withValues(alpha: ga), Colors.white.withValues(alpha: 0)],
                                  stops: [(c0 - .18).clamp(0.0, 1.0), c0.clamp(0.0, 1.0), (c0 + .18).clamp(0.0, 1.0)],
                                ),
                              ),
                            ),
                          );
                        }),
                      ])
                    : CustomPaint(painter: _CardBack(t)),
              ),
            );
            return Padding(
              padding: EdgeInsets.only(right: gap),
              child: Opacity(
                opacity: deal,
                child: Transform.translate(
                  offset: Offset(-h * 2.2 * (1 - deal) - i * h * .3 * (1 - deal), -lift),
                  child: Transform.rotate(
                    angle: (1 - deal) * -.6 + (i - 2) * .03 * (1 - fl * .5),
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, .0025)
                        ..rotateY(ang),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(h * .08),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .45), blurRadius: 5, offset: const Offset(0, 3))],
                          border: Border.all(color: const Color(0xFFE8C766), width: 1.6),
                        ),
                        // Vorderseite gespiegelt zurückdrehen, damit der Buchstabe nicht seitenverkehrt ist
                        child: front ? Transform(alignment: Alignment.center, transform: Matrix4.rotationY(math.pi), child: face) : face,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
      ]),
    );
  }

  /// Vögel: Federn segeln von oben herab, landen und werden zu den Buchstaben von NEXUS
  Widget _birds(TextStyle base, ({List<Color> cols, List<Shadow> glow, FontWeight w, double ls, String? family}) st, double t, double p) {
    const word = 'NEXUS';
    final h = widget.height;
    final txt = base.copyWith(fontSize: h * .82);
    final col = nxCatColor?.call(widget.cat) ?? const Color(0xFFB08A6E);
    final hi = Color.lerp(col, Colors.white, .55)!;
    return SizedBox(
      height: h + 8,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < word.length; i++)
          Builder(builder: (_) {
            final t0 = i * .28; // Federn nacheinander
            final f = ((t - t0) / 1.1).clamp(0.0, 1.0); // Fallen
            final m = ((t - t0 - 1.0) / .45).clamp(0.0, 1.0); // Feder → Buchstabe
            final fall = Curves.easeOut.transform(f);
            final sway = math.sin(f * math.pi * 3 + i) * (1 - fall) * h * .5;
            final y = -h * 1.6 * (1 - fall);
            return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
              Opacity(
                opacity: m,
                child: ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (r) => LinearGradient(begin: Alignment(-2 + p * 4, 0), end: Alignment(p * 4, 0), colors: [col, hi, const Color(0xFF6FC3FF), hi, col], tileMode: TileMode.mirror).createShader(r),
                  child: Text(word[i], style: txt.copyWith(color: Colors.white, shadows: [Shadow(color: col.withValues(alpha: .5), blurRadius: 12)])),
                ),
              ),
              if (m < 1 && f > 0)
                Transform.translate(
                  offset: Offset(sway, y),
                  child: Transform.rotate(
                    angle: math.sin(f * math.pi * 3 + i) * .6 * (1 - fall) + .35,
                    child: Opacity(opacity: 1 - m, child: SizedBox(width: h * .34, height: h * .9, child: CustomPaint(painter: FeatherPainter(i.isEven ? null : col, t)))),
                  ),
                ),
            ]);
          }),
      ]),
    );
  }

  /// Games: NEXUS baut sich aus Klötzchen auf – Erde unten, Gras obendrauf (Klötzchen-Spiel-Look)
  Widget _games(TextStyle base, ({List<Color> cols, List<Shadow> glow, FontWeight w, double ls, String? family}) st, double t, double p) {
    final h = widget.height;
    final w = h * .62 * 5 + h * .08;
    const load = 2.6; // so lange „lädt“ der Monitor
    if (t < load) {
      // 1) Monitor schaltet sich ein, neongrün „Loading NEXUS.exe…“ mit Ladebalken
      final on = (t / .3).clamp(0.0, 1.0);
      final dots = '.' * ((t * 3).floor() % 4);
      final prog = ((t - .4) / (load - .7)).clamp(0.0, 1.0);
      final fade = t > load - .25 ? (load - t) / .25 : 1.0;
      const green = Color(0xFF39FF6A);
      return Opacity(
        opacity: fade.clamp(0.0, 1.0),
        child: SizedBox(
          width: w,
          height: h * 1.05,
          child: Align(
            alignment: Alignment.centerLeft,
            child: ClipRect(
              child: Align(
                heightFactor: math.max(.05, on),
                child: Container(
                  width: w,
                  height: h * .95,
                  padding: EdgeInsets.symmetric(horizontal: h * .16, vertical: h * .1),
                  decoration: BoxDecoration(
                    color: const Color(0xFF05100A),
                    borderRadius: BorderRadius.circular(h * .14),
                    border: Border.all(color: const Color(0xFF3A4048), width: h * .07),
                    boxShadow: const [BoxShadow(color: Color(0x5539FF6A), blurRadius: 16)],
                  ),
                  child: Stack(children: [
                    Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('> Loading NEXUS.exe$dots', style: TextStyle(fontFamily: 'monospace', fontFamilyFallback: const ['Courier', 'Menlo'], color: green, fontSize: h * .26, fontWeight: FontWeight.w700, shadows: const [Shadow(color: green, blurRadius: 8)])),
                      ),
                      SizedBox(height: h * .1),
                      Container(
                        height: h * .12,
                        decoration: BoxDecoration(border: Border.all(color: green.withValues(alpha: .7), width: 1.2)),
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.all(1.5),
                        child: FractionallySizedBox(widthFactor: prog, child: Container(color: green)),
                      ),
                    ]),
                    Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _ScanFx(t)))),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
    }
    // 2) danach baut sich NEXUS aus Klötzchen auf – mit Schwert und Schild
    return SizedBox(width: w, height: h * 1.05, child: CustomPaint(painter: _PixelWord(t - load)));
  }

  @override
  Widget build(BuildContext context) {
    final st = _style();
    final fs = widget.height * .82;
    final base = TextStyle(fontSize: fs, fontWeight: st.w, letterSpacing: st.ls, height: 1, fontFamily: st.family);
    return SizedBox(
      height: widget.height + 8,
      child: Align(
        alignment: Alignment.centerLeft,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final p = _c.value;
            final t = widget.still ? 99.0 : _sw.elapsedMilliseconds / 1000;
            if (widget.cat == 'games') return _games(base, st, t, p);
            if (widget.cat == 'buecher') return _book(base, st, t, p);
            if (widget.cat == 'figuren') return _figures(base, st, t, p);
            if (widget.cat == 'sammelkarten') return _cards(base, st, t, p);
            if (widget.cat == 'messer') return SizedBox(width: widget.height * 4.35, height: widget.height + 8, child: CustomPaint(painter: _KnifeLogo(t, widget.height)));
            if (nxIsBirds(widget.cat)) return _birds(base, st, t, p);
            return Stack(children: [
              // Leuchten
              Text('NEXUS', style: base.copyWith(color: Colors.transparent, shadows: st.glow)),
              // Farbverlauf wandert über die Buchstaben
              ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (r) => LinearGradient(
                  begin: Alignment(-1 + p * 4 - 1, 0),
                  end: Alignment(1 + p * 4 - 1, 0), // waagrecht: eine Runde = genau eine Musterlänge → nahtlos
                  colors: st.cols,
                  tileMode: TileMode.mirror,
                ).createShader(r),
                child: Text('NEXUS', style: base.copyWith(color: Colors.white)),
              ),
              // Glanzlicht
              ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (r) {
                  final x = -.3 + ((p * 1.6) % 1.6);
                  return LinearGradient(colors: const [Color(0x00FFFFFF), Color(0x88FFFFFF), Color(0x00FFFFFF)], stops: [(x - .08).clamp(0, 1), x.clamp(0, 1), (x + .08).clamp(0, 1)]).createShader(r);
                },
                child: Text('NEXUS', style: base.copyWith(color: Colors.white)),
              ),
            ]);
          },
        ),
      ),
    );
  }
}


/// Emoji als Widget: in der App die normalen Apple-Emojis, im Browser die mitgelieferten Bilder (keine Kästchen)
class NxEmoji extends StatelessWidget {
  const NxEmoji(this.e, {super.key, this.size = 18});
  final String e;
  final double size;
  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return Text(e, style: TextStyle(fontSize: size, height: 1.1));
    final n = e.runes.where((r) => r != 0xFE0F).map((r) => r.toRadixString(16)).join('_');
    return Image.asset('assets/emoji/$n.png', width: size * 1.15, height: size * 1.15, errorBuilder: (_, __, ___) => Text(e, style: TextStyle(fontSize: size)));
  }
}

/// passendes Emoji für ein Eingabefeld (Schlüssel der festen Kategorien, sonst nach Feldname)
const nxFieldEmoji = <String, String>{
  'hersteller': '🏭', 'marke': '🏷️', 'typ': '🔖', 'bauart': '🛠️', 'stahl': '⚙️', 'griff': '✋', 'laenge': '📏', 'gesamt': '📐',
  'gewicht': '⚖️', 'haerte': '💎', 'form': '🔪', 'arret': '🔒', 'oeff': '👐', 'preis': '💶', 'p42a': '📜',
  'gattung': '🌿', 'familie': '🧬', 'standort': '☀️', 'wasser': '💧', 'winterhart': '❄️', 'giessen': '🚿', 'gegossen': '🕒',
  'reihe': '📚', 'teil': '🔢', 'genre': '🎭', 'jahr': '📅', 'fsk': '🔞', 'regie': '🎬', 'format': '💿', 'anbieter': '📺', 'gesehen': '👁️',
  'modell': '👟', 'hoehe': '📏', 'groesse': '📐', 'farbe': '🎨', 'material': '🧵', 'zeitraum': '🗓️', 'limitiert': '⭐',
  'stueck': '📦', 'artnr': '🔢', 'edition': '⭐', 'edjahr': '📅',
  'gang': '🍽️', 'kueche': '🌍', 'zeit': '⏱️', 'portionen': '👥', 'schwierigkeit': '📊', 'quelle': '🔗', 'zutaten': '🥕', 'schritte': '🥄',
  'spiel': '🃏', 'set': '📚', 'nummer': '🔢', 'sprache': '🌐', 'seltenheit': '💎', 'variante': '✨', 'zustand': '🔍', 'grading': '🏅',
  'note': '🎯', 'cert': '📜', 'anzahl': '📦', 'wert': '📈',
  'plattform': '🎮', 'vollst': '📦', 'region': '🌍', 'publisher': '🏢', 'usk': '🔞', 'gespielt': '🏆',
  'art': '📖', 'autor': '✍️', 'band': '🔢', 'verlag': '🏢', 'isbn': '🔢', 'einband': '📘', 'besonders': '⭐', 'gelesen': '🔖',
  'serie': '🎬', 'massstab': '📐', 'verpackung': '📦', 'inhalt': '🎁', 'limnr': '🔢', 'auflage': '🔢', 'baende': '📚',
  '_sensor': '📡', '_name': '✏️', '_note': '📝',
};


/// feine Bildzeilen eines Röhrenmonitors + ein heller Streifen, der langsam durchläuft
class _ScanFx extends CustomPainter {
  _ScanFx(this.t);
  final double t;
  @override
  void paint(Canvas c, Size s) {
    final lp = Paint()..color = const Color(0x22000000);
    for (var y = 0.0; y < s.height; y += 3) {
      c.drawRect(Rect.fromLTWH(0, y, s.width, 1.2), lp);
    }
    final y = (t * 18) % (s.height + 30) - 15;
    c.drawRect(Rect.fromLTWH(0, y, s.width, 12), Paint()..shader = ui.Gradient.linear(Offset(0, y), Offset(0, y + 12), const [Color(0x0039F3FF), Color(0x1839F3FF), Color(0x0039F3FF)], const [0, .5, 1]));
  }

  @override
  bool shouldRepaint(covariant _ScanFx o) => true;
}


/// Buch von vorne: zwei Deckel klappen auf, Seiten, rotes Lesebändchen hängt heraus
class _BookFx extends CustomPainter {
  _BookFx(this.open, this.write, this.t);
  final double open, write, t;
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final cx = w / 2, top = h * .18, bot = h * .88;
    final half = (w * .46) * open.clamp(0.05, 1.1);
    final cover = Paint()..color = const Color(0xFF6B3A1E);
    final page = Paint()..color = const Color(0xFFF3E6C4);
    // Deckel
    final lift = h * .06 * open;
    c.drawPath(Path()..moveTo(cx, top + lift)..lineTo(cx - half - 2, top)..lineTo(cx - half - 2, bot)..lineTo(cx, bot + lift * .4)..close(), cover);
    c.drawPath(Path()..moveTo(cx, top + lift)..lineTo(cx + half + 2, top)..lineTo(cx + half + 2, bot)..lineTo(cx, bot + lift * .4)..close(), cover);
    // Seiten (leicht gewölbt)
    if (open > .15) {
      final l = Path()..moveTo(cx, top + lift + 3)..quadraticBezierTo(cx - half * .5, top - 2, cx - half + 2, top + 3)..lineTo(cx - half + 2, bot - 3)..quadraticBezierTo(cx - half * .5, bot - 6, cx, bot + lift * .4 - 2)..close();
      final r = Path()..moveTo(cx, top + lift + 3)..quadraticBezierTo(cx + half * .5, top - 2, cx + half - 2, top + 3)..lineTo(cx + half - 2, bot - 3)..quadraticBezierTo(cx + half * .5, bot - 6, cx, bot + lift * .4 - 2)..close();
      c.drawPath(l, page);
      c.drawPath(r, page);
      final ln = Paint()
        ..color = const Color(0x55806040)
        ..strokeWidth = .8;
      for (var i = 1; i < 5; i++) {
        final y = top + (bot - top) * i / 5.5;
        c.drawLine(Offset(cx - half * .8, y), Offset(cx - half * .15, y), ln);
        c.drawLine(Offset(cx + half * .15, y), Offset(cx + half * .8, y), ln);
      }
      // goldener Schimmer über den Seiten
      c.drawCircle(Offset(cx, (top + bot) / 2), half * 1.1, Paint()..shader = ui.Gradient.radial(Offset(cx, (top + bot) / 2), half * 1.1, [const Color(0x44FFE7A0), const Color(0x00FFE7A0)]));
    }
    // Lesebändchen am Buchrücken (wird zum Schreiben nach rechts gezogen)
    final rib = Paint()
      ..color = const Color(0xFFC0202A)
      ..strokeWidth = math.max(2, h * .06)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final wob = math.sin(t * 3) * h * .04;
    if (write <= 0 || write >= 1) {
      c.drawPath(Path()..moveTo(cx, top + lift)..quadraticBezierTo(cx + h * .08 + wob, bot, cx + h * .02, bot + h * .12), rib);
    } else {
      c.drawPath(Path()..moveTo(cx, top + lift)..quadraticBezierTo(cx + w * .3, h * .35 + wob, w + 4, h * .78), rib);
    }
  }

  @override
  bool shouldRepaint(covariant _BookFx o) => true;
}

/// Spitze des Lesebändchens, die gerade schreibt (leichte Welle)
class _RibbonTip extends CustomPainter {
  _RibbonTip(this.x, this.h, this.t);
  final double x, h, t;
  @override
  void paint(Canvas c, Size s) {
    final rib = Paint()
      ..color = const Color(0xFFC0202A)
      ..strokeWidth = math.max(2, h * .06)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final y = s.height * .82 + math.sin(t * 14) * h * .08;
    c.drawPath(Path()..moveTo(-h * .1, s.height * .78)..quadraticBezierTo(x * .5, s.height * .95, x, y), rib);
    // Schwalbenschwanz-Ende des Bändchens
    c.drawPath(Path()..moveTo(x, y)..lineTo(x + h * .08, y + h * .14)..lineTo(x, y + h * .08)..lineTo(x - h * .08, y + h * .14)..close(), Paint()..color = const Color(0xFFC0202A));
    c.drawCircle(Offset(x, y), h * .09, Paint()..shader = ui.Gradient.radial(Offset(x, y), h * .09, [const Color(0x99FFE7A0), const Color(0x00FFE7A0)]));
  }

  @override
  bool shouldRepaint(covariant _RibbonTip o) => true;
}

class _RevealX extends CustomClipper<Rect> {
  _RevealX(this.f);
  final double f;
  @override
  Rect getClip(Size s) => Rect.fromLTWH(-20, -20, (s.width + 20) * f + 20, s.height + 40);
  @override
  bool shouldReclip(covariant _RevealX o) => o.f != f;
}

/// Eine Feder: Kiel + Fahne mit feinen Ästen. Ohne Farbe = Elsterfeder, die blau-grün-violett schimmert.
class FeatherPainter extends CustomPainter {
  FeatherPainter(this.color, this.t);
  final Color? color;
  final double t;
  @override
  void paint(Canvas c, Size s) => drawFeather(c, Offset(s.width / 2, s.height / 2), s.height, 0, color, t);
  @override
  bool shouldRepaint(covariant FeatherPainter o) => true;
}

void drawFeather(Canvas c, Offset o, double len, double rot, Color? color, double t, {double alpha = 1}) {
  c.save();
  c.translate(o.dx, o.dy);
  c.rotate(rot);
  final w = len * .2;
  final vane = Path()
    ..moveTo(0, -len / 2)
    ..cubicTo(w * 1.3, -len * .3, w * 1.1, len * .18, w * .15, len * .36)
    ..lineTo(0, len * .3)
    ..lineTo(-w * .15, len * .36)
    ..cubicTo(-w * 1.0, len * .15, -w * 1.2, -len * .32, 0, -len / 2)
    ..close();
  final Shader sh;
  if (color == null) {
    // Elster: dunkel mit wanderndem blau-grün-violetten Schimmer
    final k = .5 + .5 * math.sin(t * .7); // pendelt weich statt zurückzuspringen
    sh = ui.Gradient.linear(Offset(-w, -len / 2), Offset(w, len / 2), [
      const Color(0xFF0E1420),
      Color.lerp(const Color(0xFF1E6F8F), const Color(0xFF2E8F5E), k)!,
      Color.lerp(const Color(0xFF5B3FA0), const Color(0xFF1E6F8F), k)!,
      const Color(0xFF0E1420),
    ].map((e) => e.withValues(alpha: alpha)).toList(), [0, .35 + .2 * math.sin(t), .7, 1]);
  } else {
    final hi = Color.lerp(color, Colors.white, .45)!;
    sh = ui.Gradient.linear(Offset(-w, -len / 2), Offset(w, len / 2), [hi, color, Color.lerp(color, Colors.black, .35)!].map((e) => e.withValues(alpha: alpha)).toList(), const [0, .5, 1]);
  }
  c.drawPath(vane, Paint()..shader = sh);
  // feine Äste der Fahne
  final barb = Paint()
    ..color = Colors.white.withValues(alpha: .16 * alpha)
    ..strokeWidth = math.max(.5, len * .008);
  for (var i = 0; i < 14; i++) {
    final y = -len * .42 + i * len * .055;
    c.drawLine(Offset(0, y), Offset(w * .95, y - len * .06), barb);
    c.drawLine(Offset(0, y), Offset(-w * .9, y - len * .06), barb);
  }
  // Kiel
  c.drawLine(Offset(0, -len / 2), Offset(0, len / 2), Paint()
    ..color = const Color(0xFFEDE3D0).withValues(alpha: .85 * alpha)
    ..strokeWidth = math.max(1, len * .018)
    ..strokeCap = StrokeCap.round);
  c.restore();
}

/// Hintergrund Vögel: Federn segeln von oben nach unten (pendeln, drehen sich), einige schimmern wie eine Elsterfeder
class FeatherFx {
  final _r = math.Random(31);
  final List<Drifter> _p = [];
  final _clk = _Dt();
  double _w = 0;

  void paint(Canvas c, Size size, double sec, {bool still = false}) {
    final big = size.width > 700;
    final n = big ? 24 : 16;
    if (_p.length != n || _w != size.width) {
      _w = size.width;
      _p.clear();
      for (var i = 0; i < n; i++) {
        _p.add(Drifter()..spawn(_r, initial: true, up: false, kinds: 7, minS: 30, maxS: 84));
      }
    }
    final t = still ? 0.0 : sec;
    final dt = still ? 0.0 : _clk(sec);
    const cols = [Color(0xFFB08A6E), Color(0xFF8C6A52), Color(0xFFD8C8B0), Color(0xFF6B7A8C)];
    for (final q in _p) {
      if (q.step(dt * .9, t, false)) q.spawn(_r, initial: false, up: false, kinds: 7, minS: 30, maxS: 84);
      final o = q.pos(size, t);
      // Pendeln wie eine echte Feder: kippt beim Hin- und Herschwingen mit
      final rot = math.sin(t * .9 + q.ph) * .55 + .25 + q.rot * .3;
      final col = q.k < 3 ? null : cols[(q.k - 3) % cols.length]; // Farbe bleibt pro Feder fest
      drawFeather(c, o, q.s, rot, col, t + q.ph, alpha: .55);
    }
  }
}


/// Comic-Lautwörter (POW!, BAM! …) schweben im Bücher/Comics-Hintergrund – im Stil des NEXUS-Comic-Logos:
/// roter Zackenstern mit Rasterpunkten, gelb-orange Schrift mit dicker schwarzer Kontur; ploppen beim Auftauchen auf.
class ComicWordsFx {
  static const _words = ['POW!', 'BAM!', 'WOW!', 'ZACK!', 'BOOM!', 'WHAM!', 'BÄM!', 'KRACH!', 'ZAP!', 'BANG!'];
  final _r = math.Random(77);
  final List<Drifter> _p = [];
  final List<double> _born = [];
  final _clk = _Dt();
  final Map<String, List<TextPainter>> _tp = {};
  double _w = 0;

  List<TextPainter> _text(String w, double fs) => _tp.putIfAbsent('$w$fs', () {
        final st = TextStyle(fontSize: fs, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, height: 1, letterSpacing: 1);
        final out = TextPainter(text: TextSpan(text: w, style: st.copyWith(foreground: Paint()..style = PaintingStyle.stroke..strokeWidth = fs * .16..strokeJoin = StrokeJoin.round..color = const Color(0xFF1A0E08))), textDirection: TextDirection.ltr)..layout();
        final box = Rect.fromLTWH(0, 0, out.width, out.height);
        final fill = TextPainter(
            text: TextSpan(text: w, style: st.copyWith(foreground: Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFF36B), Color(0xFFFFC21A), Color(0xFFFF7A1A)], stops: [0, .55, 1]).createShader(box))),
            textDirection: TextDirection.ltr)
          ..layout();
        return [out, fill];
      });

  void paint(Canvas c, Size size, double sec, {bool still = false}) {
    final big = size.width > 700;
    final n = big ? 9 : 6;
    if (_p.length != n || _w != size.width) {
      _w = size.width;
      _p.clear();
      _born.clear();
      for (var i = 0; i < n; i++) {
        _p.add(Drifter()..spawn(_r, initial: true, up: true, kinds: _words.length, minS: 0, maxS: 1));
        _born.add(-10);
      }
    }
    final t = still ? 0.0 : sec;
    final dt = still ? 0.0 : _clk(sec);
    final k = big ? 1.35 : 1.0;
    for (var i = 0; i < _p.length; i++) {
      final q = _p[i];
      if (q.step(dt * .8, t, true)) {
        q.spawn(_r, initial: false, up: true, kinds: _words.length, minS: 0, maxS: 1, avoid: q.k);
        _born[i] = t;
      }
      final o = q.pos(size, t);
      final fs = (20 + q.s * 16) * k;
      final tp = _text(_words[q.k], fs.roundToDouble());
      // Aufploppen beim Reinkommen + sanftes Pulsieren
      final age = t - _born[i];
      final pop = age < .6 ? Curves.elasticOut.transform((age / .6).clamp(0.0, 1.0)) : 1.0;
      final sc = pop * (1 + .05 * math.sin(t * 2.2 + q.ph));
      final bw = tp[0].width * 1.5, bh = tp[0].height * 1.9;
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(q.rot * .5 + math.sin(t * .6 + q.ph) * .08);
      c.scale(sc);
      c.saveLayer(Rect.fromCenter(center: Offset.zero, width: bw * 1.3, height: bh * 1.3), Paint()..color = const Color(0xB3000000));
      c.save();
      c.translate(-bw / 2, -bh / 2);
      _ComicBurst(t + q.ph).paint(c, Size(bw, bh));
      c.restore();
      final off = Offset(-tp[0].width / 2, -tp[0].height / 2);
      tp[0].paint(c, off + Offset(fs * .06, fs * .06));
      tp[0].paint(c, off);
      tp[1].paint(c, off);
      c.restore();
      c.restore();
    }
  }
}

/// roter Comic-Stern („POW!“-Form) mit Rasterpunkten und Speedlines
class _ComicBurst extends CustomPainter {
  _ComicBurst(this.t);
  final double t;
  @override
  void paint(Canvas c, Size s) {
    final o = s.center(Offset.zero);
    final rx = s.width / 2, ry = s.height / 2;
    const n = 18;
    final path = Path();
    for (var i = 0; i <= n * 2; i++) {
      final a = i * math.pi / n;
      final k = i.isEven ? 1.0 : (.74 + .06 * math.sin(i * 2.3));
      final pt = o + Offset(math.cos(a) * rx * k, math.sin(a) * ry * k);
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    c.drawPath(path.shift(const Offset(3, 3)), Paint()..color = const Color(0x661A0E08));
    c.drawPath(path, Paint()..shader = ui.Gradient.radial(o, rx, const [Color(0xFFFF4A3D), Color(0xFFD81E2A)]));
    // Rasterpunkte wie im gedruckten Comic
    c.save();
    c.clipPath(path);
    final dot = Paint()..color = const Color(0x33FFD2C8);
    for (var y = 0.0; y < s.height; y += 6) {
      for (var x = (y / 6).floor().isEven ? 0.0 : 3.0; x < s.width; x += 6) {
        final d = (Offset(x, y) - o).distance / rx;
        c.drawCircle(Offset(x, y), 1.6 * (1.1 - d).clamp(.2, 1.0), dot);
      }
    }
    c.restore();
    c.drawPath(path, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF1A0E08));
    // Speedlines außen
    final sp = Paint()
      ..color = const Color(0x88FFF1C2)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 10; i++) {
      final a = i * math.pi / 5 + .2 + math.sin(t * 1.5 + i) * .04;
      final r0 = 1.04 + .04 * math.sin(t * 3 + i);
      c.drawLine(o + Offset(math.cos(a) * rx * r0, math.sin(a) * ry * r0), o + Offset(math.cos(a) * rx * (r0 + .16), math.sin(a) * ry * (r0 + .16)), sp);
    }
  }

  @override
  bool shouldRepaint(covariant _ComicBurst o) => true;
}

/// Innenraum der Vitrine: dunkle Rückwand, LED-Leiste oben, Lichtkegel, Glasboden
class _CabinetBack extends CustomPainter {
  final double lamp;
  final Color c;
  _CabinetBack(this.lamp, this.c);
  @override
  void paint(Canvas canvas, Size s) {
    final r = RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(s.height * .08));
    canvas.drawRRect(r, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(const Color(0xFF14101C), c, .18 * lamp)!, const Color(0xFF0B0910)]).createShader(Offset.zero & s));
    // Lichtkegel von der LED-Leiste
    if (lamp > 0) {
      canvas.drawRect(Rect.fromLTWH(0, 0, s.width, s.height * .85), Paint()..shader = RadialGradient(center: const Alignment(0, -1.1), radius: 1.2, colors: [Colors.white.withValues(alpha: .22 * lamp), c.withValues(alpha: .08 * lamp), Colors.transparent]).createShader(Offset.zero & s));
    }
    // LED-Leiste
    final led = Rect.fromLTWH(s.width * .06, s.height * .07, s.width * .88, s.height * .035);
    canvas.drawRRect(RRect.fromRectAndRadius(led, const Radius.circular(3)), Paint()..color = Color.lerp(const Color(0xFF3A3A44), Colors.white, lamp)!);
    if (lamp > 0) canvas.drawRRect(RRect.fromRectAndRadius(led.inflate(2), const Radius.circular(4)), Paint()..color = Colors.white.withValues(alpha: .5 * lamp)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    // Glasboden mit heller Kante
    final fy = s.height * .83;
    canvas.drawRect(Rect.fromLTWH(s.width * .04, fy, s.width * .92, s.height * .06), Paint()..color = const Color(0x5590D8E8));
    canvas.drawLine(Offset(s.width * .04, fy), Offset(s.width * .96, fy), Paint()..color = Colors.white.withValues(alpha: .6)..strokeWidth = 1.2);
    canvas.drawLine(Offset(s.width * .04, fy + s.height * .06), Offset(s.width * .96, fy + s.height * .06), Paint()..color = const Color(0x8890D8E8)..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(_CabinetBack o) => o.lamp != lamp;
}

/// Glastür: leicht getönt, zwei schräge Spiegelstreifen, Griff; Schimmer läuft drüber
class _CabinetGlass extends CustomPainter {
  final double a, sweep;
  _CabinetGlass(this.a, this.sweep);
  @override
  void paint(Canvas canvas, Size s) {
    if (a <= 0) return;
    final r = RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(s.height * .05));
    canvas.save();
    canvas.clipRRect(r);
    canvas.drawRRect(r, Paint()..color = const Color(0x18BFEFFF));
    void streak(double x, double w, double al) {
      final path = Path()
        ..moveTo(x, 0)
        ..lineTo(x + w, 0)
        ..lineTo(x + w - s.height * .6, s.height)
        ..lineTo(x - s.height * .6, s.height)
        ..close();
      canvas.drawPath(path, Paint()..color = Colors.white.withValues(alpha: al));
    }

    streak(s.width * .18, s.width * .06, .10);
    streak(s.width * .27, s.width * .02, .08);
    streak(s.width * .72, s.width * .04, .07);
    if (sweep >= 0 && sweep <= 1) streak(-s.width * .2 + sweep * s.width * 1.5, s.width * .12, .22);
    canvas.restore();
    canvas.drawRRect(r, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.2..color = Colors.white.withValues(alpha: .45));
    // Griff links an der Tür
    final g = Rect.fromLTWH(s.width * .02, s.height * .35, s.width * .012 + 2, s.height * .3);
    canvas.drawRRect(RRect.fromRectAndRadius(g, const Radius.circular(3)), Paint()..color = const Color(0xFFD8D8E0));
  }

  @override
  bool shouldRepaint(_CabinetGlass o) => o.a != a || o.sweep != sweep;
}

/// Rahmen der Vitrine (schwarz-metallisch, Zierkante in Kategorie-Farbe, kleine Füße)
class _CabinetFrame extends CustomPainter {
  final Color c;
  _CabinetFrame(this.c);
  @override
  void paint(Canvas canvas, Size s) {
    final r = RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(s.height * .08));
    canvas.drawRRect(r.deflate(2), Paint()..style = PaintingStyle.stroke..strokeWidth = 4..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF6A6A78), Color(0xFF1A1A22), Color(0xFF55556A)]).createShader(Offset.zero & s));
    canvas.drawRRect(r.deflate(4.5), Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = c.withValues(alpha: .7));
    final fp = Paint()..color = const Color(0xFF2A2A34);
    canvas.drawRect(Rect.fromLTWH(s.width * .08, s.height - 1, s.width * .06, 4), fp);
    canvas.drawRect(Rect.fromLTWH(s.width * .86, s.height - 1, s.width * .06, 4), fp);
  }

  @override
  bool shouldRepaint(_CabinetFrame o) => false;
}

/// Kartenrücken: dunkelblau, goldener Innenrahmen, Raute mit Kreis, leichter Schimmer
/// verschiebt einen Verlauf stufenlos (mit TileMode.mirror endlos ohne Sprung)
class _GradSlide extends GradientTransform {
  final double f;
  const _GradSlide(this.f);
  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) => Matrix4.translationValues(bounds.width * f, bounds.height * f, 0);
}

class _CardBack extends CustomPainter {
  final double t;
  _CardBack(this.t);
  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    c.drawRect(r, Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF2A2F6E), Color(0xFF15183A), Color(0xFF3A2466)]).createShader(r));
    final g = Paint()..style = PaintingStyle.stroke..strokeWidth = 1.2..color = const Color(0xCCE8C766);
    c.drawRRect(RRect.fromRectAndRadius(r.deflate(s.width * .1), Radius.circular(s.width * .05)), g);
    final cx = s.width / 2, cy = s.height / 2;
    c.drawPath(Path()..moveTo(cx, cy - s.height * .28)..lineTo(cx + s.width * .26, cy)..lineTo(cx, cy + s.height * .28)..lineTo(cx - s.width * .26, cy)..close(), g);
    c.drawCircle(Offset(cx, cy), s.width * .16, g);
    final sw = (t * .3) % 1.6 - .3;
    c.drawRect(r, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.transparent, Colors.white.withValues(alpha: .18), Colors.transparent], stops: [(sw - .15).clamp(0.0, 1.0), sw.clamp(0.0, 1.0), (sw + .15).clamp(0.0, 1.0)]).createShader(r));
  }

  @override
  bool shouldRepaint(_CardBack o) => o.t != t;
}

/// Messer: Klappmesser liegt schräg (Perspektive), Klinge schwingt auf und rastet ein, das Messer
/// richtet sich zur Kamera auf, dann brennt ein Laser NEXUS mit Funken und Rauch in die Klinge.
class _KnifeLogo extends CustomPainter {
  final double t, h;
  _KnifeLogo(this.t, this.h);

  @override
  void paint(Canvas c, Size s) {
    final cy = s.height / 2 + h * .02;
    final px = h * 1.32; // Drehpunkt
    final inT = Curves.easeOutCubic.transform((t / .4).clamp(0.0, 1.0));
    final open = Curves.easeOutBack.transform(((t - .35) / .55).clamp(0.0, 1.0));
    final rise = Curves.easeInOutCubic.transform(((t - .8) / .5).clamp(0.0, 1.0));
    final ang = -math.pi * .985 * (1 - open); // schwingt über oben auf
    // Perspektive: Messer liegt erst flach (stark gestaucht), richtet sich dann auf
    final tilt = (1 - rise) * 1.15;
    final m = Matrix4.identity()
      ..setEntry(3, 2, .0018)
      ..translate(s.width * .35, cy)
      ..rotateX(tilt)
      ..rotateZ((1 - rise) * -.12)
      ..translate(-s.width * .35, -cy);
    c.save();
    c.translate(-h * .8 * (1 - inT), 0);
    c.transform(m.storage);
    final behind = ang < -math.pi / 2;
    if (behind) _blade(c, px, cy, ang);
    _handle(c, px, cy);
    if (!behind) _blade(c, px, cy, ang);
    _pivot(c, px, cy);
    // Einrast-Blitz
    final k = t - .9;
    if (k > 0 && k < .28) {
      final a = 1 - k / .28;
      c.drawCircle(Offset(px, cy), h * (.1 + k * .6), Paint()..color = Colors.white.withValues(alpha: a * .5)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    }
    c.restore();
  }

  Path _bladePath() => Path()
    ..moveTo(-h * .16, -h * .14)
    ..lineTo(h * .05, -h * .2) // Rücken
    ..lineTo(h * 1.9, -h * .2)
    ..lineTo(h * 2.35, -h * .14) // Swedge
    ..quadraticBezierTo(h * 2.72, -h * .07, h * 2.9, -h * .03) // Spitze
    ..quadraticBezierTo(h * 2.72, h * .2, h * 2.2, h * .24) // Bauch
    ..lineTo(h * .3, h * .24)
    ..quadraticBezierTo(h * .12, h * .24, h * .06, h * .16) // Fehlschärfe
    ..quadraticBezierTo(-h * .12, h * .16, -h * .16, h * .02)
    ..close();

  void _blade(Canvas c, double px, double cy, double ang) {
    c.save();
    c.translate(px, cy);
    c.rotate(ang);
    final path = _bladePath();
    final b = path.getBounds();
    c.drawPath(path.shift(const Offset(1.5, 2.5)), Paint()..color = Colors.black.withValues(alpha: .4)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5));
    // Grundstahl (Rücken dunkler)
    c.drawPath(path, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF8D939C), Color(0xFFC9CDD4), Color(0xFFE9ECF0)], stops: [0, .35, 1]).createShader(b));
    c.save();
    c.clipPath(path);
    // Flachschliff ab der Schliffkante
    final grind = Path()
      ..moveTo(h * .2, -h * .05)
      ..lineTo(h * 2.2, -h * .05)
      ..quadraticBezierTo(h * 2.6, -h * .05, h * 2.9, -h * .03)
      ..lineTo(h * 2.9, h * .3)
      ..lineTo(h * .2, h * .3)
      ..close();
    c.drawPath(grind, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFD5D9DF), Color(0xFFF6F7F9), Color(0xFFBFC4CB)], stops: [0, .6, 1]).createShader(b));
    c.drawLine(Offset(h * .2, -h * .05), Offset(h * 2.2, -h * .05), Paint()..color = const Color(0xFF7D838C)..strokeWidth = .7);
    // Satinierung (feine Längsstriche)
    final sat = Paint()..color = Colors.white.withValues(alpha: .07)..strokeWidth = .5;
    for (var y = b.top; y < b.bottom; y += 1.6) {
      c.drawLine(Offset(b.left, y), Offset(b.right, y), sat);
    }
    // Schneide (Mikrofase, hell)
    c.drawPath(Path()
      ..moveTo(h * .3, h * .235)
      ..lineTo(h * 2.2, h * .235)
      ..quadraticBezierTo(h * 2.72, h * .19, h * 2.9, -h * .03), Paint()..style = PaintingStyle.stroke..strokeWidth = 1.6..color = Colors.white.withValues(alpha: .9));
    if (ang > -.05) _engrave(c);
    // Glanz alle 6 s
    final g = t > 3.6 ? ((t - 3.6) % 6.0) / .9 : -1.0;
    if (g >= 0 && g <= 1) {
      final x = b.left + (b.width + h) * g - h * .5;
      c.drawRect(b, Paint()..shader = LinearGradient(colors: [Colors.white.withValues(alpha: 0), Colors.white.withValues(alpha: .75), Colors.white.withValues(alpha: 0)]).createShader(Rect.fromLTWH(x, b.top, h * .45, b.height)));
    }
    c.restore();
    c.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = .7..color = const Color(0xFF5E646D));
    // Jimping auf dem Rücken
    final jp = Paint()..color = const Color(0xFF5E646D)..strokeWidth = .8;
    for (var i = 0; i < 6; i++) {
      final x = h * (.12 + i * .06);
      c.drawLine(Offset(x, -h * .2), Offset(x, -h * .165), jp);
    }
    // Daumenpin
    final tp = Offset(h * .42, -h * .12);
    c.drawCircle(tp, h * .045, Paint()..shader = RadialGradient(colors: const [Color(0xFFFFFFFF), Color(0xFF6E747D)]).createShader(Rect.fromCircle(center: tp, radius: h * .045)));
    c.restore();
  }

  void _engrave(Canvas c) {
    final e = ((t - 1.35) / 1.7).clamp(0.0, 1.0);
    if (e <= 0) return;
    final st = TextStyle(fontSize: h * .3, fontWeight: FontWeight.w800, letterSpacing: h * .11, height: 1);
    final o0 = TextPainter(text: TextSpan(text: 'NEXUS', style: st), textDirection: TextDirection.ltr)..layout();
    final o = Offset(h * .78, h * .085 - o0.height / 2);
    final rect = Rect.fromLTWH(o.dx, o.dy, o0.width, o0.height);
    final hi = TextPainter(text: TextSpan(text: 'NEXUS', style: st.copyWith(color: Colors.white.withValues(alpha: .85))), textDirection: TextDirection.ltr)..layout();
    final dk = TextPainter(
        text: TextSpan(text: 'NEXUS', style: st.copyWith(foreground: Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF2A2E35), Color(0xFF50565F)]).createShader(rect))),
        textDirection: TextDirection.ltr)
      ..layout();
    final w = o0.width * e;
    c.save();
    c.clipRect(Rect.fromLTWH(o.dx - 3, o.dy - 4, w + 3, o0.height + 8));
    hi.paint(c, o + const Offset(.7, 1));
    dk.paint(c, o);
    // frisch graviert: glüht kurz nach (verblasst nach dem Ende)
    final glow = (1 - (t - 3.05) / .8).clamp(0.0, 1.0);
    if (glow > 0) c.drawRect(Rect.fromLTWH(o.dx + w - h * .25, o.dy, h * .25, o0.height), Paint()..shader = LinearGradient(colors: [Colors.transparent, Color.fromRGBO(255, 154, 60, .4 * glow)]).createShader(Rect.fromLTWH(o.dx + w - h * .25, o.dy, h * .25, o0.height))..blendMode = BlendMode.srcATop);
    c.restore();
    if (e < 1) {
      final tip = Offset(o.dx + w, o.dy + o0.height * (.25 + .5 * (math.sin(t * 38) + 1) / 2));
      // Laserstrahl von oben
      c.drawLine(Offset(tip.dx - h * .15, tip.dy - h * .9), tip, Paint()..color = const Color(0xAAFF4040)..strokeWidth = 1.4);
      c.drawLine(Offset(tip.dx - h * .15, tip.dy - h * .9), tip, Paint()..color = const Color(0x55FF6060)..strokeWidth = 4..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
      c.drawCircle(tip, h * .05, Paint()..color = const Color(0xFFFFE7A0)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
      c.drawCircle(tip, h * .018, Paint()..color = Colors.white);
      final r = math.Random((t * 30).floor());
      for (var i = 0; i < 7; i++) {
        final d = -math.pi / 2 + (r.nextDouble() - .5) * 2.6;
        final l = h * (.06 + r.nextDouble() * .16);
        c.drawLine(tip, tip + Offset(math.cos(d) * l, math.sin(d) * l), Paint()..color = (i.isEven ? const Color(0xFFFFC34D) : const Color(0xFFFFF2C0))..strokeWidth = 1..strokeCap = StrokeCap.round);
      }
    }
    // Rauchwölkchen steigen auf
    for (var i = 0; i < 6; i++) {
      final born = 1.35 + i * .28;
      final a = t - born;
      if (a < 0 || a > 1.4 || born > 1.35 + 1.7) continue;
      final x = o.dx + o0.width * ((born - 1.35) / 1.7) + a * h * .2;
      final y = o.dy - a * h * .5;
      c.drawCircle(Offset(x, y), h * (.05 + a * .09), Paint()..color = Colors.white.withValues(alpha: .18 * (1 - a / 1.4))..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    }
  }

  void _handle(Canvas c, double px, double cy) {
    // ergonomische Griffform (gewölbter Rücken, Fingermulde unten)
    final hp = Path()
      ..moveTo(px + h * .18, cy - h * .2)
      ..quadraticBezierTo(px - h * .6, cy - h * .3, px - h * 1.22, cy - h * .2)
      ..quadraticBezierTo(px - h * 1.34, cy - h * .02, px - h * 1.24, cy + h * .2)
      ..quadraticBezierTo(px - h * .9, cy + h * .3, px - h * .55, cy + h * .2)
      ..quadraticBezierTo(px - h * .3, cy + h * .14, px - h * .05, cy + h * .26)
      ..quadraticBezierTo(px + h * .2, cy + h * .22, px + h * .22, cy + h * .02)
      ..close();
    final b = hp.getBounds();
    c.drawPath(hp.shift(const Offset(1.5, 3)), Paint()..color = Colors.black.withValues(alpha: .45)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    // Stahl-Liner (Rand)
    c.drawPath(hp, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFD3D7DD), Color(0xFF70767F)]).createShader(b));
    // Griffschale: dunkles Holz, etwas kleiner
    final sc = hp.transform((Matrix4.identity()
          ..translate(b.center.dx - h * .06, b.center.dy)
          ..scale(.86, .78)
          ..translate(-b.center.dx, -b.center.dy))
        .storage);
    final sb = sc.getBounds();
    c.drawPath(sc, Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF7A4322), Color(0xFF3E1F0F), Color(0xFF6A3719), Color(0xFF2E170A)], stops: [0, .4, .7, 1]).createShader(sb));
    c.save();
    c.clipPath(sc);
    final grain = Paint()..color = const Color(0x2E000000)..strokeWidth = .9..style = PaintingStyle.stroke;
    final gl = Paint()..color = const Color(0x18FFD7A8)..strokeWidth = .7..style = PaintingStyle.stroke;
    for (var i = 0; i < 9; i++) {
      final y = sb.top + sb.height * (i / 8);
      c.drawPath(Path()..moveTo(sb.left, y)..cubicTo(sb.left + sb.width * .3, y + (i.isEven ? 4 : -3), sb.left + sb.width * .6, y - 3, sb.right, y + 2), i % 3 == 0 ? gl : grain);
    }
    // Lichtreflex oben
    c.drawRect(Rect.fromLTWH(sb.left, sb.top, sb.width, sb.height * .3), Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white.withValues(alpha: .2), Colors.transparent]).createShader(Rect.fromLTWH(sb.left, sb.top, sb.width, sb.height * .3)));
    c.restore();
    // Stahl-Bolster am Drehpunkt
    final bol = Path()
      ..moveTo(px - h * .2, cy - h * .225)
      ..quadraticBezierTo(px + h * .2, cy - h * .22, px + h * .22, cy + h * .02)
      ..quadraticBezierTo(px + h * .2, cy + h * .22, px - h * .05, cy + h * .26)
      ..quadraticBezierTo(px - h * .26, cy + h * .02, px - h * .2, cy - h * .225)
      ..close();
    c.drawPath(bol, Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFF2F4F7), Color(0xFF9CA2AB), Color(0xFF5E646D)]).createShader(bol.getBounds()));
    // Fangriemen-Loch & Schrauben
    c.drawCircle(Offset(px - h * 1.1, cy), h * .05, Paint()..color = const Color(0xFF15100C));
    c.drawCircle(Offset(px - h * 1.1, cy), h * .05, Paint()..style = PaintingStyle.stroke..strokeWidth = .8..color = const Color(0xFFBFC4CB));
    for (final x in [px - h * .8, px - h * .35]) {
      final o = Offset(x, cy - h * .01);
      c.drawCircle(o, h * .04, Paint()..shader = RadialGradient(colors: const [Color(0xFFF0F2F5), Color(0xFF6E747D)]).createShader(Rect.fromCircle(center: o, radius: h * .04)));
      c.drawLine(o - Offset(h * .022, 0), o + Offset(h * .022, 0), Paint()..color = const Color(0xFF4A4F57)..strokeWidth = .8);
    }
  }

  void _pivot(Canvas c, double px, double cy) {
    final o = Offset(px, cy);
    c.drawCircle(o, h * .085, Paint()..shader = RadialGradient(center: const Alignment(-.3, -.3), colors: const [Color(0xFFFFFFFF), Color(0xFF8E949D), Color(0xFF4E535B)]).createShader(Rect.fromCircle(center: o, radius: h * .085)));
    final tx = Paint()..color = const Color(0xFF3A3E45)..strokeWidth = 1.2..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final d = i * math.pi / 3;
      c.drawLine(o + Offset(math.cos(d), math.sin(d)) * h * .035, o - Offset(math.cos(d), math.sin(d)) * h * .035, tx);
    }
  }

  @override
  bool shouldRepaint(_KnifeLogo o) => o.t != t;
}

class _TopHalf extends CustomClipper<Rect> {
  @override
  Rect getClip(Size s) => Rect.fromLTWH(0, 0, s.width, s.height * .42);
  @override
  bool shouldReclip(covariant _TopHalf o) => false;
}


/// NEXUS aus Klötzchen (5×7 je Buchstabe): Erde unten, Gras obendrauf – fallen von oben und stapeln sich
class _PixelWord extends CustomPainter {
  _PixelWord(this.t);
  final double t;
  static const _f = <String, List<String>>{
    'N': ['10001', '11001', '10101', '10011', '10001', '10001', '10001'],
    'E': ['11111', '10000', '10000', '11110', '10000', '10000', '11111'],
    'X': ['10001', '10001', '01010', '00100', '01010', '10001', '10001'],
    'U': ['10001', '10001', '10001', '10001', '10001', '10001', '01110'],
    'S': ['01111', '10000', '10000', '01110', '00001', '00001', '11110'],
  };

  @override
  void paint(Canvas c, Size s) {
    final h = s.height / 1.05;
    final px = h * .118; // ein Klötzchen
    final cell = h * .62;
    const word = 'NEXUS';
    final base = s.height * .97; // Boden
    final rnd = math.Random(7);
    for (var i = 0; i < 5; i++) {
      final g = _f[word[i]]!;
      final x0 = h * .04 + i * cell + (cell - 5 * px) / 2;
      for (var r = 6; r >= 0; r--) {
        for (var q = 0; q < 5; q++) {
          if (g[r][q] != '1') continue;
          final row = 6 - r; // 0 = unterste Reihe
          // Klötzchen fallen von oben und stapeln sich: unten zuerst, Buchstaben leicht versetzt
          final t0 = .15 + row * .16 + i * .07 + rnd.nextDouble() * .06;
          final f = ((t - t0) / .35).clamp(0.0, 1.0);
          if (f <= 0) continue;
          final land = Curves.bounceOut.transform(f);
          final yT = base - (row + 1) * px;
          final y = yT - (1 - land) * h * 1.2;
          final rr = Rect.fromLTWH(x0 + q * px, y, px, px);
          // oben offen (kein Klötzchen darüber) = Gras-Klötzchen, sonst Erde
          final grass = r == 0 || g[r - 1][q] != '1';
          _block(c, rr, grass, i * 31 + r * 7 + q, t);
        }
      }
    }
    // Schwert steckt im E, Schild lehnt am S – erscheinen, wenn die Klötzchen liegen
    final sw = Curves.easeOutBack.transform(((t - 1.9) / .5).clamp(0.0, 1.0));
    if (sw > 0) {
      final topY = base - 7 * px;
      final ex = h * .04 + 1 * cell + (cell - 5 * px) / 2 + 2.5 * px;
      _sword(c, Offset(ex, topY + px * .6), px * .34, sw, t);
      final sx = h * .04 + 4 * cell + (cell - 5 * px) / 2 + 4.6 * px;
      _shield(c, Offset(sx, base - px * .2), px * .3, sw);
    }
    // kleine Funken, wenn die letzten Klötzchen gelandet sind, danach ab und zu Glitzern auf dem Gras
    if (t > 2.2) {
      for (var j = 0; j < 3; j++) {
        final ph = (t * .7 + j * .37) % 1.0;
        final n = (t * .7 + j * .37).floor();
        final li = (n * 3 + j) % 5;
        final sx = h * .04 + li * cell + (cell - 5 * px) / 2 + ((n * 7 + j * 3) % 5 + .5) * px;
        final sy = base - 7 * px - px * .2;
        final a = math.sin(ph * math.pi);
        final sp = Paint()..color = Colors.white.withValues(alpha: .85 * a);
        c.drawRect(Rect.fromCenter(center: Offset(sx, sy), width: px * .18, height: px * .9 * a), sp);
        c.drawRect(Rect.fromCenter(center: Offset(sx, sy), width: px * .9 * a, height: px * .18), sp);
      }
    }
  }

  /// Pixel-Schwert (steckt schräg mit der Spitze im Klötzchen), p = Pixelgröße
  void _sword(Canvas c, Offset tip, double p, double k, double t) {
    c.save();
    c.translate(tip.dx, tip.dy);
    c.rotate(-.18);
    c.scale(1, k);
    // Zeilen von oben (Knauf) nach unten (Spitze): 0 leer, 1 Kontur, 2 Klinge, 3 Griff, 4 Parierstange/Knauf, 5 Glanz
    const rows = ['0014100', '0013100', '0013100', '1444441', '0012500', '0012500', '0012500', '0012500', '0012500', '0012500', '0012500', '0012500', '0001100'];
    const cols = {1: Color(0xFF1E1E2A), 2: Color(0xFFC9D4E0), 3: Color(0xFF6A3FB5), 4: Color(0xFFE6B422), 5: Color(0xFFFFFFFF)};
    final hgt = rows.length * p;
    for (var r = 0; r < rows.length; r++) {
      for (var x = 0; x < 7; x++) {
        final v = int.parse(rows[r][x]);
        if (v == 0) continue;
        c.drawRect(Rect.fromLTWH((x - 3.5) * p, -hgt + r * p, p + .3, p + .3), Paint()..color = cols[v]!);
      }
    }
    // Glanz wandert die Klinge entlang
    final gy = -hgt + (4 + ((t * .6) % 1.0) * 8) * p;
    c.drawRect(Rect.fromLTWH(-1.5 * p, gy, p * 2, p * 1.2), Paint()..color = Colors.white.withValues(alpha: .45));
    c.restore();
  }

  /// Pixel-Schild, lehnt am letzten Buchstaben
  void _shield(Canvas c, Offset foot, double p, double k) {
    const rows = ['011111110', '122222221', '123343321', '123444321', '123343321', '122333221', '012232210', '001222100', '000121000', '000010000'];
    const cols = {1: Color(0xFF1B1F2E), 2: Color(0xFFB8C2CC), 3: Color(0xFF2F5FD0), 4: Color(0xFFE6B422)};
    c.save();
    c.translate(foot.dx, foot.dy);
    c.rotate(.2);
    c.scale(k);
    final hgt = rows.length * p;
    for (var r = 0; r < rows.length; r++) {
      for (var x = 0; x < 9; x++) {
        final v = int.parse(rows[r][x]);
        if (v == 0) continue;
        c.drawRect(Rect.fromLTWH((x - 4.5) * p, -hgt + r * p, p + .3, p + .3), Paint()..color = cols[v]!);
      }
    }
    c.restore();
  }

  /// ein Klötzchen: Erde (braun, mit Steinchen) oder Gras-Klötzchen (grüne Oberseite mit Fransen)
  void _block(Canvas c, Rect r, bool grass, int seed, double t) {
    final q = r.width / 8; // Pixel im Klötzchen (8×8)
    final rnd = math.Random(seed);
    const dirt = [Color(0xFF8B5A2B), Color(0xFF7A4B22), Color(0xFF9C6A3A), Color(0xFF6B4020)];
    const grassC = [Color(0xFF5DBB3F), Color(0xFF4FA534), Color(0xFF6CC94A), Color(0xFF468F2E)];
    for (var y = 0; y < 8; y++) {
      for (var x = 0; x < 8; x++) {
        final fr = grass && (y < 2 || (y == 2 && rnd.nextBool()) || (y == 3 && rnd.nextDouble() < .25));
        final pal = fr ? grassC : dirt;
        var col = pal[rnd.nextInt(pal.length)];
        if (!fr && rnd.nextDouble() < .06) col = const Color(0xFF9A9A9A); // Steinchen
        c.drawRect(Rect.fromLTWH(r.left + x * q, r.top + y * q, q + .4, q + .4), Paint()..color = col);
      }
    }
    // Kanten: oben hell, unten/rechts dunkel – wirkt wie ein 3D-Klötzchen
    c.drawRect(Rect.fromLTWH(r.left, r.top, r.width, q * .6), Paint()..color = Colors.white.withValues(alpha: .18));
    c.drawRect(Rect.fromLTWH(r.left, r.bottom - q * .6, r.width, q * .6), Paint()..color = Colors.black.withValues(alpha: .3));
    c.drawRect(Rect.fromLTWH(r.right - q * .6, r.top, q * .6, r.height), Paint()..color = Colors.black.withValues(alpha: .22));
    c.drawRect(r, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8
      ..color = Colors.black.withValues(alpha: .35));
  }

  @override
  bool shouldRepaint(covariant _PixelWord o) => true;
}


/// Hintergrund Games: schwebende Gras-Klötzchen, Erfolgs-Abzeichen, Münzen, Pixel-Herzen und Edelsteine
class GamesFx {
  final _r = math.Random(12);
  final List<Drifter> _p = [];
  final _clk = _Dt();
  double _w = 0;

  void paint(Canvas c, Size size, double sec, {bool still = false}) {
    final big = size.width > 700;
    final n = big ? 44 : 32;
    if (_p.length != n || _w != size.width) {
      _w = size.width;
      _p.clear();
      for (var i = 0; i < n; i++) {
        _p.add(Drifter()..spawn(_r, initial: true, up: true, kinds: 5, minS: 26, maxS: big ? 72 : 60));
      }
    }
    final t = still ? 0.0 : sec;
    final dt = still ? 0.0 : _clk(sec);
    _scene(c, size, t);
    for (final q in _p) {
      if (q.step(dt, t, true)) q.spawn(_r, initial: false, up: true, kinds: 5, minS: 26, maxS: big ? 72 : 60, avoid: q.k);
      final o = q.pos(size, t);
      final s = q.s;
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(q.angle(t) * .6);
      const a = .82;
      switch (q.k) {
        case 0:
          _grassCube(c, s, a);
        case 1:
          _badge(c, s * .9, a, t + q.ph);
        case 2:
          _coin(c, s * .55, a, t + q.ph);
        case 3:
          _heart(c, s / 80, a);
        default:
          _gem(c, s * .5, a, t + q.ph);
      }
      c.restore();
    }
  }

  /// Pixel-Nachthimmel mit funkelnden Sternen, ziehenden Pixel-Wolken und Klötzchen-Hügeln unten (Parallaxe)
  void _scene(Canvas c, Size size, double t) {
    final w = size.width, h = size.height;
    // Sterne (kleine Quadrate, funkeln)
    final sr = math.Random(3);
    for (var i = 0; i < (w > 700 ? 70 : 45); i++) {
      final x = sr.nextDouble() * w, y = sr.nextDouble() * h * .6;
      final tw = (math.sin(t * (1 + sr.nextDouble() * 2) + i) + 1) / 2;
      final sz = sr.nextBool() ? 2.0 : 3.0;
      c.drawRect(Rect.fromLTWH(x, y, sz, sz), Paint()..color = Colors.white.withValues(alpha: .15 + .55 * tw));
    }
    // Pixel-Wolken
    for (var i = 0; i < 4; i++) {
      final cw = 90.0 + i * 24, cy = h * (.12 + i * .13);
      final x = ((t * (6 + i * 3) + i * 260) % (w + cw * 2)) - cw;
      final px = 10.0;
      final cp = Paint()..color = Colors.white.withValues(alpha: .08 + i * .015);
      for (final r in [
        [2, 0, 4],
        [1, 1, 7],
        [0, 2, 9],
      ]) {
        c.drawRect(Rect.fromLTWH(x + r[0] * px, cy + r[1] * px, r[2] * px, px), cp);
      }
    }
    // Klötzchen-Hügel unten, zwei Ebenen, ziehen langsam vorbei
    void hills(double speed, double baseY, double amp, double bs, Color grass, Color dirt, int seed) {
      final off = (t * speed) % bs;
      final cols = (w / bs).ceil() + 2;
      final start = ((t * speed) / bs).floor();
      for (var i = 0; i < cols; i++) {
        final k = start + i;
        final hh = (math.sin(k * .45 + seed) * .5 + math.sin(k * .17 + seed * 2) * .5 + 1) / 2;
        final top = baseY - (hh * amp / bs).round() * bs;
        final x = i * bs - off;
        c.drawRect(Rect.fromLTWH(x, top + bs, bs + .5, h - top), Paint()..color = dirt);
        c.drawRect(Rect.fromLTWH(x, top, bs + .5, bs), Paint()..color = grass);
        c.drawRect(Rect.fromLTWH(x, top, bs + .5, bs * .25), Paint()..color = Colors.white.withValues(alpha: .08));
      }
    }

    hills(8, h * .86, h * .12, 18, const Color(0x552F7A2A), const Color(0x553B2410), 1);
    hills(18, h * .93, h * .08, 26, const Color(0x995DBB3F), const Color(0x99603A18), 5);
  }

  // Gras-Klötzchen schräg von oben (3 Seiten)
  void _grassCube(Canvas c, double s, double a) {
    final h = s / 2;
    final top = Path()..moveTo(0, -h)..lineTo(h, -h / 2)..lineTo(0, 0)..lineTo(-h, -h / 2)..close();
    final left = Path()..moveTo(-h, -h / 2)..lineTo(0, 0)..lineTo(0, h)..lineTo(-h, h / 2)..close();
    final right = Path()..moveTo(h, -h / 2)..lineTo(0, 0)..lineTo(0, h)..lineTo(h, h / 2)..close();
    c.drawPath(top, Paint()..color = const Color(0xFF5DBB3F).withValues(alpha: a));
    c.drawPath(left, Paint()..color = const Color(0xFF8B5A2B).withValues(alpha: a));
    c.drawPath(right, Paint()..color = const Color(0xFF6B4020).withValues(alpha: a));
    // Grasrand an den Seiten + Pixel-Tupfen
    c.drawPath(Path()..moveTo(-h, -h / 2)..lineTo(0, 0)..lineTo(0, h * .22)..lineTo(-h, -h / 2 + h * .22)..close(), Paint()..color = const Color(0xFF4FA534).withValues(alpha: a));
    c.drawPath(Path()..moveTo(h, -h / 2)..lineTo(0, 0)..lineTo(0, h * .22)..lineTo(h, -h / 2 + h * .22)..close(), Paint()..color = const Color(0xFF468F2E).withValues(alpha: a));
    final d = Paint()..color = const Color(0xFF5A3618).withValues(alpha: a);
    for (final o in [Offset(-h * .6, h * .15), Offset(-h * .3, h * .5), Offset(h * .5, h * .25), Offset(h * .25, h * .6)]) {
      c.drawRect(Rect.fromCenter(center: o, width: h * .14, height: h * .14), d);
    }
  }

  // Erfolgs-Abzeichen: Medaille mit Band und Stern
  void _badge(Canvas c, double s, double a, double t) {
    final r = s / 2;
    c.drawPath(Path()..moveTo(-r * .5, -r * .2)..lineTo(-r * .85, r * 1.5)..lineTo(-r * .45, r * 1.25)..lineTo(-r * .2, r * 1.6)..lineTo(0, r * .2)..close(), Paint()..color = const Color(0xFFD83A4A).withValues(alpha: a));
    c.drawPath(Path()..moveTo(r * .5, -r * .2)..lineTo(r * .85, r * 1.5)..lineTo(r * .45, r * 1.25)..lineTo(r * .2, r * 1.6)..lineTo(0, r * .2)..close(), Paint()..color = const Color(0xFF3A6FD8).withValues(alpha: a));
    c.drawCircle(Offset.zero, r, Paint()..shader = ui.Gradient.radial(Offset(-r * .3, -r * .3), r * 1.4, [const Color(0xFFFFF1A0).withValues(alpha: a), const Color(0xFFE0A21A).withValues(alpha: a)]));
    c.drawCircle(Offset.zero, r * .78, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * .1
      ..color = const Color(0xFFB07810).withValues(alpha: a));
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final ang = -math.pi / 2 + i * math.pi / 5;
      final rr = i.isEven ? r * .55 : r * .24;
      final pt = Offset(math.cos(ang) * rr, math.sin(ang) * rr);
      i == 0 ? star.moveTo(pt.dx, pt.dy) : star.lineTo(pt.dx, pt.dy);
    }
    c.drawPath(star..close(), Paint()..color = Colors.white.withValues(alpha: a * (.75 + .25 * math.sin(t * 3))));
  }

  // sich drehende Münze
  void _coin(Canvas c, double s, double a, double t) {
    final w = (math.cos(t * 2.5)).abs() * s + s * .12;
    final r = Rect.fromCenter(center: Offset.zero, width: w, height: s * 1.2);
    c.drawOval(r.inflate(s * .08), Paint()..color = const Color(0xFF8A5A08).withValues(alpha: a));
    c.drawOval(r, Paint()..color = const Color(0xFFFFD640).withValues(alpha: a));
    c.drawRect(Rect.fromCenter(center: Offset.zero, width: w * .2, height: s * .6), Paint()..color = const Color(0xFFFFF4B0).withValues(alpha: a));
  }

  // Pixel-Herz (Leben)
  void _heart(Canvas c, double p, double a) {
    const rows = ['0110110', '1221221', '1222221', '1222221', '0122210', '0012100', '0001000'];
    for (var y = 0; y < 7; y++) {
      for (var x = 0; x < 7; x++) {
        final v = rows[y][x];
        if (v == '0') continue;
        c.drawRect(Rect.fromLTWH((x - 3.5) * p * 10, (y - 3.5) * p * 10, p * 10 + .4, p * 10 + .4), Paint()..color = (v == '1' ? const Color(0xFF3A0A10) : const Color(0xFFE8304A)).withValues(alpha: a));
      }
    }
    c.drawRect(Rect.fromLTWH(-2.5 * p * 10, -2.5 * p * 10, p * 10, p * 10), Paint()..color = Colors.white.withValues(alpha: a * .8));
  }

  // funkelnder Edelstein
  void _gem(Canvas c, double s, double a, double t) {
    final path = Path()..moveTo(0, -s)..lineTo(s * .8, -s * .2)..lineTo(0, s)..lineTo(-s * .8, -s * .2)..close();
    c.drawPath(path, Paint()..shader = ui.Gradient.linear(Offset(-s, -s), Offset(s, s), [const Color(0xFF7CF6FF).withValues(alpha: a), const Color(0xFF2A7BE0).withValues(alpha: a), const Color(0xFF7A3FE0).withValues(alpha: a)]));
    c.drawPath(Path()..moveTo(-s * .8, -s * .2)..lineTo(s * .8, -s * .2), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: a * .6));
    final tw = (math.sin(t * 2.2) + 1) / 2;
    final sp = Paint()..color = Colors.white.withValues(alpha: a * tw);
    c.drawRect(Rect.fromCenter(center: Offset(s * .3, -s * .5), width: 1.6, height: s * .5 * tw), sp);
    c.drawRect(Rect.fromCenter(center: Offset(s * .3, -s * .5), width: s * .5 * tw, height: 1.6), sp);
  }
}
