import 'dart:math' as math;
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
    final n = math.max(22, math.min(46, (W * H / 20000).round()));
    p.clear();
    for (var i = 0; i < n; i++) {
      final cu = _rnd.nextDouble() < .18;
      p.add(_Pt(_r(0, W), _r(0, H), _r(-.05, .05), _r(-.05, .05), _r(14, 64), _r(0, 6.28), (_rnd.nextDouble() < .5 ? -1 : 1) * _r(.25, .75), _r(.6, 1),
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
    final l = math.min(130.0, math.max(90.0, W * .28)), l2 = l * l;
    final xy = [for (final q in p) Offset(q.cx + math.cos(q.a) * q.R, q.cy + math.sin(q.a) * q.R * q.e)];
    final lp = Paint()..strokeWidth = .8;
    for (var i = 0; i < p.length; i++) {
      for (var j = i + 1; j < p.length; j++) {
        final d = xy[i] - xy[j];
        final d2 = d.dx * d.dx + d.dy * d.dy;
        if (d2 < l2) {
          final k = 1 - d2 / l2;
          lp.color = (p[i].c || p[j].c) ? Color.fromRGBO(255, 170, 100, k * .22) : Color.fromRGBO(130, 175, 255, k * .2);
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
