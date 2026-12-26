import 'dart:math' as math;

import 'package:flutter/material.dart';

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

  static const _gTimes = [0.5, 1.2, 2.0, 3.0, 4.0, 5.0, 6.5];

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed && pick == null && !widget.preview) widget.onDone();
    });
    _c.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_pre) return;
    _pre = true;
    final pad = MediaQuery.sizeOf(context).width >= 600;
    final d = pad ? 'pad' : 'phone';
    if (widget.style == 'garden') {
      for (var i = 0; i < _gTimes.length; i++) {
        precacheImage(AssetImage('assets/splash/${d}_garden_${look.seasonNow}_$i.jpg'), context);
      }
    } else {
      precacheImage(AssetImage('assets/splash/${d}_${widget.style}.jpg'), context);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double get sec => _c.value * total;

  String get season {
    final p = pick ?? look.season;
    return p == 'auto' ? NxLook.autoSeason() : p;
  }

  void _swipe(int d) {
    if (widget.style != 'garden') return;
    final cur = seasons.indexOf(pick ?? look.season);
    setState(() => pick = seasons[(cur + d + seasons.length) % seasons.length]);
    final pad = MediaQuery.sizeOf(context).width >= 600;
    for (var i = 0; i < _gTimes.length; i++) {
      precacheImage(AssetImage('assets/splash/${pad ? 'pad' : 'phone'}_garden_${season}_$i.jpg'), context);
    }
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
    final ring = (sec / 3.3).clamp(0.0, 1.0);
    final show = _in(3.3, 1.2);
    return Stack(fit: StackFit.expand, children: [
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(center: Alignment(0, -.28), radius: 1.1, colors: [Color(0xFF10193A), Color(0xFF0A1024), Color(0xFF04060F)], stops: [0, .45, 1]),
        ),
      ),
      if (show > 0) Opacity(opacity: show, child: Transform.scale(scale: .94 + .06 * show, child: Image.asset('assets/splash/${d}_nexus.jpg', fit: BoxFit.cover))),
      if (ring < 1) CustomPaint(painter: _Ring(ring, sec)),
      Align(
        alignment: const Alignment(0, .62),
        child: _texts(at: 5.0, sub: const Color(0xFFD99467), welcome: const Color(0xFF8FB3EE)),
      ),
    ]);
  }

  /* ---------- Blätter (klassisch) ---------- */
  Widget _leaf(String d) {
    final t = sec;
    return Stack(fit: StackFit.expand, children: [
      const ColoredBox(color: Color(0xFF07130D)),
      Opacity(
        opacity: _in(0, .7),
        child: Transform.scale(scale: 1.02 + .02 * math.sin(t * 1.4), child: Image.asset('assets/splash/${d}_leaf.jpg', fit: BoxFit.cover)),
      ),
      Align(alignment: const Alignment(0, -.12), child: _texts(at: .2, sub: const Color(0xFF9FD8B4), welcome: const Color(0xFF9FD8B4), sprout: true)),
    ]);
  }

  /* ---------- Pflanzen: Licht geht an, Pflanzen wachsen (Jahreszeit wählbar) ---------- */
  Widget _garden(String d) {
    final t = sec;
    var i = 0;
    while (i < _gTimes.length - 1 && t >= _gTimes[i + 1]) {
      i++;
    }
    final next = math.min(i + 1, _gTimes.length - 1);
    final frac = next == i ? 0.0 : ((t - _gTimes[i]) / (_gTimes[next] - _gTimes[i])).clamp(0.0, 1.0);
    final s = season;
    final shown = seasonNames[pick ?? look.season] ?? '';
    final label = (pick ?? look.season) == 'auto' ? '$shown · ${seasonNames[NxLook.autoSeason()]}' : shown;
    return Stack(fit: StackFit.expand, children: [
      const ColoredBox(color: Colors.black),
      Image.asset('assets/splash/${d}_garden_${s}_$i.jpg', fit: BoxFit.cover, gaplessPlayback: true),
      if (frac > 0) Opacity(opacity: frac, child: Image.asset('assets/splash/${d}_garden_${s}_$next.jpg', fit: BoxFit.cover, gaplessPlayback: true)),
      Align(alignment: const Alignment(0, -.42), child: _texts(at: 3.4, sub: Colors.white70, welcome: Colors.white70)),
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

/// Lichtring aus vielen Punkten, der sich dreht und zu einem Punkt zusammenzieht
class _Ring extends CustomPainter {
  _Ring(this.p, this.sec);
  final double p;
  final double sec;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * .36);
    final ease = Curves.easeInCubic.transform(p);
    final r = size.width * .42 * (1 - ease) + 4;
    final rnd = math.Random(7);
    final glow = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    for (var i = 0; i < 150; i++) {
      final a0 = rnd.nextDouble() * 2 * math.pi, j = (rnd.nextDouble() - .5) * 22, sp = .6 + rnd.nextDouble();
      final ang = a0 + sec * sp * 1.2;
      final rr = r + j * (1 - ease);
      final o = Offset(c.dx + math.cos(ang) * rr, c.dy + math.sin(ang) * rr * .92);
      final col = i % 5 == 0 ? const Color(0xFFFFB27A) : const Color(0xFFBFD8FF);
      final al = .4 + .6 * (.5 + .5 * math.sin(sec * 5 + i));
      glow.color = col.withValues(alpha: .35 * al);
      canvas.drawCircle(o, 4, glow);
      canvas.drawCircle(o, 1.3, Paint()..color = col.withValues(alpha: al));
    }
    if (p > .85) {
      final f = ((p - .85) / .15).clamp(0.0, 1.0);
      canvas.drawCircle(c, 6 + 14 * f, Paint()
        ..color = Colors.white.withValues(alpha: .9 * f)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
      canvas.drawCircle(c, 5, Paint()..color = Colors.white.withValues(alpha: f));
    }
  }

  @override
  bool shouldRepaint(covariant _Ring old) => old.p != p || old.sec != sec;
}
