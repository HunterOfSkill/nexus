import 'dart:math' as math;
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Animationen 1:1 aus der Webseite übernommen (dort als Canvas gezeichnet).

double _cl(double x) => x < 0 ? 0 : (x > 1 ? 1 : x);
double _ez(double x) {
  x = _cl(x);
  return x * x * (3 - 2 * x);
}

/// Weiches Leuchten (wie glow() auf der Webseite)
void _glow(Canvas c, double x, double y, double r, int rr, int gg, int bb, double a, {bool add = true}) {
  if (r <= 0 || a <= 0) return;
  final p = Paint()
    ..blendMode = add ? BlendMode.plus : BlendMode.srcOver
    ..shader = ui.Gradient.radial(Offset(x, y), r, [Color.fromRGBO(rr, gg, bb, a.clamp(0.0, 1.0)), Color.fromRGBO(rr, gg, bb, 0)]);
  c.drawCircle(Offset(x, y), r, p);
}

/// Das geschwungene N aus dem Logo (Einheitskoordinaten −1…1), wie auf der Webseite
List<Path> nPieces(double cx, double cy, double s) {
  double x(double u) => cx + u * s;
  double y(double v) => cy + v * s;
  Path horn(double f) => Path()
    ..moveTo(x(-1 * f), y(-.95 * f))
    ..cubicTo(x(-.45 * f), y(-.88 * f), x(-.2 * f), y(-.5 * f), x(-.06 * f), y(-.10 * f))
    ..cubicTo(x(-.2 * f), y(-.30 * f), x(-.5 * f), y(-.57 * f), x(-.77 * f), y(-.57 * f))
    ..lineTo(x(-.77 * f), y(-.04 * f))
    ..lineTo(x(-1 * f), y(-.04 * f))
    ..close();
  Path bar(double f) => Path()
    ..moveTo(x(1 * f), y(-.95 * f))
    ..lineTo(x(1 * f), y(-.04 * f))
    ..lineTo(x(.77 * f), y(-.04 * f))
    ..lineTo(x(.77 * f), y(-.80 * f))
    ..close();
  return [horn(1), horn(-1), bar(1), bar(-1)];
}

/* ---------- Startbildschirm „Nexus-Netz“ (NX auf der Webseite) ---------- */

class _NxData {
  final p = <List<double>>[]; // a, r, s, z, h
  final b = <List<double>>[]; // x, y, r, v, p
  final sk = <List<double>>[]; // tx, ty, t, d
  _NxData() {
    var seed = 7;
    double rnd() {
      seed = (seed * 16807) % 2147483647;
      return (seed - 1) / 2147483646;
    }

    for (var i = 0; i < 150; i++) {
      p.add([rnd() * 6.2832, .84 + rnd() * .16, .7 + rnd() * .7, .9 + rnd() * 1.5, rnd()]);
    }
    for (var i = 0; i < 9; i++) {
      b.add([rnd(), rnd(), .05 + rnd() * .08, .015 + rnd() * .03, rnd() * 6.28]);
    }
    for (var i = 0; i < 46; i++) {
      final k = rnd(), f = rnd() < .5 ? 1.0 : -1.0;
      double px, py;
      if (k < .4) {
        px = .88 * f;
        py = -(.08 + rnd() * .85) * f;
      } else {
        final u = rnd(), m = 1 - u;
        px = (m * m * m * -1 + 3 * m * m * u * -.45 + 3 * m * u * u * -.2 + u * u * u * -.06) * f;
        py = (m * m * m * -.95 + 3 * m * m * u * -.88 + 3 * m * u * u * -.5 + u * u * u * -.10) * f;
      }
      sk.add([px, py, 3.25 + rnd() * .5, .7 + rnd() * .5]);
    }
  }
}

final _nx = _NxData();

class NxNetPainter extends CustomPainter {
  NxNetPainter(this.t);
  final double t;

  @override
  void paint(Canvas ctx, Size size) {
    final w = size.width, h = size.height, T = t;
    final cx = w / 2, cy = h * .36;
    final s = math.min(w * .31, h * .175), r = math.min(w * .47, h * .3);
    for (final b in _nx.b) {
      final x = ((b[0] + math.sin(T * b[3] + b[4]) * .06) % 1) * w;
      final y = ((b[1] + math.cos(T * b[3] * 1.3 + b[4]) * .05) % 1) * h;
      _glow(ctx, x, y, b[2] * math.min(w, h), 110, 150, 255, .07);
    }
    // Phase A: Ring dreht sich und fällt in die Mitte
    final u = _cl(T / 3.7), fi = _cl(T * 1.3);
    List<double> pp(List<double> p, double tt) {
      final uu = _cl(tt / 3.7), e = uu * uu * (3 - 2 * uu);
      final th = p[0] + p[2] * (1.4 * tt + 2.6 * uu * uu * uu);
      final rr = r * p[1] * (1 - e);
      return [cx + math.cos(th) * rr, cy + math.sin(th) * rr * .96];
    }

    if (u < 1) {
      for (final p in _nx.p) {
        final a = pp(p, T), b0 = pp(p, T - .06), al = fi * (1 - _cl((u - .9) / .1));
        final blue = p[4] < .72;
        final cr = blue ? 120 : 255, cg = blue ? 200 : 170, cb = blue ? 255 : 110;
        ctx.drawLine(Offset(b0[0], b0[1]), Offset(a[0], a[1]), Paint()
          ..blendMode = BlendMode.plus
          ..color = Color.fromRGBO(cr, cg, cb, (al * .45).clamp(0.0, 1.0))
          ..strokeWidth = p[3] * .8
          ..strokeCap = StrokeCap.round);
        _glow(ctx, a[0], a[1], p[3] * 4, cr, cg, cb, al * .55);
        ctx.drawCircle(Offset(a[0], a[1]), p[3] * .7, Paint()
          ..blendMode = BlendMode.plus
          ..color = Color.fromRGBO(255, 255, 255, al.clamp(0.0, 1.0)));
      }
    }
    // Kern-Leuchten und Welle
    final ca = _cl((T - 2.4) / 1.1) * (1 - _cl((T - 3.9) / .9));
    if (ca > 0) _glow(ctx, cx, cy, s * (.25 + .9 * _ez((T - 3.2) / .9)), 150, 215, 255, ca * .85);
    final sw = _cl((T - 3.6) / 1);
    if (sw > 0 && sw < 1) {
      ctx.drawCircle(Offset(cx, cy), s * 1.5 * _ez(sw), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..blendMode = BlendMode.plus
        ..color = Color.fromRGBO(150, 215, 255, .6 * (1 - sw)));
    }
    // Funken fliegen aus der Mitte auf die Linien des N
    for (final k in _nx.sk) {
      final q = _cl((T - k[2]) / k[3]);
      if (q > 0 && q < 1) {
        final e2 = _ez(q);
        _glow(ctx, cx + k[0] * s * e2, cy + k[1] * s * e2, 6, 255, 185, 130, .8 * (1 - q));
      }
    }
    // Phase B: das geschwungene N entsteht
    final pN = _ez((T - 3.7) / 1.5);
    if (pN > 0) {
      final sh = math.sin(T * .6) * .25 * s;
      final fill = Paint()
        ..shader = ui.Gradient.linear(Offset(cx - s + sh, cy - s), Offset(cx + s + sh, cy + s),
            const [Color(0xFFFFCFA5), Color(0xFFDD9061), Color(0xFFB36A42), Color(0xFFDD9061), Color(0xFF8D4D2C)], const [0, .28, .55, .8, 1]);
      final shadow = Paint()
        ..color = const Color.fromRGBO(255, 140, 70, .55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = const Color.fromRGBO(255, 232, 210, .55);
      ctx.save();
      ctx.clipPath(Path()..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: s * 1.75 * pN)));
      for (final pc in nPieces(cx, cy, s)) {
        ctx.drawPath(pc, shadow);
        ctx.drawPath(pc, fill);
        ctx.drawPath(pc, stroke);
      }
      ctx.restore();
    }
    // Phase C: verbundene Punkte (Kategorien) im N
    final hx = <Offset>[];
    for (var k = 0; k < 6; k++) {
      final ang = (-90 + 60 * k) * math.pi / 180;
      hx.add(Offset(cx + math.cos(ang) * .56 * s, cy + math.sin(ang) * .56 * s));
    }
    final nc = _ez((T - 5) / .6);
    Paint ln(int r0, int g0, int b0, double a, double wd) => Paint()
      ..blendMode = BlendMode.plus
      ..color = Color.fromRGBO(r0, g0, b0, a.clamp(0.0, 1.0))
      ..strokeWidth = wd
      ..strokeCap = StrokeCap.round;
    for (var k = 0; k < 6; k++) {
      final tk = 5.2 + k * .18, pk = _ez((T - tk) / .7);
      if (pk <= 0) continue;
      final nk = hx[(k + 1) % 6];
      ctx.drawLine(hx[k], Offset(hx[k].dx + (nk.dx - hx[k].dx) * pk, hx[k].dy + (nk.dy - hx[k].dy) * pk), ln(235, 160, 110, .75 * pk, 1.2));
      ctx.drawLine(Offset(cx, cy), Offset(cx + (hx[k].dx - cx) * pk, cy + (hx[k].dy - cy) * pk), ln(120, 205, 255, .7 * pk, 1.1));
      final sk = hx[(k + 2) % 6];
      ctx.drawLine(hx[k], Offset(hx[k].dx + (sk.dx - hx[k].dx) * pk, hx[k].dy + (sk.dy - hx[k].dy) * pk), ln(235, 160, 110, .28 * pk, .8));
      // Lichtpunkte fließen auf den Speichen von außen ins Zentrum
      if (T > 6.4) {
        final ph = (T * .5 + k * .16) % 1, iw = 1 - ph;
        _glow(ctx, cx + (hx[k].dx - cx) * iw, cy + (hx[k].dy - cy) * iw, 5, 170, 225, 255, .85 * math.sin(ph * math.pi));
      }
    }
    for (var k = 0; k < 6; k++) {
      final tn = 5.3 + k * .18, pn = _ez((T - tn) / .5);
      if (pn <= 0) continue;
      final pul = 1 + .18 * math.sin(T * 2.2 + k * 1.1);
      _glow(ctx, hx[k].dx, hx[k].dy, s * .17 * pn * pul, 70, 170, 255, .55 * pn);
      ctx.drawCircle(hx[k], s * .045 * pn * pul, Paint()
        ..blendMode = BlendMode.plus
        ..color = Color.fromRGBO(190, 235, 255, pn));
    }
    if (nc > 0) {
      final cp = 1 + .16 * math.sin(T * 2.2);
      _glow(ctx, cx, cy, s * .34 * nc * cp, 90, 190, 255, .75 * nc);
      ctx.drawCircle(Offset(cx, cy), s * .07 * nc * cp, Paint()
        ..blendMode = BlendMode.plus
        ..color = Color.fromRGBO(235, 248, 255, nc));
    }
  }

  @override
  bool shouldRepaint(covariant NxNetPainter old) => old.t != t;
}

/* ---------- Lebendiger Nexus-Hintergrund „Alle Kategorien“ (#nxbg auf der Webseite) ---------- */

class _Pt {
  double cx, cy, vx, vy, R, a, w, e, r, ph, sp;
  bool c;
  _Pt(this.cx, this.cy, this.vx, this.vy, this.R, this.a, this.w, this.e, this.r, this.c, this.ph, this.sp);
}

class _Nl {
  double x, y, s, vy, vx, sw, a, w, rot, al;
  _Nl(this.x, this.y, this.s, this.vy, this.vx, this.sw, this.a, this.w, this.rot, this.al);
}

class AlleNet {
  final _rnd = math.Random();
  final p = <_Pt>[];
  final nl = <_Nl>[];
  double W = 0, H = 0;
  double? last;

  double _r(double a, double b) => a + _rnd.nextDouble() * (b - a);

  void _spawn() {
    // mehr Lichtpunkte, die sich schneller bewegen, verbinden und wieder trennen
    final n = math.max(46, math.min(95, (W * H / 6500).round()));
    p.clear();
    for (var i = 0; i < n; i++) {
      final cu = _rnd.nextDouble() < .18;
      p.add(_Pt(_r(0, W), _r(0, H), _r(-.17, .17), _r(-.17, .17), _r(20, 80), _r(0, 6.28), (_rnd.nextDouble() < .5 ? -1 : 1) * _r(.4, 1.1), _r(.6, 1),
          cu ? _r(2.2, 3.2) : _r(1, 2), cu, _r(0, 6.28), _r(.5, 1.2)));
    }
    final m = math.max(7, math.min(11, (W * H / 60000).round()));
    const sz = [8.0, 11.0, 14.0, 18.0, 22.0, 27.0, 32.0, 38.0];
    nl.clear();
    for (var i = 0; i < m; i++) {
      final z = sz[(i * 3 + _rnd.nextInt(3)) % sz.length], dp = z / 38;
      nl.add(_Nl(_r(0, W), _r(0, H), z, -((9 + 16 * dp) / 60) * (_rnd.nextDouble() < .65 ? 1 : -.6), _r(-14, 14) / 60, _r(14, 34), _r(0, 6.28), _r(.25, .55), _r(-.18, .18), .28 + .3 * dp));
    }
  }

  /// t in Sekunden (fortlaufend)
  void paint(Canvas cx, Size size, double t) {
    if (p.isEmpty || (size.width - W).abs() > W * .2 || (size.height - H).abs() > H * .25) {
      W = size.width;
      H = size.height;
      _spawn();
    }
    W = size.width;
    H = size.height;
    final ms = t * 1000;
    var dt = last == null ? 0.0 : ms - last!;
    if (dt < 0 || dt > 50) dt = dt < 0 ? 0 : 50;
    last = ms;
    for (final q in p) {
      q.a += q.w * dt * .001;
      q.cx += q.vx * dt * .06;
      q.cy += q.vy * dt * .06;
      if (q.cx < -60) {
        q.cx = W + 60;
      } else if (q.cx > W + 60) {
        q.cx = -60;
      }
      if (q.cy < -60) {
        q.cy = H + 60;
      } else if (q.cy > H + 60) {
        q.cy = -60;
      }
    }
    for (final n in nl) {
      n.a += n.w * dt * .001;
      n.x += n.vx * dt * .06;
      n.y += n.vy * dt * .06;
      final mg = n.s + 20;
      if (n.y < -mg) {
        n.y = H + mg;
      } else if (n.y > H + mg) {
        n.y = -mg;
      }
      if (n.x < -mg) {
        n.x = W + mg;
      } else if (n.x > W + mg) {
        n.x = -mg;
      }
    }
    // Linien zwischen nahen Punkten
    final l = math.min(150.0, math.max(105.0, W * .3)), l2 = l * l;
    final xy = [for (final q in p) Offset(q.cx + math.cos(q.a) * q.R, q.cy + math.sin(q.a) * q.R * q.e)];
    final lp = Paint()..strokeWidth = .8;
    for (var i = 0; i < p.length; i++) {
      for (var j = i + 1; j < p.length; j++) {
        final d = xy[i] - xy[j];
        final d2 = d.dx * d.dx + d.dy * d.dy;
        if (d2 < l2) {
          final k = 1 - d2 / l2;
          lp.color = (p[i].c || p[j].c) ? Color.fromRGBO(255, 170, 100, k * .38) : Color.fromRGBO(130, 175, 255, k * .34);
          cx.drawLine(xy[i], xy[j], lp);
        }
      }
    }
    // Leuchtpunkte
    for (var i = 0; i < p.length; i++) {
      final a = p[i], o = xy[i];
      final tw = .65 + .35 * math.sin(ms * .001 * a.sp + a.ph), rr = a.r * (.85 + .3 * tw);
      final colors = a.c
          ? [Color.fromRGBO(255, 200, 150, .9 * tw), Color.fromRGBO(255, 140, 60, .45 * tw), const Color.fromRGBO(255, 120, 40, 0)]
          : [Color.fromRGBO(235, 244, 255, .95 * tw), Color.fromRGBO(120, 170, 255, .38 * tw), const Color.fromRGBO(80, 130, 255, 0)];
      cx.drawCircle(o, rr * 6, Paint()..shader = ui.Gradient.radial(o, rr * 6, colors, const [0, .25, 1]));
      cx.drawCircle(o, rr, Paint()..color = a.c ? const Color(0xFFFFE4C8) : Colors.white);
    }
    // schwebende geschwungene N
    for (final n in nl) {
      _drawN(cx, n.x + math.sin(n.a) * n.sw, n.y + math.cos(n.a * .8) * n.sw * .6, n.s, .4, n.al, n.rot + math.sin(n.a * .6) * .05);
    }
  }

  void _drawN(Canvas c, double x, double y, double sz, double pul, double al, double rot) {
    c.save();
    c.translate(x, y);
    c.rotate(rot);
    final pcs = nPieces(0, 0, sz);
    final glow = Paint()
      ..color = Color.fromRGBO(255, 140, 60, (.9 * al).clamp(0.0, 1.0))
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, (10 + 14 * pul) / 2);
    final fill = Paint()
      ..shader = ui.Gradient.linear(Offset(-sz, -sz), Offset(sz, sz),
          [Color.fromRGBO(255, 226, 190, al), Color.fromRGBO(245, 150, 80, al), Color.fromRGBO(190, 95, 40, al)], const [0, .5, 1]);
    final st = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .07 * sz
      ..strokeJoin = StrokeJoin.round
      ..color = Color.fromRGBO(255, 235, 215, (.8 * al).clamp(0.0, 1.0));
    for (final pc in pcs) {
      c.drawPath(pc, glow);
    }
    for (final pc in pcs) {
      c.drawPath(pc, fill);
    }
    for (final pc in pcs) {
      c.drawPath(pc, st);
    }
    c.restore();
  }
}

/* ---------- Filme (#reels, #kino und Popcorn auf der Webseite) ---------- */

class _Pop {
  double x, y, s, vx, vy, r, vr, wb;
  final List<List<double>> bl;
  final List<double> sp;
  _Pop(this.x, this.y, this.s, this.vx, this.vy, this.r, this.vr, this.bl, this.wb, this.sp);
}

class FilmFx {
  final _rnd = math.Random();
  final pops = <_Pop>[];
  double W = 0, H = 0;
  double? last;
  double acc = 0;

  _Pop _mk(bool any) {
    final bl = <List<double>>[];
    final n = 4 + _rnd.nextInt(3);
    for (var i = 0; i < n; i++) {
      final a = i / n * 6.283 + _rnd.nextDouble() * .6;
      bl.add([math.cos(a) * .42, math.sin(a) * .42, .42 + _rnd.nextDouble() * .2]);
    }
    bl.add([0, 0, .5]);
    final sp = .08 + _rnd.nextDouble() * .16, an = _rnd.nextDouble() * 6.283;
    return _Pop(_rnd.nextDouble() * W, any ? _rnd.nextDouble() * H : H + 30, 7 + _rnd.nextDouble() * 9, math.cos(an) * sp * .6, -(.05 + _rnd.nextDouble() * .14),
        _rnd.nextDouble() * 6.28, (_rnd.nextDouble() - .5) * .004, bl, _rnd.nextDouble() * 6.28, [_rnd.nextDouble() * .6 - .3, _rnd.nextDouble() * .6 - .3]);
  }

  void paint(Canvas c, Size size, double t) {
    W = size.width;
    H = size.height;
    final ms = t * 1000;
    var dt = last == null ? 16.0 : ms - last!;
    if (dt < 0) dt = 16;
    if (dt > 50) dt = 50;
    last = ms;
    acc += dt / 1000; // fortlaufende Zeit (ohne Sprung, wenn die Animation von vorn beginnt)
    t = acc;
    final vw = W / 100, vh = H / 100, vmax = math.max(W, H) / 100;

    // Filmstreifen an den Rändern laufen (10 frei · 14 hell · 10 frei, 34 px in 6 s)
    final off = (t / 6 % 1) * 34;
    final fp = Paint()..color = const Color.fromRGBO(255, 255, 255, .22);
    for (final side in [0, 1]) {
      final x = side == 0 ? 10.0 : W - 24;
      final o = side == 0 ? off : -off;
      for (var y = -34.0 + (o % 34); y < H; y += 34) {
        c.drawRect(Rect.fromLTWH(x, y + 10, 14, 14), fp);
      }
    }

    // schräges Filmband, läuft langsam (104 px in 40 s)
    c.save();
    c.translate(W / 2, H * .62 + 42);
    c.rotate(-14 * math.pi / 180);
    final bw = W * 1.4, x0 = -bw / 2;
    final layer = Paint()..color = const Color.fromRGBO(255, 255, 255, .32);
    c.saveLayer(Rect.fromLTWH(x0, -42, bw, 84), layer);
    c.drawRect(Rect.fromLTWH(x0, -42, bw, 84), Paint()..color = const Color(0xFF05030A));
    final shift = (t / 40 % 1) * 104;
    final perf = Paint()..color = const Color.fromRGBO(255, 255, 255, .5);
    for (var x = x0 - (shift % 26); x < x0 + bw; x += 26) {
      c.drawRect(Rect.fromLTWH(x + 8, -42 + 7, 10, 10), perf);
      c.drawRect(Rect.fromLTWH(x + 8, -42 + 67, 10, 10), perf);
    }
    final frame = Paint()..color = const Color.fromRGBO(141, 127, 208, .5);
    for (var x = x0 - shift; x < x0 + bw; x += 104) {
      c.drawRect(Rect.fromLTWH(x, -42 + 22, 96, 40), frame);
    }
    c.restore();
    c.restore();

    // zwei Kinostrahler unten links/rechts schwenken
    double osc(double period) => .5 - .5 * math.cos(t / period * math.pi); // hin und her (alternate)
    final beams = [
      [4 * vw, (14 + 20 * osc(11)) * math.pi / 180],
      [W - 4 * vw, (-12 - 24 * osc(13)) * math.pi / 180],
    ];
    final len = 130 * vh;
    for (final b in beams) {
      final ox = b[0], oy = H + 4 * vh, ang = b[1];
      c.save();
      c.translate(ox, oy);
      c.rotate(ang);
      for (final w in [
        [12.0, .16],
        [6.0, .3]
      ]) {
        final half = w[0] * math.pi / 180;
        final path = Path()
          ..moveTo(0, 0)
          ..lineTo(-math.tan(half) * len, -len)
          ..lineTo(math.tan(half) * len, -len)
          ..close();
        c.drawPath(path, Paint()
          ..blendMode = BlendMode.screen
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6)
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, -len), [Color.fromRGBO(255, 240, 205, w[1]), Color.fromRGBO(255, 240, 205, w[1]), const Color.fromRGBO(255, 240, 205, 0)], const [0, .35, 1]));
      }
      c.restore();
    }
    for (final x in [4 * vw, W - 4 * vw]) {
      final r = Rect.fromCenter(center: Offset(x, H + 1), width: 46, height: 30);
      c.drawOval(r.inflate(12), Paint()
        ..color = const Color.fromRGBO(255, 225, 160, .35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 11));
      c.drawOval(r, Paint()
        ..shader = ui.Gradient.radial(Offset(x, H + 1 - 6), 26, const [Color(0xFFFFF8E0), Color(0xFFFFD98A), Color(0xFF3A2C1A), Color(0xFF141018)], const [0, .26, .48, .72]));
    }
    // vmax nur für die Breite der Strahler auf großen Bildschirmen
    if (vmax < 0) return;

    // Popcorn schwebt langsam durch die Luft
    final n = math.max(9, math.min(20, (W * H / 45000).round()));
    while (pops.length < n) {
      pops.add(_mk(true));
    }
    if (pops.length > n) pops.removeRange(n, pops.length);
    for (var i = 0; i < pops.length; i++) {
      final q = pops[i];
      q.wb += dt * .0006;
      q.x += (q.vx + math.sin(q.wb) * .08) * dt * .06;
      q.y += q.vy * dt * .06;
      q.r += q.vr * dt;
      if (q.y < -30 || q.x < -40 || q.x > W + 40) {
        pops[i] = _mk(false);
        continue;
      }
      c.save();
      c.translate(q.x, q.y);
      c.rotate(q.r);
      c.scale(q.s, q.s);
      final sh = Paint()
        ..color = const Color.fromRGBO(255, 230, 170, .28)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3 / q.s);
      for (final b in q.bl) {
        c.drawCircle(Offset(b[0], b[1]), b[2], sh);
      }
      for (final b in q.bl) {
        c.drawCircle(Offset(b[0], b[1]), b[2], Paint()
          ..shader = ui.Gradient.radial(Offset(b[0] - b[2] * .3, b[1] - b[2] * .35), b[2] * 1.2, const [Color(0xCCFFFDF3), Color(0xCCFBEFC9), Color(0xCCE2C98A)], const [0, .65, 1]));
      }
      c.drawCircle(Offset(q.sp[0], q.sp[1]), .17, Paint()..color = const Color.fromRGBO(232, 170, 52, .7));
      c.restore();
    }
  }
}

/* ---------- Messer: Funken und Glut (#forge auf der Webseite, gleiche Werte) ---------- */

// x(vw), y(vh), dx, dy, Größe, Verzögerung(s), Farbe, Funkenregen beim Öffnen (1)
const _forgeSp = <List<num>>[
  [23.0,78.0,44.0,232.0,3.0,-33.6,0xff8a2c,0],
  [62.0,90.0,-77.0,199.0,4.0,-31.2,0xffd27a,0],
  [3.0,72.0,129.0,179.0,2.0,-32.0,0xffd27a,0],
  [31.0,54.0,-149.0,181.0,5.0,-24.8,0xff8a2c,0],
  [6.0,67.0,106.0,197.0,5.0,-26.0,0xfff1c4,0],
  [49.0,27.0,-91.0,92.0,2.0,-18.0,0xfff1c4,0],
  [72.0,68.0,35.0,194.0,2.0,-26.8,0xffd27a,0],
  [62.0,55.0,-132.0,120.0,2.0,-4.8,0xfff1c4,0],
  [62.0,96.0,28.0,121.0,3.0,-35.2,0xffd27a,0],
  [54.0,62.0,16.0,185.0,4.0,-12.8,0xff8a2c,0],
  [64.0,74.0,-34.0,76.0,2.0,-28.8,0xffd27a,0],
  [65.0,25.0,81.0,87.0,4.0,-22.8,0xffd27a,0],
  [42.0,96.0,148.0,98.0,2.0,-25.2,0xffd27a,0],
  [44.0,69.0,135.0,148.0,2.0,-6.4,0xfff1c4,0],
  [24.0,79.0,21.0,110.0,5.0,-27.2,0xfff1c4,0],
  [86.0,55.0,38.0,111.0,5.0,-35.2,0xfff1c4,0],
  [64.0,89.0,22.0,240.0,2.0,-6.4,0xffd27a,0],
  [10.0,81.0,38.0,193.0,2.0,-2.0,0xffb04a,0],
  [35.0,62.0,-153.0,177.0,2.0,-16.0,0xffd27a,0],
  [45.0,43.0,-93.0,192.0,2.0,-5.6,0xffb04a,0],
  [85.0,92.0,75.0,77.0,2.0,-32.0,0xffb04a,0],
  [49.0,79.0,78.0,218.0,3.0,-5.6,0xffb04a,0],
  [77.0,60.0,-99.0,72.0,3.0,-38.4,0xffd27a,0],
  [5.0,58.0,133.0,153.0,5.0,-33.6,0xffd27a,0],
  [76.0,78.0,-39.0,173.0,2.0,-6.4,0xffd27a,0],
  [52.0,37.0,-75.0,76.0,5.0,-31.2,0xff8a2c,0],
  [11.0,40.0,165.0,142.0,2.0,-21.2,0xffb04a,0],
  [43.0,75.0,82.0,126.0,4.0,-7.2,0xffd27a,0],
  [50.0,50.0,111.0,81.0,4.0,-31.2,0xfff1c4,0],
  [3.0,74.0,67.0,86.0,3.0,-33.6,0xffd27a,0],
  [31.0,57.0,139.0,150.0,5.0,-10.0,0xfff1c4,0],
  [21.0,64.0,-19.0,198.0,4.0,-38.4,0xff8a2c,0],
  [14.0,94.0,137.0,85.0,4.0,-38.8,0xffb04a,0],
  [41.0,62.0,149.0,204.0,4.0,-2.8,0xffd27a,0],
  [43.0,50.0,11.0,86.0,3.0,-4.0,0xff8a2c,0],
  [11.0,34.0,150.0,184.0,4.0,-27.2,0xfff1c4,0],
  [92.0,81.0,71.0,202.0,4.0,-35.2,0xff8a2c,0],
  [11.0,53.0,-158.0,82.0,5.0,-2.0,0xff8a2c,0],
  [37.0,76.0,48.0,186.0,2.0,-15.2,0xff8a2c,0],
  [64.0,54.0,153.0,237.0,2.0,-19.2,0xfff1c4,0],
  [64.0,72.0,139.0,125.0,3.0,-10.0,0xffb04a,0],
  [65.0,74.0,-14.0,227.0,3.0,-6.4,0xfff1c4,0],
  [27.0,64.0,30.0,107.0,2.0,-3.2,0xffd27a,0],
  [40.0,73.0,66.0,97.0,2.0,-8.0,0xff8a2c,0],
  [44.0,72.0,158.0,218.0,5.0,-10.4,0xffd27a,0],
  [5.0,66.0,93.0,135.0,2.0,-9.6,0xffd27a,0],
  [90.0,60.0,24.0,110.0,3.0,-16.0,0xff8a2c,0],
  [60.0,60.0,-81.0,240.0,3.0,-4.0,0xffb04a,0],
  [29.0,29.0,9.0,231.0,5.0,-0.8,0xffb04a,0],
  [66.0,30.0,33.0,225.0,3.0,-9.6,0xff8a2c,0],
  [2.0,94.0,-95.0,94.0,3.0,-18.0,0xffd27a,0],
  [2.0,72.0,-85.0,104.0,4.0,-21.2,0xff8a2c,0],
  [8.0,64.0,-74.0,176.0,3.0,-9.6,0xffd27a,0],
  [76.0,84.0,-161.0,238.0,4.0,-3.2,0xfff1c4,0],
  [97.0,49.0,-93.0,85.0,3.0,-18.8,0xff8a2c,0],
  [88.0,68.0,-92.0,139.0,2.0,-11.2,0xffb04a,0],
  [83.0,26.0,-134.0,87.0,2.0,-27.2,0xfff1c4,0],
  [26.0,71.0,-32.0,160.0,2.0,-1.2,0xffd27a,0],
  [65.0,60.0,164.0,172.0,2.0,-4.0,0xfff1c4,0],
  [47.0,93.0,-42.0,174.0,2.0,-29.2,0xffd27a,0],
  [69.0,79.0,-130.0,153.0,2.0,-20.0,0xffd27a,0],
  [95.0,70.0,140.0,206.0,5.0,-0.8,0xffd27a,0],
  [49.0,88.0,74.0,111.0,3.0,-36.0,0xfff1c4,0],
  [88.0,32.0,-59.0,235.0,4.0,-38.8,0xfff1c4,0],
  [51.0,51.0,67.0,163.0,2.0,-6.4,0xffb04a,0],
  [35.0,28.0,22.0,235.0,5.0,-7.2,0xffd27a,0],
  [70.0,89.0,41.0,122.0,2.0,-31.2,0xffb04a,0],
  [96.0,71.0,-128.0,131.0,3.0,-14.0,0xffd27a,0],
  [87.0,71.0,123.0,103.0,2.0,-38.4,0xff8a2c,0],
  [98.0,28.0,170.0,123.0,5.0,-8.8,0xfff1c4,0],
  [70.0,91.0,19.0,201.0,3.0,0.19,0xfff1c4,1],
  [86.0,79.0,144.0,234.0,3.0,0.9,0xff8a2c,1],
  [85.0,52.0,-41.0,117.0,3.0,0.27,0xff8a2c,1],
  [63.0,58.0,-150.0,207.0,3.0,0.04,0xffd27a,1],
  [45.0,81.0,-16.0,105.0,5.0,1.19,0xffd27a,1],
  [50.0,43.0,31.0,78.0,2.0,0.69,0xffb04a,1],
  [60.0,50.0,78.0,128.0,5.0,0.81,0xff8a2c,1],
  [5.0,72.0,-103.0,197.0,3.0,0.43,0xff8a2c,1],
  [74.0,82.0,136.0,88.0,3.0,0.45,0xfff1c4,1],
  [34.0,83.0,-107.0,120.0,4.0,1.07,0xffb04a,1],
  [11.0,64.0,-43.0,232.0,2.0,0.9,0xffd27a,1],
  [35.0,38.0,145.0,145.0,5.0,0.62,0xffd27a,1],
  [19.0,88.0,83.0,125.0,2.0,1.11,0xffb04a,1],
  [68.0,72.0,-166.0,119.0,2.0,0.07,0xffb04a,1],
  [91.0,77.0,-140.0,101.0,4.0,1.2,0xfff1c4,1],
  [31.0,81.0,79.0,198.0,4.0,0.52,0xffb04a,1],
  [4.0,71.0,-97.0,158.0,3.0,0.76,0xff8a2c,1],
  [60.0,90.0,130.0,127.0,3.0,0.02,0xffd27a,1],
  [84.0,83.0,-57.0,220.0,4.0,0.41,0xfff1c4,1],
  [21.0,46.0,-164.0,139.0,3.0,0.36,0xffb04a,1],
  [8.0,83.0,-75.0,121.0,2.0,0.75,0xfff1c4,1],
  [21.0,53.0,112.0,98.0,2.0,0.75,0xfff1c4,1],
  [17.0,40.0,-66.0,123.0,4.0,0.1,0xfff1c4,1],
  [33.0,53.0,136.0,215.0,2.0,0.24,0xffd27a,1],
  [75.0,91.0,169.0,72.0,3.0,1.15,0xffb04a,1],
  [89.0,70.0,43.0,78.0,4.0,0.06,0xff8a2c,1],
  [53.0,86.0,-77.0,79.0,5.0,0.93,0xfff1c4,1],
  [34.0,85.0,-36.0,205.0,2.0,0.41,0xffb04a,1],
  [86.0,87.0,165.0,137.0,3.0,0.06,0xffb04a,1],
  [38.0,36.0,79.0,153.0,2.0,0.37,0xffd27a,1],
  [51.0,39.0,-32.0,239.0,5.0,1.09,0xff8a2c,1],
  [8.0,72.0,47.0,201.0,5.0,0.75,0xfff1c4,1],
  [62.0,52.0,114.0,163.0,5.0,0.06,0xffd27a,1],
  [82.0,63.0,141.0,154.0,3.0,0.92,0xffd27a,1],
  [4.0,79.0,87.0,121.0,2.0,0.26,0xfff1c4,1],
  [23.0,68.0,-164.0,240.0,2.0,0.3,0xff8a2c,1],
  [47.0,92.0,22.0,118.0,3.0,0.83,0xffd27a,1],
  [63.0,43.0,-2.0,164.0,5.0,0.35,0xffd27a,1],
  [98.0,35.0,-141.0,132.0,5.0,0.39,0xffb04a,1],
  [50.0,46.0,32.0,77.0,5.0,1.1,0xffb04a,1],
  [29.0,54.0,-108.0,76.0,2.0,1.17,0xff8a2c,1],
  [65.0,90.0,-62.0,112.0,5.0,0.46,0xff8a2c,1],
  [39.0,41.0,95.0,168.0,2.0,0.86,0xffd27a,1],
  [98.0,36.0,-86.0,186.0,2.0,0.06,0xff8a2c,1],
  [83.0,66.0,-114.0,115.0,4.0,0.78,0xffb04a,1],
  [93.0,62.0,41.0,170.0,5.0,0.34,0xfff1c4,1],
  [2.0,77.0,-39.0,188.0,5.0,1.06,0xffb04a,1],
  [35.0,69.0,-101.0,205.0,3.0,0.25,0xffb04a,1],
  [22.0,36.0,-28.0,111.0,2.0,0.05,0xffb04a,1],
  [46.0,52.0,88.0,76.0,2.0,0.21,0xfff1c4,1],
  [75.0,95.0,-52.0,102.0,3.0,0.73,0xffd27a,1],
  [27.0,37.0,-82.0,148.0,3.0,0.39,0xffb04a,1],
  [95.0,75.0,26.0,145.0,5.0,0.29,0xfff1c4,1],
  [43.0,54.0,-15.0,180.0,2.0,0.74,0xfff1c4,1],
  [61.0,83.0,-77.0,117.0,5.0,1.18,0xff8a2c,1],
  [50.0,87.0,-127.0,212.0,3.0,0.98,0xffd27a,1],
  [17.0,26.0,-155.0,149.0,4.0,0.87,0xffd27a,1],
  [2.0,33.0,55.0,93.0,4.0,0.44,0xff8a2c,1],
  [79.0,75.0,55.0,195.0,5.0,0.22,0xffb04a,1],
  [40.0,53.0,-16.0,87.0,2.0,1.1,0xffd27a,1],
  [85.0,65.0,115.0,136.0,3.0,0.64,0xff8a2c,1],
  [16.0,72.0,103.0,200.0,2.0,0.77,0xfff1c4,1],
  [32.0,83.0,4.0,190.0,3.0,0.79,0xffd27a,1],
  [62.0,60.0,-71.0,216.0,3.0,0.74,0xffb04a,1],
  [97.0,86.0,103.0,177.0,2.0,0.24,0xffb04a,1],
  [24.0,94.0,100.0,112.0,2.0,0.32,0xffd27a,1],
  [98.0,86.0,46.0,222.0,4.0,0.3,0xffb04a,1],
  [34.0,36.0,139.0,234.0,5.0,1.02,0xfff1c4,1],
  [74.0,33.0,-66.0,207.0,2.0,0.61,0xfff1c4,1],
  [72.0,89.0,156.0,130.0,5.0,0.84,0xff8a2c,1]
];
// ex(vw), Dauer(s), Verzögerung(s), Größe
const _forgeEm = <List<num>>[
  [12.0,11.0,-11.0,3.0],
  [7.0,6.0,0.0,4.0],
  [28.0,8.0,-4.0,2.0],
  [-29.0,10.0,-10.0,2.0],
  [0.0,6.0,-5.0,3.0],
  [-10.0,7.0,-1.0,2.0],
  [-2.0,10.0,-5.0,2.0],
  [27.0,11.0,-11.0,3.0],
  [20.0,8.0,-5.0,2.0],
  [13.0,9.0,-1.0,4.0],
  [30.0,6.0,-6.0,4.0],
  [6.0,6.0,-4.0,4.0]
];

/// Werte zwischen Schlüsselbildern (wie CSS-Keyframes)
double _kf(List<List<double>> k, double p) {
  if (p <= k.first[0]) return k.first[1];
  for (var i = 1; i < k.length; i++) {
    if (p <= k[i][0]) {
      final a = k[i - 1], b = k[i];
      return a[1] + (b[1] - a[1]) * ((p - a[0]) / (b[0] - a[0]));
    }
  }
  return k.last[1];
}

Color _kc(List<List<num>> k, double p) {
  if (p <= k.first[0]) return Color(k.first[1].toInt());
  for (var i = 1; i < k.length; i++) {
    if (p <= k[i][0]) {
      final a = k[i - 1], b = k[i];
      return Color.lerp(Color(a[1].toInt()), Color(b[1].toInt()), (p - a[0]) / (b[0] - a[0]))!;
    }
  }
  return Color(k.last[1].toInt());
}

class ForgeFx {
  double acc = 0;
  double? last;
  double entry = 0; // Zeitpunkt, an dem „Messer“ geöffnet wurde (Funkenregen)

  void restart() => entry = acc;

  // spk (Dauerfunken) und spkb (Funkenregen): Faktoren für dx, dy und Zusatz in px
  static const _sx = [[0.0, 0.0], [.08, .45], [.16, .7], [.28, .88], [.42, 1.0], [.60, 1.08], [.78, 1.12], [1.0, 1.12]];
  static const _sy = [[0.0, 0.0], [.08, -.75], [.16, -1.0], [.28, -.8], [.42, .05], [.60, .5], [.78, .8], [1.0, .8]];
  static const _sya = [[0.0, 0.0], [.28, 0.0], [.42, 30.0], [.60, 170.0], [.78, 320.0], [1.0, 320.0]];
  static const _so = [[0.0, 0.0], [.02, 1.0], [.28, 1.0], [.42, .9], [.60, .5], [.78, 0.0], [1.0, 0.0]];
  static const _sc = [[0.0, 0xFFFFFFFF], [.08, 0xFFFFF3C0], [.16, 0xFFFFD070], [.28, 0xFFFFA040], [.42, 0xFFFF7A28], [.60, 0xFFD8431A], [.78, 0xFF7A1A08], [1.0, 0xFF7A1A08]];
  static const _bx = [[0.0, 0.0], [.10, .5], [.20, .78], [.36, .95], [.55, 1.0], [.78, 1.1], [1.0, 1.15]];
  static const _by = [[0.0, 0.0], [.10, -.75], [.20, -1.0], [.36, -.7], [.55, .1], [.78, .5], [1.0, .8]];
  static const _bya = [[0.0, 0.0], [.36, 0.0], [.55, 70.0], [.78, 260.0], [1.0, 420.0]];
  static const _bo = [[0.0, 0.0], [.03, 1.0], [.55, .9], [.78, .4], [1.0, 0.0]];
  static const _bc = [[0.0, 0xFFFFFFFF], [.10, 0xFFFFF3C0], [.20, 0xFFFFD070], [.36, 0xFFFFA040], [.55, 0xFFFF7A28], [.78, 0xFFC83A14], [1.0, 0xFF6A1606]];

  void paint(Canvas c, Size size, double t) {
    final ms = t * 1000;
    var dt = last == null ? 16.0 : ms - last!;
    if (dt < 0) dt = 16;
    if (dt > 50) dt = 50;
    last = ms;
    acc += dt / 1000;
    final w = size.width, h = size.height, vw = w / 100, vh = h / 100;
    final glow = Paint();
    final dot = Paint();
    for (final s in _forgeSp) {
      final burst = s[7] == 1;
      double p;
      if (burst) {
        final e = acc - entry - s[5].toDouble();
        if (e < 0) continue;
        p = e / 40;
        if (p >= 1) continue;
      } else {
        p = ((acc - s[5].toDouble()) % 40) / 40;
      }
      final dx = s[2].toDouble(), dy = s[3].toDouble();
      final x = s[0].toDouble() * vw + dx * _kf(burst ? _bx : _sx, p);
      final y = s[1].toDouble() * vh + dy * _kf(burst ? _by : _sy, p) + _kf(burst ? _bya : _sya, p);
      final op = _kf(burst ? _bo : _so, p);
      if (op <= 0.01) continue;
      final r = s[4] / 2;
      glow
        ..color = Color.fromRGBO(255, burst ? 150 : 140, burst ? 50 : 40, (burst ? .9 : .85) * op)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, burst ? 5 : 3.5);
      c.drawCircle(Offset(x, y), r + (burst ? 3 : 2), glow);
      dot.color = _kc(burst ? _bc : _sc, p).withValues(alpha: op);
      c.drawCircle(Offset(x, y), r, dot);
    }
    // Glut steigt von unten auf
    for (final e in _forgeEm) {
      final dur = e[1].toDouble();
      final p = ((acc - e[2].toDouble()) % dur) / dur;
      final q = Curves.easeOut.transform(p);
      final x = w / 2 + e[0].toDouble() * vw * (1 + 1.2 * q);
      final y = h - 75 * vh * q;
      final op = p < .12 ? .9 * Curves.easeOut.transform(p / .12) : .9 * (1 - Curves.easeOut.transform((p - .12) / .88));
      glow
        ..color = Color.fromRGBO(255, 120, 30, .8 * op)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
      c.drawCircle(Offset(x, y), e[3] / 2 + 1.5, glow);
      dot.color = const Color(0xFFFF9A3C).withValues(alpha: op);
      c.drawCircle(Offset(x, y), e[3] / 2, dot);
    }
  }
}

// ───────────────────────── Filament (wie #fifx auf der Webseite) ─────────────────────────

double _eio(double x) {
  // CSS ease-in-out
  x = _cl(x);
  return x < .5 ? 2 * x * x : 1 - (-2 * x + 2) * (-2 * x + 2) / 2;
}

/// hin und her (animation-direction: alternate) mit ease-in-out, 0..1
double _alt(double t, double dur) {
  final p = t / dur;
  final n = p.floor();
  final f = p - n;
  return _eio(n.isEven ? f : 1 - f);
}

class FilamentFx {
  double acc = 0;
  double? last;
  // left %, top %, Größe, Drehrichtung, Dauer Drehen, Dauer Wippen, Verzögerung Drehen, Verzögerung Wippen, Farbe
  static const _sp = [
    [5.0, 44.0, 124.0, 1.0, 22.0, 8.8, 5.0, 5.5, 0xFF00AE42],
    [88.0, 24.0, 99.0, -1.0, 28.0, 8.9, 4.6, 3.5, 0xFFF2F2F2],
    [16.0, 70.0, 89.0, -1.0, 26.0, 7.7, 4.6, 3.8, 0xFFFF6A13],
    [38.0, 80.0, 113.0, 1.0, 32.0, 10.2, 0.8, 1.8, 0xFF2B2B2B],
    [50.0, 95.0, 94.0, 1.0, 30.0, 7.4, 7.3, 4.2, 0xFF9AA0A6],
    [72.0, 10.0, 70.0, 1.0, 24.0, 7.2, 8.8, 5.8, 0xFFE8333A],
    [30.0, 36.0, 64.0, -1.0, 20.0, 9.6, 5.5, 0.9, 0xFF00AE42],
  ];
  static final Map<int, ui.Picture> _pics = {};

  static ui.Picture _spool(int col) => _pics.putIfAbsent(col, () {
        final r = ui.PictureRecorder();
        final c = Canvas(r);
        const o = Offset(50, 50);
        c.drawCircle(o, 46, Paint()..color = Color(col));
        final ring = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .7
          ..color = const Color(0x33000000);
        for (var i = 0; i < 12; i++) {
          c.drawCircle(o, 18 + 2.5 * i, ring);
        }
        c.drawCircle(o, 46, Paint()..shader = ui.Gradient.radial(const Offset(40.8, 36.2), 64.4, const [Color(0x66FFFFFF), Color(0x00FFFFFF), Color(0x66000000)], const [0, .5, 1]));
        final rim = Path()
          ..fillType = PathFillType.evenOdd
          ..addOval(Rect.fromCircle(center: o, radius: 50))
          ..addOval(Rect.fromCircle(center: o, radius: 45));
        c.drawPath(rim, Paint()..color = const Color(0xFF232528));
        c.drawCircle(o, 49.3, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = const Color(0xFF45494E));
        final spoke = Path()..addPolygon(const [Offset(46.5, 6), Offset(53.5, 6), Offset(52.5, 36), Offset(47.5, 36)], true);
        for (var k = 0; k < 4; k++) {
          c.save();
          c.translate(50, 50);
          c.rotate(k * math.pi / 2);
          c.translate(-50, -50);
          c.drawPath(spoke, Paint()..color = const Color(0xFF232528));
          c.restore();
        }
        c.drawCircle(o, 16, Paint()..color = const Color(0xFF2C2F33));
        c.drawCircle(o, 16, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0xFF45494E));
        c.drawCircle(o, 11, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = const Color(0xFF00AE42));
        c.drawCircle(o, 6.5, Paint()..color = const Color(0xFF08090A));
        return r.endRecording();
      });

  void paint(Canvas c, Size size, double t, {bool still = false}) {
    final ms = t * 1000;
    var dt = last == null ? 16.0 : ms - last!;
    if (dt < 0) dt = 16;
    if (dt > 50) dt = 50;
    last = ms;
    if (!still) acc += dt / 1000;
    final T = acc;
    final w = size.width, h = size.height;
    final phone = w <= 520;
    for (final sr in _sp) {
      final s = [for (final v in sr) v.toDouble()];
      final sz = s[2] * (phone ? .62 : 1);
      final cx = w * s[0] / 100, cy = h * s[1] / 100;
      final rot = still ? 0.0 : s[3] * 2 * math.pi * (((T + s[6]) / s[4]) % 1);
      final bob = still ? 0.0 : -18 * _alt(T + s[7], s[5]);
      final k = sz / 100;
      c.saveLayer(Rect.fromCircle(center: Offset(cx, cy + bob + 6), radius: sz * .8), Paint()..color = const Color(0x99000000));
      c.drawCircle(Offset(cx, cy + bob + 6), sz / 2, Paint()
        ..color = const Color(0x8C000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
      c.translate(cx, cy + bob);
      c.rotate(rot);
      c.scale(k);
      c.translate(-50, -50);
      c.drawPicture(_spool(s[8].toInt()));
      c.restore();
    }
    _hotend(c, size, phone, still ? 0 : T);
  }

  // Das Nexus-N (gleiche Form wie das Logo), Einheitskoordinaten −1…1
  static final Path _nUnit = () {
    final p = Path()
      ..moveTo(-1, -.95)
      ..cubicTo(-.45, -.88, -.2, -.5, -.06, -.1)
      ..cubicTo(-.2, -.3, -.5, -.57, -.77, -.57)
      ..lineTo(-.77, -.04)
      ..lineTo(-1, -.04)
      ..close()
      ..moveTo(1, .95)
      ..cubicTo(.45, .88, .2, .5, .06, .1)
      ..cubicTo(.2, .3, .5, .57, .77, .57)
      ..lineTo(.77, .04)
      ..lineTo(1, .04)
      ..close()
      ..moveTo(1, -.95)
      ..lineTo(1, -.04)
      ..lineTo(.77, -.04)
      ..lineTo(.77, -.8)
      ..close()
      ..moveTo(-1, .95)
      ..lineTo(-1, .04)
      ..lineTo(-.77, .04)
      ..lineTo(-.77, .8)
      ..close();
    return p;
  }();

  /// Der Druckkopf druckt das Nexus-N: erst die Umrisse, dann die Füllung, kurz zeigen, neu anfangen
  void _hotend(Canvas c, Size size, bool phone, double T) {
    final wd = phone ? 112.0 : 160.0;
    final k = wd / 120;
    final nS = phone ? 150.0 : 240.0;
    final cx = size.width - size.width * (phone ? .05 : .06) - nS / 2 - 10;
    final cy = size.height - nS / 2 - (phone ? 46 : 70);
    final sc = nS / 2;
    final nPath = _nUnit.transform(Float64List.fromList([sc, 0, 0, 0, 0, sc, 0, 0, 0, 0, 1, 0, cx, cy, 0, 1]));
    final mets = nPath.computeMetrics().toList();
    final total = mets.fold<double>(0, (a, x) => a + x.length);
    const cyc = 26.0, tPer = 14.0, tFill = 8.0, tHold = 3.0;
    final t = T == 0 ? tPer + tFill + 1 : T % cyc; // Bewegung aus: fertiges N zeigen
    final green = const Color(0xFF00AE42);
    final fade = t > tPer + tFill + tHold ? 1 - (t - tPer - tFill - tHold) : 1.0;
    final bounds = nPath.getBounds();
    const gapY = 5.0;
    final rows = (bounds.height / gapY).floor();
    Offset tip;
    // Schatten unter dem Druck
    c.drawOval(Rect.fromCenter(center: Offset(cx, bounds.bottom + 6), width: nS * 1.15, height: 14), Paint()
      ..color = Color.fromRGBO(0, 0, 0, .35 * fade)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    // Füllung (Zickzack von oben nach unten)
    final fp = t <= tPer ? 0.0 : ((t - tPer) / tFill).clamp(0.0, 1.0);
    final rowF = fp * rows;
    final curRow = rowF.floor();
    final rowX = rowF - curRow;
    if (fp > 0) {
      c.save();
      c.clipPath(nPath);
      final ip = Paint()
        ..color = green.withValues(alpha: .78 * fade)
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round;
      for (var r = 0; r <= math.min(curRow, rows); r++) {
        final y = bounds.top + gapY * (r + .5);
        final ltr = r.isEven;
        final frac = r < curRow ? 1.0 : rowX;
        final xa = ltr ? bounds.left : bounds.right;
        final xb = ltr ? bounds.left + bounds.width * frac : bounds.right - bounds.width * frac;
        c.drawLine(Offset(xa, y), Offset(xb, y), ip);
      }
      c.restore();
    }
    // Umrisse
    final pp = t >= tPer ? 1.0 : t / tPer;
    var len = total * pp;
    final per = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Color.lerp(green, Colors.white, .12)!.withValues(alpha: fade);
    tip = Offset(bounds.left, bounds.top);
    for (final mt in mets) {
      if (len <= 0) break;
      final l = math.min(len, mt.length);
      c.drawPath(mt.extractPath(0, l), per);
      final tg = mt.getTangentForOffset(l);
      if (tg != null) tip = tg.position;
      len -= l;
    }
    if (fp > 0 && fp < 1) {
      final y = bounds.top + gapY * (curRow + .5);
      final ltr = curRow.isEven;
      tip = Offset(ltr ? bounds.left + bounds.width * rowX : bounds.right - bounds.width * rowX, y);
    } else if (fp >= 1) {
      // fertig: Kopf fährt nach oben rechts weg und wartet
      final u = ((t - tPer - tFill) / 1.2).clamp(0.0, 1.0);
      final e = _eio(u);
      final from = Offset(bounds.left + (rows.isEven ? bounds.width : 0), bounds.bottom);
      final to = Offset(bounds.right + 20, bounds.top - 30);
      tip = Offset.lerp(from, to, e)!;
    }
    final extruding = t < tPer + tFill;
    c.saveLayer(null, Paint()..color = const Color(0x99000000));
    c.translate(tip.dx - 60 * k, tip.dy - 188 * k);
    c.scale(k);
    Paint st(int col, double wdt, {bool round = false}) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = wdt
      ..strokeCap = round ? StrokeCap.round : StrokeCap.butt
      ..color = Color(col);
    Paint fl(int col) => Paint()..color = Color(col);
    // Filament von oben (mit wandernden Strichen)
    c.drawLine(const Offset(60, -40), const Offset(60, 12), st(0xB3F2F2F2, 5));
    final ph = (T * 10) % 10;
    final gp = st(0xFF00AE42, 2);
    for (var y = -50.0 + ph; y < 12; y += 10) {
      final a = math.max(-40.0, y), b = math.min(12.0, y + 4);
      if (b > a) c.drawLine(Offset(60, a), Offset(60, b), gp);
    }
    // Gehäuse mit Lüfter
    final body = RRect.fromRectAndRadius(const Rect.fromLTWH(8, 10, 104, 76), const Radius.circular(8));
    c.drawRRect(body, fl(0xFF1F2124));
    c.drawRRect(body, st(0xFF33363A, 2));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(8, 10, 104, 8), const Radius.circular(4)), fl(0xFF00AE42));
    c.drawCircle(const Offset(60, 50), 29, fl(0xFF0D0E10));
    c.drawCircle(const Offset(60, 50), 29, st(0xFF3A3D42, 2));
    c.save();
    c.translate(60, 50);
    c.rotate(2 * math.pi * ((T / .5) % 1));
    c.translate(-60, -50);
    c.drawCircle(const Offset(60, 50), 7, fl(0xFF2B2E32));
    final blade = Path()
      ..moveTo(60, 50)
      ..cubicTo(58, 38, 64, 28, 74, 26)
      ..cubicTo(70, 34, 68, 42, 60, 50)
      ..close();
    for (var i = 0; i < 6; i++) {
      c.save();
      c.translate(60, 50);
      c.rotate(i * math.pi / 3);
      c.translate(-60, -50);
      c.drawPath(blade, fl(0xFF4A4E54));
      c.restore();
    }
    c.restore();
    c.drawCircle(const Offset(60, 50), 4, fl(0xFF00AE42));
    // Kühlrippen
    for (var i = 0; i < 6; i++) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(22, 88 + 7.0 * i, 76, 4), const Radius.circular(1)), fl(0xFF565B61));
    }
    c.drawRect(const Rect.fromLTWH(54, 88, 12, 44), fl(0xFF3C4045));
    // Heizblock
    final blk = RRect.fromRectAndRadius(const Rect.fromLTWH(26, 132, 68, 34), const Radius.circular(4));
    c.drawRRect(blk, Paint()..shader = ui.Gradient.linear(const Offset(26, 0), const Offset(94, 0), const [Color(0xFF8A9097), Color(0xFFE6EAEE), Color(0xFF6D737A)], const [0, .45, 1]));
    c.drawRRect(blk, st(0x4D000000, 1));
    c.drawCircle(const Offset(40, 149), 4, fl(0xFF5A6066));
    c.drawLine(const Offset(80, 140), const Offset(90, 140), st(0xFFE8333A, 2));
    c.drawLine(const Offset(80, 158), const Offset(90, 158), st(0xFFE8333A, 2));
    // Düse
    final nz = Path()..addPolygon(const [Offset(50, 166), Offset(70, 166), Offset(64, 186), Offset(56, 186)], true);
    c.drawPath(nz, Paint()..shader = ui.Gradient.linear(const Offset(50, 0), const Offset(70, 0), const [Color(0xFFA8792A), Color(0xFFFFD987), Color(0xFF8A5F1C)], const [0, .5, 1]));
    // Glühen
    final ga = extruding ? .45 + .55 * _alt(T, 1.2) : .12;
    c.drawCircle(const Offset(60, 188), 14, Paint()
      ..shader = ui.Gradient.radial(const Offset(60, 188), 14, [Color.fromRGBO(255, 207, 112, ga), Color.fromRGBO(255, 122, 26, .7 * ga), const Color.fromRGBO(255, 77, 0, 0)], const [0, .4, 1]));
    c.restore();
  }
}

// ───────────────────────── Schnürsenkel (wie #laces auf der Webseite) ─────────────────────────

class LacesFx {
  static List<Map<String, dynamic>> ops = const [];
  static Future<void> load(Future<String> Function(String) read) async {
    try {
      final raw = jsonDecode(await read('assets/laces.json')) as List;
      ops = raw.cast<Map<String, dynamic>>();
    } catch (_) {}
  }

  double acc = 0;
  double? last;
  double entry = 0;
  ui.Picture? _done;
  Size? _doneSize;

  void restart() => entry = acc;

  static Color _c(List v, double a) => Color.fromRGBO((v[0] as num).toInt(), (v[1] as num).toInt(), (v[2] as num).toInt(), ((v[3] as num).toDouble() * a).clamp(0.0, 1.0));

  static ui.Shader _grad(String id, Rect b) {
    switch (id) {
      case 'eyG':
        return ui.Gradient.linear(b.topLeft, b.bottomRight, const [Color(0xFFFFFFFF), Color(0xFFC9CED6), Color(0xFF7D8590), Color(0xFFDFE3E8)], const [0, .35, .6, 1]);
      case 'agC':
        return ui.Gradient.linear(b.topCenter, b.bottomCenter, const [Color(0x8CFFFFFF), Color(0x1FFFFFFF), Color(0x14000000), Color(0x52000000)], const [0, .35, .7, 1]);
      case 'agR':
        return ui.Gradient.linear(b.topCenter, b.bottomCenter, const [Color(0xB3FFFFFF), Color(0x26FFFFFF), Color(0x4D000000)], const [0, .5, 1]);
      default:
        return ui.Gradient.linear(b.topCenter, b.bottomCenter, const [Color(0xF2FFFFFF), Color(0xE6D9DDE2), Color(0xE69AA3AD), Color(0xF2C3C9D0)], const [0, .45, .55, 1]);
    }
  }

  void _draw(Canvas c, double t) {
    var inShadow = false;
    for (final o in ops) {
      double a = 1;
      final d = o['d'];
      if (d != null) {
        final f = (o['f'] as num).toDouble();
        final x = (t - (d as num).toDouble()) / f;
        if (x <= 0) continue;
        a = x >= 1 ? 1 : 1 - (1 - x) * (1 - x);
      }
      final sh = o['sh'] == 1;
      if (sh && !inShadow) {
        c.saveLayer(null, Paint()..color = const Color(0x8C000000));
        c.translate(1.6, 2.6);
        inShadow = true;
      } else if (!sh && inShadow) {
        c.restore();
        inShadow = false;
      }
      c.save();
      final g = o['g'];
      if (g != null) {
        c.translate((g[0] as num).toDouble(), (g[1] as num).toDouble());
        c.rotate((g[2] as num).toDouble() * math.pi / 180);
      }
      final off = o['o'];
      if (off != null) c.translate((off[0] as num).toDouble(), (off[1] as num).toDouble());
      // Form
      Path? path;
      Rect bb;
      final ty = o['t'];
      if (ty == 'c') {
        final v = o['c'] as List;
        bb = Rect.fromCircle(center: Offset((v[0] as num).toDouble(), (v[1] as num).toDouble()), radius: (v[2] as num).toDouble());
        path = Path()..addOval(bb);
      } else if (ty == 'r') {
        final v = (o['r'] as List).map((e) => (e as num).toDouble()).toList();
        bb = Rect.fromLTWH(v[0], v[1], v[2], v[3]);
        path = Path()..addRRect(RRect.fromRectAndRadius(bb, Radius.circular(v[4])));
      } else if (ty == 'a') {
        final v = (o['a'] as List).map((e) => (e as num).toDouble()).toList();
        path = Path()
          ..moveTo(v[0], v[1])
          ..arcToPoint(Offset(v[7], v[8]), radius: Radius.circular(v[2]), largeArc: v[5] == 1, clockwise: v[6] == 1);
        bb = path.getBounds();
      } else {
        final p = (o['p'] as List).map((e) => (e as num).toDouble()).toList();
        final pts = <Offset>[for (var i = 0; i + 1 < p.length; i += 2) Offset(p[i], p[i + 1])];
        path = Path()..addPolygon(pts, o['z'] == 1);
        bb = path.getBounds();
      }
      if (o['fc'] != null || o['fg'] != null) {
        final p = Paint();
        if (o['fg'] != null) {
          p.shader = _grad(o['fg'] as String, bb);
          p.color = Color.fromRGBO(0, 0, 0, a);
        } else {
          p.color = _c(o['fc'] as List, a);
        }
        c.drawPath(path, p);
      }
      if (o['sc'] != null || o['sg'] != null) {
        final p = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (o['w'] as num).toDouble()
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = o['rc'] == 1 ? StrokeCap.round : StrokeCap.butt;
        if (o['sg'] != null) {
          p.shader = _grad(o['sg'] as String, bb);
          p.color = Color.fromRGBO(0, 0, 0, a);
        } else {
          p.color = _c(o['sc'] as List, a);
        }
        c.drawPath(path, p);
      }
      c.restore();
    }
    if (inShadow) c.restore();
  }

  void paint(Canvas c, Size size, double tt, {bool still = false}) {
    if (ops.isEmpty) return;
    final ms = tt * 1000;
    var dt = last == null ? 16.0 : ms - last!;
    if (dt < 0) dt = 16;
    if (dt > 50) dt = 50;
    last = ms;
    acc += dt / 1000;
    final t = still ? 99.0 : acc - entry;
    final w = size.width, h = size.height;
    final k = math.max(w / 400, h / 800);
    void scene(Canvas cc, double tm) {
      cc.saveLayer(null, Paint()..color = const Color(0xE6000000));
      cc.translate((w - 400 * k) / 2, (h - 800 * k) / 2);
      cc.scale(k);
      _draw(cc, tm);
      cc.restore();
    }

    if (t > 11) {
      // fertig eingefädelt: einmal aufzeichnen und dann nur noch abspielen
      if (_done == null || _doneSize != size) {
        final r = ui.PictureRecorder();
        scene(Canvas(r), 99);
        _done = r.endRecording();
        _doneSize = size;
      }
      c.drawPicture(_done!);
      return;
    }
    scene(c, t);
  }
}

// ───────────────────────── Pflanzen: Regenwald (wie #rain auf der Webseite) ─────────────────────────
// Oben hängen Ranken, die beim Öffnen der Kategorie langsam nach unten wachsen (Stiel schiebt sich vor, Blätter entfalten sich),
// unten stehen große Pflanzen, die beim Herunterscrollen wachsen. Dazu kleine leuchtende Glühwürmchen.

/// Wie weit die Liste gescrollt ist (0 = oben, 1 = ganz unten) – setzt die Startseite
final pflScroll = ValueNotifier<double>(0);

class _ROp {
  _ROp(this.m);
  final Map<String, dynamic> m;
  Path? path;
  ui.PathMetric? metric;
}

class RainFx {
  static List<Map<String, dynamic>> els = const [];
  static final List<List<_ROp>> _ops = [];
  static Future<void> load(Future<String> Function(String) read) async {
    try {
      els = (jsonDecode(await read('assets/rain.json')) as List).cast<Map<String, dynamic>>();
      _ops.clear();
      for (final e in els) {
        final l = <_ROp>[];
        for (final o in (e['ops'] as List).cast<Map<String, dynamic>>()) {
          final r = _ROp(o);
          if (o['t'] == 'p') {
            final p = Path();
            for (final s in (o['d'] as List)) {
              final v = (s as List);
              final c = v[0] as String;
              double n(int i) => (v[i] as num).toDouble();
              if (c == 'M') {
                p.moveTo(n(1), n(2));
              } else if (c == 'L') {
                p.lineTo(n(1), n(2));
              } else if (c == 'C') {
                p.cubicTo(n(1), n(2), n(3), n(4), n(5), n(6));
              } else {
                p.close();
              }
            }
            r.path = p;
            if (o['c'] == 'rstem') {
              final ms = p.computeMetrics().toList();
              if (ms.isNotEmpty) r.metric = ms.first;
            }
          }
          l.add(r);
        }
        _ops.add(l);
      }
    } catch (_) {}
  }

  double acc = 0, entry = 0, sc = 0;
  double? last;
  final _rnd = math.Random();
  final Map<int, double> _rngLeft = {};

  void restart() {
    entry = acc;
    _rngLeft.clear();
    for (var i = 0; i < els.length; i++) {
      final r = '${els[i]['rng'] ?? ''}';
      if (r.isNotEmpty) {
        final a = r.split(',').map(double.parse).toList();
        _rngLeft[i] = a[0] + _rnd.nextDouble() * (a[1] - a[0]);
      }
    }
  }

  static Color _c(String h, double a) => Color(int.parse('FF$h', radix: 16)).withValues(alpha: a.clamp(0.0, 1.0));
  static double _eo(double x) {
    x = x.clamp(0.0, 1.0);
    final m = 1 - x;
    return 1 - m * m * m;
  }

  static double _sway(double t, double a0, double a1) {
    // CSS ease-in-out, 9 s, a0 → a1 → a0 (Grad)
    final p = (t % 9) / 9;
    final f = p < .5 ? p * 2 : (1 - p) * 2;
    final e = f < .5 ? 2 * f * f : 1 - (-2 * f + 2) * (-2 * f + 2) / 2;
    return (a0 + (a1 - a0) * e) * math.pi / 180;
  }

  void _drawOps(Canvas c, List<_ROp> ops, double t, bool grow) {
    for (final r in ops) {
      final o = r.m;
      double a = (o['o'] as num?)?.toDouble() ?? 1;
      c.save();
      final g = o['g'] as List?;
      if (g != null) {
        c.translate((g[0] as num).toDouble(), (g[1] as num).toDouble());
        c.rotate((g[2] as num).toDouble() * math.pi / 180);
        c.scale((g[3] as num).toDouble());
      }
      if (o['t'] == 'e') {
        for (final tr in (o['tr'] as List)) {
          final k = tr[0] as String, v = (tr[1] as List).map((x) => (x as num).toDouble()).toList();
          if (k == 'translate') {
            c.translate(v[0], v.length > 1 ? v[1] : 0);
          } else {
            c.rotate(v[0] * math.pi / 180);
          }
        }
        final rx = (o['rx'] as num).toDouble(), ry = (o['ry'] as num).toDouble();
        c.drawOval(Rect.fromCenter(center: Offset((o['cx'] as num).toDouble(), (o['cy'] as num).toDouble()), width: rx * 2, height: ry * 2), Paint()..color = _c(o['f'] as String? ?? '000000', a));
        c.restore();
        continue;
      }
      var path = r.path!;
      if (grow && o['c'] == 'rstem' && r.metric != null) {
        final dl = (o['dl'] as num?)?.toDouble() ?? 0, du = (o['du'] as num?)?.toDouble() ?? 4.6;
        final p = ((t - dl) / du).clamp(0.0, 1.0);
        if (p <= 0) {
          c.restore();
          continue;
        }
        path = r.metric!.extractPath(0, r.metric!.length * p);
      }
      if (grow && o['c'] == 'rlv') {
        final dl = (o['dl'] as num?)?.toDouble() ?? 0;
        final p = _eo((t - dl) / 1.1);
        if (p <= 0) {
          c.restore();
          continue;
        }
        c.rotate(-35 * (1 - p) * math.pi / 180);
        c.scale(p);
        a *= .4 + .6 * p;
      }
      if (o['f'] != null && o['c'] != 'rstem') c.drawPath(path, Paint()..color = _c(o['f'] as String, a));
      if (o['s'] != null) {
        c.drawPath(
            path,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = (o['sw'] as num).toDouble()
              ..strokeCap = o['rc'] == 1 ? StrokeCap.round : StrokeCap.butt
              ..strokeJoin = StrokeJoin.round
              ..color = _c(o['s'] as String, a));
      }
      c.restore();
    }
  }

  void paint(Canvas c, Size size, double tt, {bool still = false, double logoRight = 180}) {
    if (els.isEmpty) return;
    final ms = tt * 1000;
    var dt = last == null ? 16.0 : ms - last!;
    if (dt < 0) dt = 16;
    if (dt > 50) dt = 50;
    last = ms;
    acc += dt / 1000;
    final t = still ? 99.0 : acc - entry;
    final T = still ? 0.0 : acc;
    // Scroll-Wachstum weich nachführen (wie transition .35s)
    sc += (pflScroll.value - sc) * math.min(1, dt / 120);
    final W = size.width, H = size.height;
    final vw = W / 100, vh = H / 100;
    final pinkX = math.min(logoRight + 110, W - 150);
    for (var i = 0; i < els.length; i++) {
      final e = els[i];
      final vb = (e['vb'] as List).map((x) => (x as num).toDouble()).toList();
      final kind = e['kind'] as String;
      double w, left, top, op, ox, oy, scale = 1;
      if (kind == 'rl') {
        w = (e['w'] as num).toDouble();
        if (e['id'] == 'rlPink') {
          left = pinkX;
        } else if (e['id'] == 'rlBehind') {
          left = math.min(pinkX + 120, W - 70);
        } else if (_rngLeft.containsKey(i)) {
          left = _rngLeft[i]! * vw;
        } else if (e['left'] != null) {
          left = (e['left'] as num).toDouble() * vw;
        } else {
          left = W - (e['right'] as num).toDouble() * vw - w;
        }
        top = -2 * vh;
        op = (e['op'] as num).toDouble();
        ox = .5;
        oy = 0;
      } else {
        op = kind == 'r-c' ? .5 : (kind == 'r-d' ? .52 : .62);
        double clampW(double a, double v, double b) => math.max(a, math.min(v * vw, b));
        double bottom;
        switch (kind) {
          case 'r-a':
            w = clampW(220, 38, 520);
            left = -7 * vw;
            bottom = -3 * vh;
            ox = .4;
          case 'r-b':
            w = clampW(240, 42, 560);
            left = W + 9 * vw - w;
            bottom = -4 * vh;
            ox = .6;
          case 'r-c':
            w = clampW(170, 28, 380);
            left = 24 * vw;
            bottom = -2 * vh;
            ox = .5;
          default:
            w = clampW(170, 26, 360);
            left = W - 22 * vw - w;
            bottom = -3 * vh;
            ox = .5;
        }
        final h = w * vb[3] / vb[2];
        top = H - bottom - h;
        oy = 1;
        scale = (e['b'] as num).toDouble() + sc * (e['k'] as num).toDouble();
      }
      final h = w * vb[3] / vb[2];
      final k = w / vb[2];
      c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, op));
      // Wachsen beim Scrollen (Ursprung unten) bzw. Wiegen (Ranken oben aufgehängt)
      final px = left + w * ox, py = top + h * oy;
      c.translate(px, py);
      if (scale != 1) c.scale(scale);
      c.rotate(kind == 'rl' ? _sway(T, -1.5, 1.5) : _sway(T, -1.2, 1.6));
      c.translate(-px, -py);
      c.translate(left, top);
      c.scale(k);
      c.translate(-vb[0], -vb[1]);
      _drawOps(c, _ops[i], t, kind == 'rl' && !still);
      c.restore();
    }
  }
}

class FireflyFx {
  final _r = math.Random();
  final List<List<double>> P = []; // x y r vx vy ph sp wb yel
  double W = 0, H = 0;
  double? last;

  List<double> _mk(bool any) => [
        _r.nextDouble() * W,
        any ? _r.nextDouble() * H : H + 10,
        .7 + _r.nextDouble() * 1.5,
        (_r.nextDouble() - .5) * .18,
        -(.06 + _r.nextDouble() * .22),
        _r.nextDouble() * 6.28,
        .6 + _r.nextDouble() * 1.6,
        _r.nextDouble() * 6.28,
        _r.nextDouble() < .4 ? 1 : 0,
      ];

  void paint(Canvas c, Size size, double tt, {bool still = false}) {
    if ((size.width - W).abs() > .5 || (size.height - H).abs() > .5) {
      W = size.width;
      H = size.height;
      final n = math.max(18, math.min(46, (W * H / 26000).round()));
      while (P.length < n) {
        P.add(_mk(true));
      }
      if (P.length > n) P.removeRange(n, P.length);
    }
    final ms = tt * 1000;
    var dt = last == null ? 16.0 : ms - last!;
    if (dt < 0 || dt > 50) dt = dt < 0 ? 16 : 50;
    last = ms;
    for (var i = 0; i < P.length; i++) {
      final q = P[i];
      if (!still) {
        q[7] += dt * .0007;
        q[0] += (q[3] + math.sin(q[7]) * .12) * dt * .06;
        q[1] += q[4] * dt * .06;
      }
      if (q[1] < -12 || q[0] < -12 || q[0] > W + 12) {
        P[i] = _mk(false)..[0] = _r.nextDouble() * W;
        continue;
      }
      final a = still ? .45 + .5 * math.max(0, math.sin(q[5])) : .35 + .65 * math.max(0, math.sin(ms * .001 * q[6] + q[5]));
      final col = q[8] == 1 ? const [255, 226, 90] : const [140, 255, 120];
      final o = Offset(q[0], q[1]);
      c.drawCircle(o, q[2] * 6, Paint()..shader = ui.Gradient.radial(o, q[2] * 6, [Color.fromRGBO(col[0], col[1], col[2], .55 * a), Color.fromRGBO(col[0], col[1], col[2], 0)]));
      c.drawCircle(o, q[2] * .7, Paint()..color = Color.fromRGBO(255, 255, 230, .9 * a));
    }
  }
}

// ───────────────────────── Sammelkarten: Holo-Glitzer ─────────────────────────
// Schwebende Karten (Rückseite mit Goldrand), über die ein Regenbogen-Holoschimmer wandert, dazu funkelnde Sterne.
class HoloFx {
  // x, y (Anteil), Größe (Breite in px bei Telefon), Drehung, Phase, Tempo
  static const _cards = [
    [.12, .16, 70.0, -.32, 0.0, .9],
    [.86, .26, 62.0, .28, 1.7, 1.1],
    [.24, .52, 56.0, .18, 3.1, .8],
    [.78, .62, 74.0, -.22, 4.4, 1.0],
    [.5, .86, 66.0, .1, 2.2, .7],
    [.08, .82, 52.0, .36, 5.3, 1.2],
    [.62, .08, 50.0, -.14, .9, .95],
  ];
  final _r = math.Random(5);
  late final List<List<double>> _st = [for (var i = 0; i < 46; i++) [_r.nextDouble(), _r.nextDouble(), .6 + _r.nextDouble() * 1.8, _r.nextDouble() * 6.28, .6 + _r.nextDouble() * 1.6]];
  double acc = 0;
  double? last;

  static const _holo = [Color(0xFFFF5EC4), Color(0xFFFFD25E), Color(0xFF70FFB0), Color(0xFF5EC8FF), Color(0xFFB38BFF)];

  void paint(Canvas c, Size size, double tt, {bool still = false}) {
    final ms = tt * 1000;
    var dt = last == null ? 16.0 : ms - last!;
    if (dt < 0 || dt > 50) dt = dt < 0 ? 16 : 50;
    last = ms;
    if (!still) acc += dt / 1000;
    final T = acc, W = size.width, H = size.height;
    final k = W >= 600 ? 1.5 : 1.0;
    for (final q in _cards) {
      final w = q[2] * k, h = w * 88 / 63;
      final cx = W * q[0] + math.sin(T * .23 * q[5] + q[4]) * 14 * k;
      final cy = H * q[1] + math.cos(T * .19 * q[5] + q[4]) * 18 * k;
      final rot = q[3] + math.sin(T * .3 * q[5] + q[4]) * .08;
      final flip = math.cos(T * .35 * q[5] + q[4]); // leichtes Kippen (3D-Eindruck)
      c.save();
      c.translate(cx, cy);
      c.rotate(rot);
      c.scale(.86 + .14 * flip * flip, 1); // weich (kein Knick bei 0)
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: w, height: h), Radius.circular(w * .07));
      c.drawRRect(r.shift(const Offset(3, 6)), Paint()
        ..color = const Color(0x66000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      c.drawRRect(r, Paint()..shader = ui.Gradient.linear(Offset(-w / 2, -h / 2), Offset(w / 2, h / 2), const [Color(0xFF2A1B4E), Color(0xFF15183A), Color(0xFF241238)], const [0, .5, 1]));
      // innere Raute und Kreis wie eine Kartenrückseite
      final gold = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * .035
        ..color = const Color(0xCCE6C34A);
      c.drawRRect(r.deflate(w * .06), gold);
      c.drawCircle(Offset.zero, w * .2, gold..strokeWidth = w * .025);
      c.drawPath(
          Path()
            ..moveTo(0, -h * .32)
            ..lineTo(w * .3, 0)
            ..lineTo(0, h * .32)
            ..lineTo(-w * .3, 0)
            ..close(),
          gold..color = const Color(0x80E6C34A));
      // Holoschimmer: endloser Regenbogen, der sich mit dem Kippen stufenlos verschiebt (kein Springen)
      final ph = T * .12 * q[5] + q[4] + flip * .35;
      final off = (ph % 2.0) * w * 1.1; // eine volle Periode (mirror) = 2 × Länge → nahtlos
      final ga = .30 + .22 * (.5 + .5 * math.sin(T * .5 * q[5] + q[4])); // Stärke atmet weich
      c.save();
      c.clipRRect(r);
      c.drawRect(r.outerRect, Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.linear(Offset(-w / 2 - off, -h / 2 - off * .6), Offset(-w / 2 - off + w * 1.1, -h / 2 - off * .6 + w * .66), [for (final col in _holo) col.withValues(alpha: ga)], null, TileMode.mirror));
      // weicher Glanzstreifen, läuft kontinuierlich
      final gp = (T * .09 * q[5] + q[4] / 6.28) % 1.0;
      final gx = -w * 1.5 + gp * w * 3;
      final gAlpha = math.sin(gp * math.pi); // an den Enden unsichtbar → kein Sprung beim Neustart
      c.drawRect(r.outerRect, Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.linear(Offset(gx, -h / 2), Offset(gx + w * .6, h / 2), [const Color(0x00FFFFFF), Color.fromRGBO(255, 255, 255, .28 * gAlpha), const Color(0x00FFFFFF)], const [0, .5, 1]));
      c.restore();
      c.restore();
    }
    // Funkeln
    for (final s in _st) {
      final a = math.max(0.0, math.sin(T * s[4] + s[3]));
      if (a < .05) continue;
      final o = Offset(s[0] * W, s[1] * H), rr = s[2] * (1 + a) * k;
      final col = Color.fromRGBO(255, 240, 200, (.9 * a).clamp(0, 1));
      final pt = Paint()..color = col;
      c.drawPath(
          Path()
            ..moveTo(o.dx, o.dy - rr * 3)
            ..quadraticBezierTo(o.dx, o.dy, o.dx + rr * 3, o.dy)
            ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy + rr * 3)
            ..quadraticBezierTo(o.dx, o.dy, o.dx - rr * 3, o.dy)
            ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy - rr * 3)
            ..close(),
          pt);
      c.drawCircle(o, rr * 2.5, Paint()..shader = ui.Gradient.radial(o, rr * 2.5, [col.withValues(alpha: .4 * a), col.withValues(alpha: 0)]));
    }
  }
}
