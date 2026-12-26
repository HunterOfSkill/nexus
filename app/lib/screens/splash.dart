import 'dart:async';

import 'package:flutter/material.dart';

import '../nx_garden.dart';
import '../nx_fx.dart';
import '../nx_ui.dart';
import 'home.dart';

/// Start der App: erst der Startbildschirm (wie auf der Webseite), darunter schon die Startseite
class NxStart extends StatefulWidget {
  const NxStart({super.key});
  @override
  State<NxStart> createState() => _NxStartState();
}

class _NxStartState extends State<NxStart> {
  bool fading = false;
  bool gone = false;

  void _bye() {
    if (fading) return;
    setState(() => fading = true);
    splashDone.value = true;
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => gone = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      const Home(),
      if (!gone)
        AnimatedOpacity(
          opacity: fading ? 0 : 1,
          duration: const Duration(milliseconds: 650),
          child: IgnorePointer(ignoring: fading, child: Material(type: MaterialType.transparency, child: NxSplash(style: look.splash, onDone: _bye))),
        ),
    ]);
  }
}

const seasons = ['auto', 'spring', 'summer', 'autumn', 'winter'];
const seasonNames = {'auto': 'Automatisch', 'spring': 'Frühling', 'summer': 'Sommer', 'autumn': 'Herbst', 'winter': 'Winter'};

/// Die drei Startbildschirme: „nexus“ (Nexus-Netz), „leaf“ (Blätter), „garden“ (Pflanzen, Licht & Wachstum)
class NxSplash extends StatefulWidget {
  const NxSplash({super.key, required this.style, required this.onDone, this.preview = false});
  final String style;
  final VoidCallback onDone;
  final bool preview;
  @override
  State<NxSplash> createState() => _NxSplashState();
}

class _NxSplashState extends State<NxSplash> with SingleTickerProviderStateMixin {
  late final double total = widget.style == 'nexus' ? 13 : (widget.style == 'garden' ? 11 : 4.2);
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: (total * 1000).round()));
  String? pick; // gerade gewählte Jahreszeit (Garten)
  bool _pre = false;


  @override
  void initState() {
    super.initState();
    // läuft weiter, bis getippt wird (Vögel, Licht und Pflanzen bewegen sich weiter); nach der Zeit automatisch weiter
    _sw.start();
    _c.repeat();
    _auto = Timer(Duration(milliseconds: (total * 1000).round()), () {
      if (mounted && pick == null && !widget.preview) widget.onDone();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_pre) return;
    _pre = true;
  }

  @override
  void dispose() {
    _auto?.cancel();
    _c.dispose();
    super.dispose();
  }

  final Stopwatch _sw = Stopwatch();
  Timer? _auto;
  double get sec => _sw.elapsedMicroseconds / 1e6;

  String get season {
    final p = pick ?? look.season;
    return p == 'auto' ? NxLook.autoSeason() : p;
  }

  void _swipe(int d) {
    if (widget.style != 'garden') return;
    final cur = seasons.indexOf(pick ?? look.season);
    setState(() => pick = seasons[(cur + d + seasons.length) % seasons.length]);
  }

  void _tap() {
    final p = pick;
    if (p != null) look.setSeason(p);
    widget.onDone();
  }

  double _in(double start, [double len = .8]) => ((sec - start) / len).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.sizeOf(context).width >= 600;
    final d = pad ? 'pad' : 'phone';
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _tap,
      onHorizontalDragEnd: (e) {
        final v = e.primaryVelocity ?? 0;
        if (v.abs() > 120) _swipe(v < 0 ? 1 : -1);
      },
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          switch (widget.style) {
            case 'garden':
              return _garden(d);
            case 'leaf':
              return _leaf(d);
            default:
              return _nexus(d);
          }
        },
      ),
    );
  }

  /* ---------- Schrift (bei allen gleich, Farben je Stil) ---------- */
  Widget _texts({required double at, required Color sub, required Color welcome, bool sprout = false}) {
    Widget f(double st, Widget w) => Opacity(opacity: _in(at + st), child: Transform.translate(offset: Offset(0, 8 * (1 - _in(at + st))), child: w));
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (sprout) f(0, Icon(Icons.spa_outlined, color: sub, size: 34)),
      if (sprout) const SizedBox(height: 14),
      f(0, const Text('NEXUS', style: TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w600, letterSpacing: 10, decoration: TextDecoration.none))),
      const SizedBox(height: 6),
      f(.3, Text("THE COLLECTOR'S APP", style: TextStyle(color: sub, fontSize: 11, letterSpacing: 3.5, fontWeight: FontWeight.w500, decoration: TextDecoration.none))),
      const SizedBox(height: 18),
      f(.5, Container(width: 46, height: 1, color: sub.withValues(alpha: .6))),
      const SizedBox(height: 18),
      f(.9, Text('WELCOME BACK', style: TextStyle(color: welcome, fontSize: 11, letterSpacing: 4.5, decoration: TextDecoration.none))),
      const SizedBox(height: 6),
      f(1.2, const Text('to your world', style: TextStyle(color: Color(0xFFE6F2EC), fontSize: 32, fontWeight: FontWeight.w300, decoration: TextDecoration.none))),
      const SizedBox(height: 26),
      f(2.0, Text('TIPPEN ZUM STARTEN', style: TextStyle(color: Colors.white.withValues(alpha: .5), fontSize: 10, letterSpacing: 3, decoration: TextDecoration.none))),
    ]);
  }

  /* ---------- Nexus-Netz: Lichtring zieht sich zusammen, dann erscheint das N ---------- */
  Widget _nexus(String d) {
    return Stack(fit: StackFit.expand, children: [
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(center: Alignment(0, -.28), radius: 1.1, colors: [Color(0xFF10193A), Color(0xFF0A1024), Color(0xFF04060F)], stops: [0, .45, 1]),
        ),
      ),
      CustomPaint(painter: NxNetPainter(sec)),
      Align(
        alignment: const Alignment(0, .62),
        child: _texts(at: 5.3, sub: const Color(0xFFD99467), welcome: const Color(0xFF8FB3EE)),
      ),
    ]);
  }

  /* ---------- Blätter (klassisch) ---------- */
  Widget _leaf(String d) {
    final t = sec;
    return Stack(fit: StackFit.expand, children: [
      const DecoratedBox(decoration: BoxDecoration(gradient: RadialGradient(center: Alignment(0, -.08), radius: .9, colors: [Color(0xFF1C4A37), Color(0xFF10301F), Color(0xFF071612), Color(0xFF020605)], stops: [0, .34, .66, 1]))),
      CustomPaint(painter: LeafPlantPainter(t)),
      const DecoratedBox(decoration: BoxDecoration(gradient: RadialGradient(radius: .9, colors: [Color(0x00000000), Color(0x00000000), Color(0x8C000000), Color(0xE0000000)], stops: [0, .36, .76, 1]))),
      Align(alignment: const Alignment(0, -.12), child: _texts(at: .2, sub: const Color(0xFF9FD8B4), welcome: const Color(0xFF9FD8B4), sprout: true)),
    ]);
  }

  /* ---------- Pflanzen: Licht geht an, Pflanzen wachsen (1:1 wie in der Web-App gezeichnet) ---------- */
  GardenScene? _scene, _prevScene;
  double _switchT = -9;
  Size? _sceneSize;

  GardenScene _sceneFor(Size sz) {
    final s = season;
    if (_scene == null || _scene!.season != s || _sceneSize != sz) {
      if (_scene != null && _scene!.season != s && _sceneSize == sz) {
        _prevScene = _scene;
        _switchT = sec;
      }
      _scene = GardenScene(s)..init(sz.width, sz.height, sz.height * .18 + 12 + 214);
      _sceneSize = sz;
    }
    return _scene!;
  }

  Widget _garden(String d) {
    final t = sec;
    final sz = MediaQuery.sizeOf(context);
    final sc = _sceneFor(sz);
    final pa = _prevScene != null && t - _switchT < .5 ? 1 - (t - _switchT) / .5 : 0.0;
    final shown = seasonNames[pick ?? look.season] ?? '';
    final label = (pick ?? look.season) == 'auto' ? '$shown · ${seasonNames[NxLook.autoSeason()]}' : shown;
    return Stack(fit: StackFit.expand, children: [
      const ColoredBox(color: Color(0xFF020705)),
      CustomPaint(painter: GardenPainter(scene: sc, t: t, prev: pa > 0 ? _prevScene : null, prevA: pa)),
      Positioned(left: 0, right: 0, top: sz.height * .18 + 12, child: _texts(at: 3.0, sub: const Color(0xCCE8F4DE), welcome: const Color(0xFFC4EAD0))),
      Positioned(
        left: 0,
        right: 0,
        bottom: 24 + MediaQuery.paddingOf(context).bottom,
        child: Opacity(
          opacity: _in(4.5),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              GestureDetector(onTap: () => _swipe(-1), child: const Padding(padding: EdgeInsets.all(10), child: Text('‹', style: TextStyle(color: Colors.white70, fontSize: 26, decoration: TextDecoration.none)))),
              Text(label, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600, decoration: TextDecoration.none)),
              GestureDetector(onTap: () => _swipe(1), child: const Padding(padding: EdgeInsets.all(10), child: Text('›', style: TextStyle(color: Colors.white70, fontSize: 26, decoration: TextDecoration.none)))),
            ]),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (final x in seasons)
                Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(shape: BoxShape.circle, color: x == (pick ?? look.season) ? Colors.white : Colors.white30),
                ),
            ]),
            const SizedBox(height: 6),
            Text(pick == null ? 'WISCHEN FÜR JAHRESZEIT' : 'TIPPEN ZUM ÜBERNEHMEN', style: const TextStyle(color: Colors.white54, fontSize: 10, letterSpacing: 2.5, decoration: TextDecoration.none)),
          ]),
        ),
      ),
    ]);
  }
}
