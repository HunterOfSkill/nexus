// Startbildschirm „Pflanzen“ – 1:1 aus der Web-App (mkGarden) übertragen:
// Licht flackert an, Lichtkegel mit schwebenden Lichtpunkten, Pflanzen wachsen zum Licht und wiegen sich,
// Fenster mit Tageslicht (Nacht → Morgenrot → Tag), Baum, Wolken, Futtersilo mit Vögeln, Schnee/Blätter/Blüten je Jahreszeit.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

double _cl(double x) => x < 0 ? 0 : (x > 1 ? 1 : x);
double _ez(double x) {
  x = _cl(x);
  return x * x * (3 - 2 * x);
}

double _eo(double x) {
  x = _cl(x);
  final m = 1 - x;
  return 1 - m * m * m;
}

double _eb(double x) {
  x = _cl(x);
  final y = x - 1;
  return 1 + 2.4 * y * y * y + 1.4 * y * y;
}

double _cub(double a, double b, double c, double d, double t) {
  final m = 1 - t;
  return m * m * m * a + 3 * m * m * t * b + 3 * m * t * t * c + t * t * t * d;
}

double _qd(double a, double b, double c, double t) {
  final m = 1 - t;
  return m * m * a + 2 * m * t * b + t * t * c;
}

Color _hx(String c) => Color(int.parse('FF${c.substring(1)}', radix: 16));
Color _mix(String a, String b, double t) => Color.lerp(_hx(a), _hx(b), _cl(t))!;
Color _mixC(String a, Color b, double t) => Color.lerp(_hx(a), b, _cl(t))!;
Color _sky3(String n, String d, String y, double t) => t < .5 ? _mix(n, d, t * 2) : _mix(d, y, (t - .5) * 2);
Color _dk(String h, double f) {
  final c = _hx(h);
  return Color.fromARGB(255, (c.r * 255 * f).round(), (c.g * 255 * f).round(), (c.b * 255 * f).round());
}

Color _rgba(List<int> c, double a) => Color.fromRGBO(c[0], c[1], c[2], a.clamp(0.0, 1.0));

class _Sea {
  const _Sea(this.sky, this.hill, this.far, this.hedge, this.fol, this.hi, this.pt, this.sun, {this.sparse = false, this.snow = false});
  final List<String> sky;
  final String hill, far, hedge;
  final List<String>? fol;
  final List<int>? hi;
  final String pt;
  final List<int> sun;
  final bool sparse, snow;
}

const _sea = {
  'spring': _Sea(['#79b8e6', '#b3d9ee', '#dcefe8'], '#a7d3a4', '#8cc08f', '#7db56c', ['#5f9a4a', '#80bc5d', '#a6d77c'], [235, 252, 190], 'petal', [255, 244, 214]),
  'summer': _Sea(['#6fafde', '#a6d0ea', '#cfe5ec'], '#a9cdb4', '#86ad92', '#6f9f6a', ['#3d6b35', '#5a8c44', '#86b95e'], [226, 245, 160], '', [255, 244, 214]),
  'autumn': _Sea(['#86abc8', '#c3d3da', '#ecdcc2'], '#cdbd8a', '#c08a52', '#9b7a44', ['#a8452a', '#d47a2a', '#e6ae3a'], [255, 222, 140], 'leaf', [255, 232, 190], sparse: true),
  'winter': _Sea(['#9cb4ca', '#c8d5df', '#e9eef2'], '#e7eef3', '#aab7c0', '#dde6ec', null, null, 'snow', [235, 242, 255], snow: true),
};

class _Lf {
  _Lf({required this.u, required this.t, required this.len, required this.ang, this.abs = false, this.rel = false, this.simple = false, this.wid, this.c0 = '#000000', required this.c1, this.g = .25});
  final double u, len, ang, g;
  final String t, c0, c1;
  final bool abs, rel, simple;
  final double? wid;
}

class _Part {
  _Part({required this.k, required this.lay, required this.x, required this.tx, required this.ty, this.bend = 0, this.arch = 0, required this.w0, required this.w1, required this.ts, required this.dur, required this.c0, required this.c1, this.band = false, required this.sa, List<_Lf>? lv}) : lv = lv ?? [];
  final String k, c0, c1;
  final int lay;
  final double x, tx, ty, bend, arch, w0, w1, ts, dur, sa;
  final bool band;
  final List<_Lf> lv;
  double x0 = 0, y0 = 0, x1 = 0, y1 = 0, x2 = 0, y2 = 0, x3 = 0, y3 = 0, f = 1, ph = 0;
}

class _Bird {
  _Bird(this.k, this.t0, this.per, this.stay, this.from, this.out, this.to, this.face, this.off);
  final String k;
  final double t0, per, stay, off;
  final List<double> from, out;
  final Object to; // 'L', 'R' oder [x, y]
  final int face;
}

class _BS {
  _BS(this.ph, this.u, [this.ts = 0]);
  final int ph;
  final double u, ts;
}

class GardenScene {
  GardenScene(this.season);
  final String season;
  double W = 0, H = 0, U = 1, DL = 0;
  int _seed = 11;
  double _rnd() {
    _seed = (_seed * 16807) % 2147483647;
    return (_seed - 1) / 2147483646;
  }

  double R(double a, double b) => a + (b - a) * _rnd();

  final List<_Part> PL = [];
  final List<List<double>> MO = [], RY = [];
  late Map<String, double> LM;
  late Map<String, dynamic> WN;
  late Map<String, dynamic> TR;
  late Map<String, dynamic> FD;
  List<_Bird> BD = [];
  List<Map<String, dynamic>> CL = [];
  List<List<double>> ST = [], PT = [];
  late _Sea SE;
  ui.Picture? _oca, _ocb;

  _Part _part(_Part o) {
    final x0 = o.x, y0 = H + 8, x3 = o.tx, y3 = o.ty, b = o.bend, ar = o.arch;
    o.x0 = x0;
    o.y0 = y0;
    o.x1 = x0 + (x3 - x0) * .08 + b * .5;
    o.y1 = y0 + (y3 - y0) * .42;
    o.x2 = x0 + (x3 - x0) * .62 + b;
    o.y2 = y0 + (y3 - y0) * .86;
    o.x3 = x3;
    o.y3 = y3;
    if (ar != 0) {
      o.x1 = x0 + (x3 - x0) * .04;
      o.y1 = y0 + (y3 - y0) * .6;
      o.x2 = x0 + (x3 - x0) * .42;
      o.y2 = y0 + (y3 - y0) * (1 + ar);
    }
    o.f = R(.55, 1.05);
    o.ph = R(0, 6.28);
    PL.add(o);
    return o;
  }

  /// textBottom: Unterkante der Schrift (dort dürfen die Pflanzen hinwachsen)
  void init(double w, double h, double textBottom) {
    W = w;
    H = h;
    _seed = 11;
    PL.clear();
    MO.clear();
    RY.clear();
    _oca = null;
    _ocb = null;
    final P = W > H * 1.1;
    U = math.min(W, H * .62);
    final cl0 = math.max(40.0, H * .07), sw = math.max(66.0, math.min(W * .2, 128.0));
    LM = {'cl': cl0, 'sw': sw, 'sh': sw * .46, 'cy': cl0 + sw * .46};
    var Y0 = textBottom > 0 ? math.max(textBottom + 16, H * .42) : H * .55;
    if (Y0 > H * .7) Y0 = H * .7;
    final FB = H + 8 - Y0, Ys = P ? math.min(Y0, H * .34) : Y0 - H * .04;
    double ty(double k) => Y0 + FB * k;
    double x, hh;
    // hinten: Bogenhanf rechts, Pilea links, Gräser
    for (var k = 0; k < 5; k++) {
      x = W * (P ? .86 : .83) + (k - 2) * U * .04;
      hh = (H + 8 - Ys) * R(.72, .92) * (k == 2 ? 1.08 : 1);
      final tx = x + (k - 2) * U * .045 + R(-.015, .015) * U;
      final w0 = U * R(.055, .07);
      final dur = R(2.6, 3.1);
      _part(_Part(k: 'blade', lay: 0, x: x, tx: tx, ty: H + 8 - hh, bend: (k - 2) * U * .02, w0: w0, w1: 0, ts: 1.55 + k * .13, dur: dur, c0: '#163f2d', c1: '#3f8a63', band: true, sa: U * .006));
    }
    for (var k = 0; k < 7; k++) {
      x = W * (P ? .2 : .21) + R(-.06, .06) * U;
      hh = FB * R(.32, .62);
      final tx = x + R(-.14, .14) * U;
      final bend = R(-.06, .06) * U;
      final dur = R(2.1, 2.6);
      final len = U * R(.042, .058);
      final ang = -1.5708 + R(-.6, .6);
      _part(_Part(k: 'stem', lay: 0, x: x, tx: tx, ty: H + 8 - hh, bend: bend, w0: U * .01, w1: U * .006, ts: 1.8 + k * .15, dur: dur, c0: '#245c40', c1: '#3f8a5e', sa: U * .012, lv: [
        _Lf(u: 1, t: 'round', len: len, ang: ang, abs: true, c0: '#3a8d5f', c1: '#a6e6bd', g: .3),
      ]));
    }
    for (final gq in const [
      [.06, 7],
      [.5, 6],
      [.95, 7],
      [.36, 4],
      [.66, 4]
    ]) {
      for (var k = 0; k < gq[1]; k++) {
        x = W * gq[0] + R(-.04, .04) * U;
        hh = FB * R(.14, .36);
        final tx = x + R(-.16, .16) * U;
        final bend = R(-.05, .05) * U;
        final w0 = U * R(.012, .018);
        final ts = R(1.4, 2.3);
        final dur = R(1.6, 2.2);
        _part(_Part(k: 'blade', lay: 0, x: x, tx: tx, ty: H + 8 - hh, bend: bend, w0: w0, w1: 0, ts: ts, dur: dur, c0: '#1d5236', c1: '#5aa97c', sa: U * .018));
      }
    }
    // vorne: Monstera links, Farn rechts, Keimling in der Mitte
    final ml = math.min(U * .34, FB * .5);
    final mons = [
      [P ? .07 : .05, .2, -.5],
      [P ? .17 : .15, .45, .22],
      [P ? .29 : .29, .66, .62]
    ];
    for (var j = 0; j < 3; j++) {
      final m = mons[j];
      final dur = R(2.8, 3.2);
      _part(_Part(k: 'stem', lay: 1, x: -U * .02 + j * U * .03, tx: W * m[0], ty: ty(m[1]), bend: U * (.07 + .03 * j), w0: U * .024, w1: U * .014, ts: 2.05 + j * .38, dur: dur, c0: '#14432d', c1: '#2f7a50', sa: U * .01, lv: [
        _Lf(u: .97, t: 'mon', len: ml * (1 - .1 * j), ang: m[2], abs: true, c0: '#164c33', c1: '#5cb784', g: .34),
      ]));
    }
    final ferns = [
      [.5, .62, .9],
      [.62, .34, .62],
      [.82, .12, .45],
      [.99, .3, .5]
    ];
    for (var j = 0; j < 4; j++) {
      final f = ferns[j];
      final x0 = W * (1 - .025 * j);
      final lv = <_Lf>[];
      final fx = W * (P ? f[0] + .06 : f[0]);
      final fl = math.sqrt(math.pow(fx - x0, 2) + math.pow(H + 8 - ty(f[1]), 2));
      final N = math.max(16, math.min(30, (fl / (U * .04)).round()));
      final lm = math.max(U * .072, fl * .1);
      for (var k = 0; k < N; k++) {
        final u = .08 + .9 * k / N;
        final ln = lm * math.pow(1 - u, .55) * (u < .22 ? .45 + 2.5 * u : 1);
        lv.add(_Lf(u: u, t: 'leaf', simple: true, len: ln, wid: .24, ang: -(1.3 - .5 * u), c1: '#6cc08c', g: .16));
        lv.add(_Lf(u: u, t: 'leaf', simple: true, len: ln, wid: .24, ang: 1.3 - .5 * u, c1: '#4fa572', g: .16));
      }
      final dur = R(3, 3.4);
      _part(_Part(k: 'stem', lay: 1, x: x0, tx: fx, ty: ty(f[1]), arch: f[2] * math.min(1, FB / (H * .5)), w0: U * .011, w1: U * .003, ts: 2.3 + j * .3, dur: dur, c0: '#1c5236', c1: '#3f8f60', sa: U * .014, lv: lv));
    }
    _part(_Part(k: 'stem', lay: 1, x: W * .5, tx: W * .5 + U * .012, ty: H + 8 - FB * .3, bend: U * .01, w0: U * .014, w1: U * .01, ts: 3.05, dur: 2.1, c0: '#3d8a5c', c1: '#8fdcae', sa: U * .008, lv: [
      _Lf(u: 1, t: 'coty', len: U * .075, ang: -.62, rel: true, c0: '#6fd39b', c1: '#c6f5d8', g: .38),
      _Lf(u: 1, t: 'coty', len: U * .07, ang: .62, rel: true, c0: '#5cc78b', c1: '#b4f0cb', g: .38),
    ]));
    // stabile Sortierung nach Ebene (wie Array.sort in JS)
    final back = PL.where((p) => p.lay == 0).toList(), front = PL.where((p) => p.lay == 1).toList();
    PL
      ..clear()
      ..addAll(back)
      ..addAll(front);
    for (var i = 0; i < 44; i++) {
      MO.add([R(-1, 1), _rnd(), R(.012, .035), R(.3, .8), R(0, 6.28), R(1, 2.6), R(.6, 1.7)]); // u y v w p tw r
    }
    for (var i = 0; i < 6; i++) {
      RY.add([R(-.75, .75), R(.03, .08), R(.025, .05), R(.12, .3), R(0, 6.28)]); // x w a v p
    }
    // Fenster mit Blick in den Garten
    final ww = math.min(W * .8, H * 1.2), wy0 = Y0 + 6;
    final wy1 = math.min(H * .91, wy0 + math.max(130.0, math.min((H - wy0) * .82, H * .42)));
    final wx0 = W / 2 - ww / 2, fr = math.max(6.0, U * .024);
    final ox = wx0 + fr, oy = wy0 + fr, ow = ww - 2 * fr, oh = wy1 - wy0 - 2 * fr;
    final cols = ow / oh > 2.3 ? 5 : (ow < 240 ? 1 : 3);
    final rowY = oy + oh * .55;
    final panes = <List<double>>[];
    for (var i = 0; i < cols; i++) {
      final px0 = ox + ow * i / cols, px1 = ox + ow * (i + 1) / cols;
      panes.add([px0, oy, px1, rowY]);
      panes.add([px0, rowY, px1, oy + oh]);
    }
    final Fx = ox - ow * .45, Fy = oy - oh * 1.4;
    final beams = <Map<String, dynamic>>[];
    for (final q in panes.where((q) => q[1] == oy)) {
      final a = [
        [q[0], q[1]],
        [q[2], q[1]],
        [q[2], q[3]],
        [q[0], q[3]]
      ];
      final b = a.map((v) => [Fx + (v[0] - Fx) * 1.85, Fy + (v[1] - Fy) * 1.85]).toList();
      beams.add({
        'h': _hull([...a, ...b]),
        'c0': [(q[0] + q[2]) / 2, (q[1] + q[3]) / 2],
        'c1': [Fx + ((q[0] + q[2]) / 2 - Fx) * 1.85, Fy + ((q[1] + q[3]) / 2 - Fy) * 1.85],
      });
    }
    WN = {'x0': wx0, 'y0': wy0, 'x1': wx0 + ww, 'y1': wy1, 'fr': fr, 'mu': math.max(4.0, fr * .62), 'ox': ox, 'oy': oy, 'ow': ow, 'oh': oh, 'cols': cols, 'rowY': rowY, 'beams': beams};
    // Gartenszene im Fenster
    final SW = math.min(ow, oh * 1.3), sx = ox + (ow - SW) / 2, sh = math.min(oh, SW * 1.05);
    final tr = <String, dynamic>{
      'tw0': math.max(9.0, SW * .07),
      'tk': [sx + SW * .79, oy + oh + 12, sx + SW * .745, oy + oh * .55, sx + SW * .7, oy + oh * .2, sx + SW * .72, oy - oh * .3],
      'br': [
        [sx + SW * .72, oy + sh * .34, sx + SW * .46, oy + sh * .12, sx + SW * .12, oy + sh * .2, math.max(4.0, SW * .03)],
        [sx + SW * .71, oy + sh * .14, sx + SW * .6, oy - sh * .04, sx + SW * .42, oy - sh * .14, math.max(3.0, SW * .022)],
        [sx + SW * .75, oy + sh * .5, sx + SW * .88, oy + sh * .4, sx + SW * 1.03, oy + sh * .44, math.max(3.0, SW * .022)],
      ],
    };
    final fol = <List<double>>[]; // x y r c p
    for (final c in const [
      [.84, -.02, .2],
      [.99, .2, .15],
      [.56, -.08, .15],
      [.13, .12, .1],
      [.29, .03, .08],
      [1.03, .5, .12],
      [.68, .05, .08],
      [.92, -.1, .14]
    ]) {
      for (var k = 0; k < 9; k++) {
        final aa = R(0, 6.28), dd = R(0, .75) * c[2] * SW;
        final r = c[2] * SW * R(.32, .55);
        final cc = (_rnd() * 3).floorToDouble();
        final p = R(0, 6.28);
        fol.add([sx + SW * c[0] + math.cos(aa) * dd, oy + sh * c[1] + math.sin(aa) * dd * .75, r, cc, p]);
      }
    }
    // stabil nach Farbe sortieren
    final fs = <List<double>>[for (var c = 0; c < 3; c++) ...fol.where((f) => f[3] == c)];
    tr['fol'] = fs;
    final far = <List<double>>[];
    final nf = math.max(2, (ow / 110).round());
    for (var k = 0; k < nf; k++) {
      final fx = ox + ow * (k + R(.25, .75)) / nf;
      far.add([fx, oh * R(.1, .18), oh * R(.05, .085)]);
    }
    tr['far'] = far;
    final tw = <List<double>>[];
    final br = tr['br'] as List<List<double>>;
    for (var bi = 0; bi < br.length; bi++) {
      final b = br[bi];
      for (final t in const [.3, .55, .8]) {
        final x0 = _qd(b[0], b[2], b[4], t), y0 = _qd(b[1], b[3], b[5], t);
        final a = -1.5708 + (bi == 2 ? .5 : -.25) + R(-.55, .55), l = SW * R(.07, .15);
        final xm = x0 + math.cos(a) * l * .5 + R(-.02, .02) * SW;
        tw.add([x0, y0, xm, y0 + math.sin(a) * l * .5, x0 + math.cos(a) * l, y0 + math.sin(a) * l, math.max(1.4, b[6] * .45)]);
      }
    }
    final tk = tr['tk'] as List<double>;
    for (var k = 0; k < 6; k++) {
      final tt0 = R(.72, .98);
      final tx0 = _cub(tk[0], tk[2], tk[4], tk[6], tt0), ty0 = _cub(tk[1], tk[3], tk[5], tk[7], tt0);
      final ta = -1.5708 + R(-.9, .9), tl = SW * R(.12, .22);
      tw.add([tx0, ty0, tx0 + math.cos(ta) * tl * .5, ty0 + math.sin(ta) * tl * .5 - SW * .02, tx0 + math.cos(ta) * tl, ty0 + math.sin(ta) * tl, math.max(1.6, (tr['tw0'] as double) * .18)]);
    }
    tr['tw'] = tw;
    final bl = <List<dynamic>>[];
    for (var k = 0; k < fs.length; k += 2) {
      final fb = fs[k];
      final x = fb[0] + R(-.6, .6) * fb[2], y = fb[1] + R(-.6, .4) * fb[2], r = SW * R(.008, .014);
      final c = _rnd() < .5 ? '#f8cfe0' : (_rnd() < .5 ? '#ffffff' : '#f2a9c6');
      bl.add([x, y, r, c]);
    }
    tr['bl'] = bl;
    TR = tr;
    SE = _sea[season] ?? _sea['summer']!;
    PT = [];
    final np = SE.pt == 'snow' ? (60 * math.min(1.8, ow / 300)).round() : (SE.pt.isNotEmpty ? (14 * math.min(1.8, ow / 300)).round() : 0);
    for (var k = 0; k < np; k++) {
      final x = _rnd(), y = _rnd();
      final v = SE.pt == 'snow' ? R(.05, .11) : R(.05, .09);
      final w = R(.6, 1.6), p = R(0, 6.28);
      final r = SE.pt == 'snow' ? R(.9, 2.3) : SW * R(.012, .02);
      final c = (_rnd() * 3).floorToDouble();
      final rs = R(-3, 3);
      PT.add([x, y, v, w, p, r, c, rs]);
    }
    final bq = br[0];
    List<double> bAt(double t) => [_qd(bq[0], bq[2], bq[4], t), _qd(bq[1], bq[3], bq[5], t)];
    final hp = bAt(.4), fw = math.max(11.0, math.min(SW * .055, 26.0));
    var rp = hp;
    final pw = ow / cols;
    for (var k = 40; k <= 95; k++) {
      final tq = bAt(k / 100);
      if (tq[0] <= hp[0] - math.min(pw, SW) * .3) {
        rp = tq;
        break;
      }
    }
    final sd = <List<double>>[];
    final fdL = math.max(6.0, sh * .05), fdH = math.max(30.0, math.min(sh * .22, fw * 3.6));
    for (var k = 0; k < 28; k++) {
      sd.add([_rnd(), _rnd()]);
    }
    FD = {'hx': hp[0], 'hy': hp[1], 'L': fdL, 'w': fw, 'h': fdH, 'sd': sd};
    WN['bs'] = math.max(19.0, math.min(SW * .1, 36.0));
    WN['sh'] = sh;
    BD = [
      _Bird('blau', 4.3, 9.5, 3.8, [sx - SW * .3, oy - sh * .12], [sx - SW * .35, oy - sh * .06], 'L', 1, .1),
      _Bird('rot', 5.4, 10.5, 5.5, [sx + SW * .95, oy - sh * .35], [sx + SW * 1.05, oy - sh * .3], [rp[0], rp[1] - bq[6] * .35], -1, .5),
      _Bird('kohl', 6.6, 8.7, 3.2, [sx + SW * .32, oy - sh * .3], [sx + SW * 1.1, oy - sh * .1], 'R', -1, .65),
    ];
    CL = [];
    final cw = math.min(ow, oh * 2) / ow;
    final ncl = math.max(3, (ow / 110).round());
    for (var k = 0; k < ncl; k++) {
      final cb = <List<double>>[];
      for (var i = 0; i < 4; i++) {
        final a = R(-.08, .08) * cw, b = R(-.02, .02), c = R(.04, .08) * cw;
        cb.add([a, b, c]);
      }
      CL.add({'x': R(0, 1.2), 'y': R(.08, .42), 'v': R(.006, .014), 'a': R(.35, .6), 'b': cb});
    }
    ST = [];
    for (var k = 0; k < 26; k++) {
      final x = _rnd(), y = _rnd();
      ST.add([x, y, R(.8, 1.6), R(.8, 2.2), R(0, 6.28)]);
    }
  }

  static List<List<double>> _hull(List<List<double>> pts) {
    pts = [...pts]..sort((a, b) => a[0] != b[0] ? a[0].compareTo(b[0]) : a[1].compareTo(b[1]));
    double cr(List<double> o, List<double> a, List<double> b) => (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0]);
    final lo = <List<double>>[], up = <List<double>>[];
    for (final p in pts) {
      while (lo.length >= 2 && cr(lo[lo.length - 2], lo[lo.length - 1], p) <= 0) {
        lo.removeLast();
      }
      lo.add(p);
    }
    for (var i = pts.length - 1; i >= 0; i--) {
      while (up.length >= 2 && cr(up[up.length - 2], up[up.length - 1], pts[i]) <= 0) {
        up.removeLast();
      }
      up.add(pts[i]);
    }
    up.removeLast();
    lo.removeLast();
    return [...lo, ...up];
  }

  // ───── Zeichenhilfen ─────
  static Paint _f(Color c, [bool add = false]) => Paint()
    ..color = c
    ..blendMode = add ? BlendMode.plus : BlendMode.srcOver;
  static Paint _s(Color c, double w, {bool round = false}) => Paint()
    ..style = PaintingStyle.stroke
    ..color = c
    ..strokeWidth = w
    ..strokeCap = round ? StrokeCap.round : StrokeCap.butt;
  static void _ell(Canvas c, double x, double y, double rx, double ry, double rot, Paint p) {
    if (rot == 0) {
      c.drawOval(Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2), p);
      return;
    }
    c.save();
    c.translate(x, y);
    c.rotate(rot);
    c.drawOval(Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2), p);
    c.restore();
  }

  void _qtaper(Canvas c, double x0, double y0, double cx, double cy, double x1, double y1, double w0, double w1, Paint p) {
    const n = 14;
    final L = <Offset>[], Rr = <Offset>[];
    for (var i = 0; i <= n; i++) {
      final t = i / n, m = 1 - t;
      final x = m * m * x0 + 2 * m * t * cx + t * t * x1, y = m * m * y0 + 2 * m * t * cy + t * t * y1;
      final dx = 2 * m * (cx - x0) + 2 * t * (x1 - cx), dy = 2 * m * (cy - y0) + 2 * t * (y1 - cy);
      var l = math.sqrt(dx * dx + dy * dy);
      if (l == 0) l = 1;
      final w = (w0 + (w1 - w0) * t) / 2;
      L.add(Offset(x - dy / l * w, y + dx / l * w));
      Rr.add(Offset(x + dy / l * w, y - dx / l * w));
    }
    c.drawPath(Path()..addPolygon([...L, ...Rr.reversed], true), p);
  }

  // ───── Garten draußen ─────
  void _tree(Canvas c, double T, double D) {
    final tk = TR['tk'] as List<double>, tw0 = TR['tw0'] as double;
    final tc = _mix('#050b07', '#5d4b3b', D), hc = _mix('#070d09', '#9a8470', D);
    const n = 16;
    final L = <Offset>[], Rr = <Offset>[];
    for (var i = 0; i <= n; i++) {
      final u = i / n, x = _cub(tk[0], tk[2], tk[4], tk[6], u), y = _cub(tk[1], tk[3], tk[5], tk[7], u), w = tw0 * (1 - .45 * u) / 2;
      L.add(Offset(x - w, y));
      Rr.add(Offset(x + w, y));
    }
    c.drawPath(Path()..addPolygon([...L, ...Rr.reversed], true), _f(tc));
    c.drawPath(Path()..addPolygon(L.map((o) => o.translate(1, 0)).toList(), false), _s(hc, math.max(1, tw0 * .14)));
    final tp = _f(tc);
    for (final b in TR['br'] as List<List<double>>) {
      _qtaper(c, b[0], b[1], b[2], b[3], b[4], b[5], b[6], b[6] * .3, tp);
    }
    for (final z in TR['tw'] as List<List<double>>) {
      _qtaper(c, z[0], z[1], z[2], z[3], z[4], z[5], z[6], z[6] * .25, tp);
    }
    if (SE.snow) {
      final col = _mix('#9aa6b2', '#fbfdff', D);
      for (final b in [...TR['br'] as List<List<double>>, ...TR['tw'] as List<List<double>>]) {
        c.drawPath(
            Path()
              ..moveTo(b[0], b[1] - b[6] * .42)
              ..quadraticBezierTo(b[2], b[3] - b[6] * .42, b[4], b[5] - b[6] * .2),
            _s(col, math.max(1.2, b[6] * .5), round: true));
      }
    }
    final fol = SE.fol;
    if (fol != null) {
      final pal = [_mix('#040a06', fol[0], D), _mix('#060d08', fol[1], D), _mix('#08110a', fol[2], D)];
      final fl = TR['fol'] as List<List<double>>;
      for (var i = 0; i < fl.length; i++) {
        final f = fl[i];
        if (SE.sparse && i % 4 == 1) continue;
        c.drawCircle(Offset(f[0], f[1]), f[2], _f(pal[f[3].toInt()]));
      }
      if (D > 0) {
        final hp = _f(_rgba(SE.hi!, .28 * D));
        for (var i = 0; i < fl.length; i++) {
          final f = fl[i];
          if (f[3] < 2 || (SE.sparse && i % 4 == 1)) continue;
          c.drawCircle(Offset(f[0] - f[2] * .3, f[1] - f[2] * .3), f[2] * .42, hp);
        }
      }
      if (SE.pt == 'petal') {
        for (final f in TR['bl'] as List<List<dynamic>>) {
          c.drawCircle(Offset(f[0] as double, f[1] as double), f[2] as double, _f(_hx(f[3] as String).withValues(alpha: .4 + .6 * D)));
        }
      }
    }
  }

  _BS? _bst(_Bird b, double T) {
    if (T < b.t0) return null;
    final tt = (T - b.t0) % b.per;
    const fi = .9, fo = .8;
    if (tt < fi) return _BS(0, tt / fi);
    if (tt < fi + b.stay) return _BS(1, (tt - fi) / b.stay, tt - fi);
    if (tt < fi + b.stay + fo) return _BS(2, (tt - fi - b.stay) / fo, tt - fi - b.stay);
    return null;
  }

  double _fang(double T) {
    var a = .035 * math.sin(T * 1.25);
    for (final b in BD) {
      if (b.to is! String) continue;
      final s = _bst(b, T);
      if (s == null) continue;
      final sd = b.to == 'L' ? 1 : -1;
      if (s.ph == 1 && s.ts < 1.6) a += sd * .09 * math.exp(-s.ts * 2.6) * math.sin(s.ts * 9);
      if (s.ph == 2 && s.ts < .8) a -= sd * .05 * math.exp(-s.ts * 3) * math.sin(s.ts * 9);
    }
    return a;
  }

  List<double> _perch(int side, double a) {
    final w = FD['w'] as double, bs = WN['bs'] as double;
    final py = (FD['L'] as double) + w * .42 + (FD['h'] as double) - w * .5, px = side * (w * .5 + bs * .52);
    final c = math.cos(a), s = math.sin(a);
    return [(FD['hx'] as double) + px * c - py * s, (FD['hy'] as double) + px * s + py * c];
  }

  void _feeder(Canvas c, double D, double a) {
    final w = FD['w'] as double, h = FD['h'] as double, top = FD['L'] as double, rb = top + w * .42, bot = rb + h, py = bot - w * .5;
    c.save();
    c.translate(FD['hx'] as double, FD['hy'] as double);
    c.rotate(a);
    c.drawLine(Offset.zero, Offset(0, top), _s(_mix('#0a0f0c', '#5d625e', D), 1));
    c.drawPath(
        Path()
          ..moveTo(-w * .74, rb)
          ..quadraticBezierTo(-w * .32, top + w * .04, 0, top)
          ..quadraticBezierTo(w * .32, top + w * .04, w * .74, rb)
          ..close(),
        _f(_mix('#0b1710', '#2f7a4c', D)));
    if (SE.snow) {
      c.drawPath(
          Path()
            ..moveTo(-w * .62, rb - w * .12)
            ..quadraticBezierTo(-w * .3, top - w * .12, 0, top - w * .14)
            ..quadraticBezierTo(w * .3, top - w * .12, w * .62, rb - w * .12)
            ..quadraticBezierTo(0, rb - w * .3, -w * .62, rb - w * .12)
            ..close(),
          _f(_mix('#9aa6b2', '#fbfdff', D)));
    }
    c.drawPath(
        Path()
          ..moveTo(-w * .6, rb - 1)
          ..quadraticBezierTo(-w * .28, top + w * .08, -w * .02, top + 1.5)
          ..lineTo(-w * .06, top + w * .14)
          ..quadraticBezierTo(-w * .3, top + w * .2, -w * .5, rb - 1)
          ..close(),
        _f(Color.fromRGBO(255, 255, 255, .08 + .25 * D)));
    c.drawRect(Rect.fromLTWH(-w / 2, rb, w, h), _f(_mix('#0e1a22', '#d9ecf2', D).withValues(alpha: .55)));
    c.drawRect(Rect.fromLTWH(-w / 2 + 1, rb + h * .26, w - 2, h * .74), _f(_mix('#120d08', '#c49553', D)));
    final sp = _f(_mix('#0a0704', '#7e5527', D));
    for (final s in FD['sd'] as List<List<double>>) {
      c.drawRect(Rect.fromLTWH(-w / 2 + 1.5 + s[0] * (w - 4), rb + h * (.28 + .7 * s[1]), 1.6, 1.6), sp);
    }
    c.drawRect(Rect.fromLTWH(-w * .34, rb + 2, w * .13, h - 4), _f(Color.fromRGBO(255, 255, 255, .06 + .26 * D)));
    c.drawRect(Rect.fromLTWH(-w / 2, rb, w, h), _s(Color.fromRGBO(255, 255, 255, .1 + .3 * D), 1));
    final hole = _f(const Color(0xFF1A120A));
    c.drawCircle(Offset(-w * .5, py - w * .2), w * .13, hole);
    c.drawCircle(Offset(w * .5, py - w * .2), w * .13, hole);
    final pl = w * .5 + (WN['bs'] as double) * .72;
    final pp = _s(_mix('#0b0806', '#7a5a3a', D), math.max(1.4, w * .09), round: true);
    c.drawLine(Offset(-w * .5, py), Offset(-pl, py), pp);
    c.drawLine(Offset(w * .5, py), Offset(pl, py), pp);
    _ell(c, 0, bot + w * .05, w * .8, w * .16, 0, _f(_mix('#0b1710', '#2f7a4c', D)));
    c.restore();
  }

  static const _bk = {
    'blau': ['#80a04e', '#f2d34c', '#4a86c8', '#4a86c8', '#f4f6f2', '#4a86c8'],
    'kohl': ['#6e8e48', '#f0cf3e', '#5f7f90', '#4f6572', '#14191d', '#f6f6f2'],
    'rot': ['#8c6c4e', '#ece5d8', '#7a5c42', '#7a5c42', '#8c6c4e', '#e47b36'],
  };

  void _drawBird(Canvas c, String k, double x, double y, double s, int face, bool fly, double fl, double pk, double D) {
    final col = _bk[k]!, f = .3 + .7 * D;
    Color C(String h) => _dk(h, f);
    const hx0 = .12, hy0 = -.08;
    c.save();
    c.translate(x, y);
    c.scale(face * s, s);
    if (!fly) {
      final lp = _s(C('#4a4440'), .05, round: true);
      c.drawLine(const Offset(-.02, -.16), const Offset(-.05, 0), lp);
      c.drawLine(const Offset(.08, -.16), const Offset(.08, 0), lp);
    }
    final tilt = fly ? 0.0 : -.18;
    c.drawPath(Path()..addPolygon([const Offset(-.3, -.3), Offset(-.82, fly ? -.3 : -.16), Offset(-.78, fly ? -.42 : -.3), const Offset(-.28, -.44)], true), _f(C(col[3])));
    _ell(c, 0, -.36, .4, .25, tilt, _f(C(col[0])));
    _ell(c, .06, -.28, .29, .16, tilt, _f(C(col[1])));
    if (k == 'kohl') c.drawLine(const Offset(.2, -.36), const Offset(.02, -.16), _s(C('#14191d'), .06, round: true));
    if (k == 'rot') _ell(c, .24, -.4, .19, .17, -.3, _f(C(col[5])));
    c.save();
    c.translate(.24, -.47);
    c.rotate(.6 * pk);
    c.translate(.1 * pk, 0);
    c.drawCircle(const Offset(hx0, hy0), .17, _f(C(col[4])));
    if (k == 'blau') {
      c.drawPath(Path()..addArc(Rect.fromCircle(center: const Offset(hx0, hy0), radius: .17), 3.35, 6.05 - 3.35)..close(), _f(C(col[5])));
      c.drawLine(const Offset(hx0 + .17, hy0 + .01), const Offset(hx0 - .13, hy0 + .03), _s(C('#22314d'), .05, round: true));
    }
    if (k == 'kohl') _ell(c, hx0 + .01, hy0 + .05, .1, .065, 0, _f(C(col[5])));
    if (k == 'rot') c.drawCircle(const Offset(hx0 + .05, hy0 + .06), .11, _f(C(col[5])));
    c.drawPath(Path()..addPolygon(const [Offset(hx0 + .15, hy0 - .03), Offset(hx0 + .3, hy0 + .01), Offset(hx0 + .15, hy0 + .05)], true), _f(C('#3a3633')));
    c.drawCircle(const Offset(hx0 + .06, hy0 - .03), .035, _f(const Color(0xFF0B0B0B)));
    c.restore();
    final wp = _f(C(col[2]));
    if (fly) {
      c.save();
      c.translate(.02, -.44);
      c.rotate(-fl * 1.1);
      _ell(c, -.2, 0, .36, .11, 0, wp);
      c.restore();
    } else {
      _ell(c, -.06, -.4, .28, .13, -.22, wp);
    }
    c.restore();
  }

  void _birds(Canvas c, double T, double D, double a) {
    final sh = WN['sh'] as double;
    for (var i = 0; i < BD.length; i++) {
      final b = BD[i];
      final s = _bst(b, T);
      if (s == null) continue;
      double fl = 0, pk = 0, x, y;
      int face;
      final P = b.to == 'L' ? _perch(-1, a) : (b.to == 'R' ? _perch(1, a) : b.to as List<double>);
      final S = b.from, E = b.out;
      if (s.ph == 0) {
        final u = 1 - (1 - s.u) * (1 - s.u);
        final cx = (S[0] + P[0]) / 2, cy = math.min(S[1], P[1]) - sh * .14;
        x = _qd(S[0], cx, P[0], u);
        y = _qd(S[1], cy, P[1], u);
        face = P[0] >= S[0] ? 1 : -1;
        fl = s.u < .8 ? math.sin(T * 38 + i) : .85;
      } else if (s.ph == 2) {
        final u = s.u * s.u;
        final cx = (P[0] + E[0]) / 2, cy = math.min(P[1], E[1]) - sh * .12;
        x = _qd(P[0], cx, E[0], u);
        y = _qd(P[1], cy, E[1], u);
        face = E[0] >= P[0] ? 1 : -1;
        fl = math.sin(T * 38 + i);
      } else {
        x = P[0];
        y = P[1];
        face = b.face;
        if (b.to is String) {
          final q = (s.ts * 1.5 + b.off) % 1;
          pk = q < .3 ? math.sin(q / .3 * math.pi) : 0;
        } else {
          face = (s.ts / 1.6).floor() % 2 == 1 ? -b.face : b.face;
        }
      }
      _drawBird(c, b.k, x, y, WN['bs'] as double, face, s.ph != 1, fl, pk, D);
    }
  }

  void _skyA(Canvas c, double T, double D) {
    final ox = WN['ox'] as double, oy = WN['oy'] as double, ow = WN['ow'] as double, oh = WN['oh'] as double;
    final rect = Rect.fromLTWH(ox, oy, ow, oh);
    c.drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(Offset(0, oy), Offset(0, oy + oh), [
            _sky3('#07101f', '#3d5c8c', SE.sky[0], D),
            _sky3('#0d1a2e', '#d99a78', SE.sky[1], D),
            _sky3('#132238', '#f4c08a', SE.sky[2], D),
          ], const [0, .65, 1]));
    if (D < .45) {
      for (final st in ST) {
        c.drawRect(Rect.fromLTWH(ox + st[0] * ow, oy + st[1] * oh * .6, st[2], st[2]), _f(Color.fromRGBO(255, 255, 240, ((1 - D / .45) * (.4 + .5 * (math.sin(T * st[3] + st[4])).abs())).clamp(0, 1))));
      }
    }
    if (D > 0) {
      final cc = Offset(ox + ow * .04, oy - oh * .06);
      c.drawRect(
          rect,
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = ui.Gradient.radial(cc, ow * .6, [_rgba(SE.sun, (SE.snow ? .32 : .5) * D), _rgba(SE.sun, .16 * D), const Color(0x00000000)], const [0, .25, 1]));
    }
  }

  void _landB(Canvas c, double T, double D) {
    final ox = WN['ox'] as double, oy = WN['oy'] as double, ow = WN['ow'] as double, oh = WN['oh'] as double;
    final p1 = Path()..moveTo(ox, oy + oh);
    for (var i = 0; i <= 12; i++) {
      p1.lineTo(ox + ow * i / 12, oy + oh * (.72 + .06 * math.sin(i * 1.7)));
    }
    p1
      ..lineTo(ox + ow, oy + oh)
      ..close();
    c.drawPath(p1, _f(_mix('#0a1420', SE.hill, D)));
    final fp = _f(_mix('#09121a', SE.far, D));
    for (final ft in TR['far'] as List<List<double>>) {
      final fy = oy + oh * .8;
      c.drawRect(Rect.fromLTWH(ft[0] - 1, fy - ft[1], 2, ft[1]), fp);
      c.drawPath(
          Path()
            ..addOval(Rect.fromCircle(center: Offset(ft[0], fy - ft[1]), radius: ft[2]))
            ..addOval(Rect.fromCircle(center: Offset(ft[0] - ft[2] * .6, fy - ft[1] + ft[2] * .4), radius: ft[2] * .7))
            ..addOval(Rect.fromCircle(center: Offset(ft[0] + ft[2] * .6, fy - ft[1] + ft[2] * .35), radius: ft[2] * .75)),
          fp);
    }
    final p2 = Path()..moveTo(ox, oy + oh);
    for (var i = 0; i <= 16; i++) {
      p2.lineTo(ox + ow * i / 16, oy + oh * (.84 + .04 * math.sin(i * 2.3 + 1)));
    }
    p2
      ..lineTo(ox + ow, oy + oh)
      ..close();
    c.drawPath(p2, _f(_mix('#08110c', SE.hedge, D)));
    _tree(c, T, D);
    if (SE.snow) {
      final p3 = Path()..moveTo(ox, oy + oh);
      for (var i = 0; i <= 10; i++) {
        p3.lineTo(ox + ow * i / 10, oy + oh * (.955 - .018 * math.sin(i * 1.9)));
      }
      p3
        ..lineTo(ox + ow, oy + oh)
        ..close();
      c.drawPath(p3, _f(_mix('#8f9ba6', '#f6f9fc', D)));
    }
  }

  void _drift(Canvas c, double T, double D) {
    if (PT.isEmpty) return;
    final ox = WN['ox'] as double, oy = WN['oy'] as double, ow = WN['ow'] as double, oh = WN['oh'] as double;
    final k = SE.pt;
    for (final q in PT) {
      final y = oy + ((q[1] + T * q[2]) % 1.06 - .03) * oh;
      final x = ox + ((q[0] + math.sin(T * q[3] * .5 + q[4]) * .03 + (k == 'snow' ? 0 : T * .012)) % 1) * ow;
      if (k == 'snow') {
        c.drawCircle(Offset(x, y), q[5], _f(Color.fromRGBO(255, 255, 255, .45 + .45 * D)));
      } else {
        c.save();
        c.translate(x, y);
        c.rotate(q[4] + T * q[7] * .6);
        c.scale(1, .45 + .4 * (math.sin(T * q[3] + q[4])).abs());
        final col = k == 'leaf' ? _mix('#120a05', const ['#c0502a', '#d98a2e', '#e8b840'][q[6].toInt()], D) : _mix('#140d10', const ['#f8cfe0', '#ffffff', '#f2a9c6'][q[6].toInt()], D);
        _ell(c, 0, 0, q[5], q[5] * .55, 0, _f(col));
        c.restore();
      }
    }
  }

  void _clouds(Canvas c, double T, double D) {
    final ox = WN['ox'] as double, oy = WN['oy'] as double, ow = WN['ow'] as double, oh = WN['oh'] as double;
    for (final cl in CL) {
      final cx = ox + (((cl['x'] as double) + T * (cl['v'] as double)) % 1.4 - .2) * ow, cy = oy + (cl['y'] as double) * oh;
      final p = _f(Color.fromRGBO(255, 255, 255, (cl['a'] as double) * D));
      for (final b in cl['b'] as List<List<double>>) {
        _ell(c, cx + b[0] * ow, cy + b[1] * oh, b[2] * ow, b[2] * ow * .5, 0, p);
      }
    }
  }

  /// Blick aus dem Fenster (Himmel, Wolken, Baum, Futtersilo, Vögel, Flocken)
  void outside(Canvas c, double T, double D, double BT) {
    final ox = WN['ox'] as double, oy = WN['oy'] as double, ow = WN['ow'] as double, oh = WN['oh'] as double;
    c.save();
    c.clipRect(Rect.fromLTWH(ox, oy, ow, oh));
    if (D >= 1) {
      if (_oca == null) {
        final r1 = ui.PictureRecorder();
        _skyA(Canvas(r1), T, 1);
        _oca = r1.endRecording();
        final r2 = ui.PictureRecorder();
        _landB(Canvas(r2), T, 1);
        _ocb = r2.endRecording();
      }
      c.drawPicture(_oca!);
      _clouds(c, T, D);
      c.drawPicture(_ocb!);
    } else {
      _skyA(c, T, D);
      _clouds(c, T, D);
      _landB(c, T, D);
    }
    final a = _fang(BT);
    _feeder(c, D, a);
    _birds(c, BT, D, a);
    _drift(c, T, D);
    c.drawRect(
        Rect.fromLTWH(ox, oy, ow, oh),
        Paint()
          ..shader = ui.Gradient.linear(Offset(ox, oy), Offset(ox + ow, oy + oh), [const Color(0x00FFFFFF), Color.fromRGBO(255, 255, 255, .04 + .05 * D), const Color(0x00FFFFFF)], const [0, .42, .5]));
    c.restore();
  }

  void _winFrame(Canvas c, double D, double I) {
    final x0 = WN['x0'] as double, y0 = WN['y0'] as double, x1 = WN['x1'] as double, y1 = WN['y1'] as double, fr = WN['fr'] as double, mu = WN['mu'] as double;
    final ox = WN['ox'] as double, oy = WN['oy'] as double, ow = WN['ow'] as double, oh = WN['oh'] as double, cols = WN['cols'] as int;
    final v = math.min(1.0, D * .9 + I * .12);
    final fp = _f(_mix('#121a16', '#aab4ac', v));
    c.drawRect(Rect.fromLTWH(x0, y0, x1 - x0, fr), fp);
    c.drawRect(Rect.fromLTWH(x0, y1 - fr, x1 - x0, fr), fp);
    c.drawRect(Rect.fromLTWH(x0, y0, fr, y1 - y0), fp);
    c.drawRect(Rect.fromLTWH(x1 - fr, y0, fr, y1 - y0), fp);
    for (var i = 1; i < cols; i++) {
      final x = ox + ow * i / cols;
      c.drawRect(Rect.fromLTWH(x - mu / 2, oy, mu, oh), fp);
    }
    c.drawRect(Rect.fromLTWH(ox, (WN['rowY'] as double) - mu / 2, ow, mu), fp);
    c.drawRect(Rect.fromLTWH(ox + .5, oy + .5, ow - 1, oh - 1), _s(_mix('#0b100e', '#7d877f', D), 1));
    final sx0 = x0 - fr * 1.6, sx1 = x1 + fr * 1.6, sy = y1, st = math.max(7.0, fr * 1.2);
    c.drawRect(Rect.fromLTWH(sx0, sy - 2, sx1 - sx0, st * .45), _f(_mix('#141c18', '#ddd6c6', v)));
    c.drawRect(Rect.fromLTWH(sx0, sy - 2 + st * .45, sx1 - sx0, st * .6), _f(_mix('#0c120f', '#8f897c', v)));
    c.drawRect(Rect.fromLTWH(sx0, sy + st, sx1 - sx0, st * 2.4), Paint()..shader = ui.Gradient.linear(Offset(0, sy + st), Offset(0, sy + st * 3.4), const [Color(0x59000000), Color(0x00000000)]));
  }

  void _winHalo(Canvas c, double D) {
    if (D <= 0) return;
    final x0 = WN['x0'] as double, y0 = WN['y0'] as double, x1 = WN['x1'] as double, y1 = WN['y1'] as double;
    final cx = (x0 + x1) / 2, cy = (y0 + y1) / 2, rr = math.max(x1 - x0, y1 - y0);
    c.drawRect(
        Rect.fromLTWH(cx - rr, cy - rr, 2 * rr, 2 * rr),
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.radial(Offset(cx, cy), rr, [_rgba(SE.sun, .22 * D), Color.fromRGBO(214, 232, 210, .09 * D), const Color(0x00000000)], const [0, .55, 1]));
  }

  void _winLight(Canvas c, double D) {
    if (D <= 0) return;
    for (final b in WN['beams'] as List<Map<String, dynamic>>) {
      final h = b['h'] as List<List<double>>, c0 = b['c0'] as List<double>, c1 = b['c1'] as List<double>;
      c.drawPath(
          Path()..addPolygon([for (final p in h) Offset(p[0], p[1])], true),
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = ui.Gradient.linear(Offset(c0[0], c0[1]), Offset(c1[0], c1[1]), [_rgba(SE.sun, .07 * D), _rgba(SE.sun, 0)]));
    }
  }

  // ───── Pflanzen ─────
  static double _monH(double f) => .98 * math.sin(math.pi * (.35 + .65 * (f - .08) / .92));
  static void _monSide(Path p, double len, double wid, double s, List<List<double>> nt, bool back) {
    final pts = <List<double>>[];
    for (var f = .08; f <= 1.0001; f += .02) {
      var hit = -1;
      for (var i = 0; i < nt.length; i++) {
        if ((f - nt[i][0]).abs() < .0101) hit = i;
      }
      if (hit >= 0) {
        final n = nt[hit][0], d = nt[hit][1];
        pts.add([n - .016, _monH(n - .016)]);
        pts.add([n - .07, d]);
        pts.add([n - .05, d - .02]);
        pts.add([n + .018, _monH(n + .018)]);
      } else {
        pts.add([f, f > .995 ? 0 : _monH(f)]);
      }
    }
    final list = back ? pts.reversed : pts;
    for (final q in list) {
      p.lineTo(q[0] * len, s * q[1] * wid);
    }
  }

  static Path _monPath(double len, double wid) {
    final p = Path()
      ..moveTo(0, 0)
      ..cubicTo(-len * .15, -wid * .3, -len * .13, -wid * .82, len * .08, -wid * _monH(.08));
    _monSide(p, len, wid, -1, const [
      [.2, .36],
      [.38, .27],
      [.56, .33],
      [.74, .42]
    ], false);
    _monSide(p, len, wid, 1, const [
      [.24, .3],
      [.42, .36],
      [.6, .28],
      [.78, .45]
    ], true);
    p
      ..cubicTo(-len * .13, wid * .82, -len * .15, wid * .3, 0, 0)
      ..close();
    return p;
  }

  static Path _leafPath(double len, double wid) => Path()
    ..moveTo(0, 0)
    ..cubicTo(len * .22, -wid, len * .7, -wid * .85, len, 0)
    ..cubicTo(len * .7, wid * .85, len * .22, wid, 0, 0)
    ..close();

  void _drawLeaf(Canvas c, _Lf lf, double x, double y, double ang, double sx, double sy, double I, double alpha) {
    final len = lf.len;
    c.save();
    c.translate(x, y);
    c.rotate(ang);
    c.scale(math.max(.01, sx), math.max(.01, sy));
    if (lf.t == 'round') {
      final r = len;
      c.drawOval(
          Rect.fromCenter(center: Offset(r * .15, 0), width: r * 2, height: r * 1.44),
          Paint()
            ..shader = ui.Gradient.radial(Offset(r * .15, 0), r, [_hx(lf.c1).withValues(alpha: alpha), _hx(lf.c0).withValues(alpha: alpha)], const [0, 1], TileMode.clamp, null, Offset(r * .1, -r * .25), r * .08));
      c.drawCircle(Offset(r * .15, 0), r * .12, _f(Color.fromRGBO(220, 250, 230, .35 * alpha)));
      c.restore();
      return;
    }
    final wid = lf.t == 'mon' ? len * .5 : (lf.t == 'coty' ? len * .42 : len * (lf.wid ?? .3));
    final path = lf.t == 'mon' ? _monPath(len, wid) : _leafPath(len, wid);
    if (lf.simple) {
      c.drawPath(path, _f(_hx(lf.c1).withValues(alpha: alpha)));
      c.restore();
      return;
    }
    c.drawPath(path, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(len, 0), [_hx(lf.c0).withValues(alpha: alpha), _hx(lf.c1).withValues(alpha: alpha)]));
    c.drawPath(path, _s(Color.fromRGBO(255, 238, 205, .16 * I * alpha), 1 / math.max(.3, sy)));
    c.drawLine(Offset.zero, Offset(len * .9, 0), _s(Color.fromRGBO(205, 240, 215, .3 * alpha), math.max(.6, len * .018)));
    if (lf.t == 'mon') {
      final vp = _s(Color.fromRGBO(205, 240, 215, .16 * alpha), math.max(.6, len * .01));
      for (final f in const [.26, .42, .58, .74]) {
        for (var sd = -1; sd <= 1; sd += 2) {
          c.drawPath(
              Path()
                ..moveTo(len * (f - .06), 0)
                ..quadraticBezierTo(len * f, sd * wid * .3, len * (f + .02), sd * wid * _monH(f) * .86),
              vp);
        }
      }
    }
    c.restore();
  }

  void _plants(Canvas c, double T, double I) {
    for (final e in PL) {
      final lin = (T - e.ts) / e.dur;
      final p = _eo(lin);
      if (p <= 0) continue;
      final al = e.lay == 1 ? 1.0 : .6 + .3 * DL;
      final amp = e.sa * p * math.sin(T * e.f + e.ph);
      final n = math.max(3, (26 * p).ceil());
      final pts = <List<double>>[];
      for (var j = 0; j <= n; j++) {
        final t = p * j / n;
        pts.add([_cub(e.x0, e.x1, e.x2, e.x3, t) + amp * t * t, _cub(e.y0, e.y1, e.y2, e.y3, t), t]);
      }
      final Lp = <Offset>[], Rp = <Offset>[];
      for (var j = 0; j <= n; j++) {
        final a = pts[math.max(0, j - 1)], b = pts[math.min(n, j + 1)];
        final dx = b[0] - a[0], dy = b[1] - a[1];
        var l = math.sqrt(dx * dx + dy * dy);
        if (l == 0) l = 1;
        final t = pts[j][2];
        var w = (e.w0 + (e.w1 - e.w0) * t) / 2;
        if (j == n) w = e.k == 'blade' ? 0 : w * .8;
        Lp.add(Offset(pts[j][0] - dy / l * w, pts[j][1] + dx / l * w));
        Rp.add(Offset(pts[j][0] + dy / l * w, pts[j][1] - dx / l * w));
      }
      final body = Path()..addPolygon([...Lp, ...Rp.reversed], true);
      c.drawPath(body, Paint()..shader = ui.Gradient.linear(Offset(pts[0][0], pts[0][1]), Offset(pts[n][0], pts[n][1]), [_hx(e.c0).withValues(alpha: al), _hx(e.c1).withValues(alpha: al)]));
      if (e.band) {
        final bp = _s(Color.fromRGBO(200, 236, 190, .16 * al), math.max(1, U * .006));
        for (var bt = .14; bt < p - .04; bt += .11) {
          final j = (bt / p * n).round();
          c.drawPath(
              Path()
                ..moveTo(Lp[j].dx, Lp[j].dy)
                ..quadraticBezierTo(pts[j][0], pts[j][1] + U * .012, Rp[j].dx, Rp[j].dy),
              bp);
        }
        c.drawPath(body, _s(Color.fromRGBO(214, 214, 120, .38 * al), 1.1));
      }
      c.drawPath(Path()..addPolygon(Lp, false), _s(Color.fromRGBO(255, 238, 205, ((.13 * I + .2 * DL) * al).clamp(0, 1)), 1));
      for (var j = 0; j < e.lv.length; j++) {
        final lf = e.lv[j];
        final lu = 1 - math.pow(1 - math.min(lf.u, .999), 1 / 3);
        if (lin < lu) continue;
        final lp = (lin - lu) / lf.g, u = lf.u;
        final x = _cub(e.x0, e.x1, e.x2, e.x3, u) + amp * u * u, y = _cub(e.y0, e.y1, e.y2, e.y3, u);
        final u1 = math.max(0.0, u - .02), u2 = math.min(1.0, u + .02);
        final ta = math.atan2(_cub(e.y0, e.y1, e.y2, e.y3, u2) - _cub(e.y0, e.y1, e.y2, e.y3, u1), _cub(e.x0, e.x1, e.x2, e.x3, u2) - _cub(e.x0, e.x1, e.x2, e.x3, u1));
        var fin = lf.abs ? lf.ang : ta + lf.ang;
        final fl = .05 * p * math.sin(T * 1.6 + e.ph + j);
        if (lf.rel) fin = -1.5708 + lf.ang;
        final an = ta + (fin - ta) * _ez(lp * 1.1) + fl;
        _drawLeaf(c, lf, x, y, an, _eb(lp), lf.t == 'mon' ? _ez((lp - .12) / .88) : _ez(lp * 1.25), I, al);
      }
    }
  }

  void _cone(Canvas c, double I, double cy, {bool one = false}) {
    final y1 = H * 1.08, hw0 = LM['sw']! * .36, hw1 = math.max(W * .7, H * .42);
    for (var k = one ? 1 : 0; k < (one ? 2 : 3); k++) {
      final f = const [1, .72, .46][k], al = const [.045, .055, .065][k] * I;
      c.drawPath(
          Path()..addPolygon([Offset(-hw0 * f, cy), Offset(hw0 * f, cy), Offset(hw1 * f, y1), Offset(-hw1 * f, y1)], true),
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = ui.Gradient.linear(Offset(0, cy), Offset(0, y1), [Color.fromRGBO(255, 238, 200, (al * 2.4).clamp(0, 1)), Color.fromRGBO(236, 236, 190, al), const Color.fromRGBO(200, 230, 180, 0)], const [0, .4, 1]));
    }
  }

  static double lit(double T) {
    if (T < .75) return 0;
    if (T < .83) return .8;
    if (T < .92) return .06;
    if (T < .99) return .55;
    if (T < 1.08) return .1;
    return _ez((T - 1.08) / .6) * (1 + .02 * math.sin(T * 7.1) + .012 * math.sin(T * 19.3));
  }

  static double dl(double T) => _ez((T - 1.35) / 2.6);

  /// ganze Szene zeichnen (T in Sekunden seit Start)
  void paint(Canvas c, double T, {GardenScene? prev, double prevA = 0}) {
    final I = lit(T), D = dl(T);
    final ang = T > 1.3 ? .022 * math.sin((T - 1.3) * 1.15) * _ez((T - 1.3) / 1.2) : 0.0;
    final ax = W / 2, cy = LM['cy']!, bx = ax + math.sin(ang) * cy, by = math.cos(ang) * cy;
    DL = D;
    c.drawRect(Rect.fromLTWH(0, 0, W, H), Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, H), [_mix('#040c08', '#17241d', D * .85), _mix('#030906', '#25352c', D * .85), _mix('#010302', '#121a16', D * .85)], const [0, .6, 1]));
    if (I > 0) {
      c.drawRect(
          Rect.fromLTWH(0, 0, W, H),
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = ui.Gradient.radial(Offset(bx, by), math.max(W, H) * .95, [Color.fromRGBO(255, 236, 196, (.4 * I).clamp(0, 1)), Color.fromRGBO(214, 226, 170, (.19 * I).clamp(0, 1)), Color.fromRGBO(52, 112, 76, (.1 * I).clamp(0, 1)), const Color(0x00000000)], const [0, .16, .5, 1]));
      c.save();
      c.translate(ax, 0);
      c.rotate(-ang);
      final y1 = H * 1.08, hw0 = LM['sw']! * .36, hw1 = math.max(W * .7, H * .42);
      _cone(c, I, cy);
      for (final r in RY) {
        final xb = r[0] * hw1 + math.sin(T * r[3] + r[4]) * W * .03, wb = r[1] * hw1;
        c.drawPath(
            Path()..addPolygon([Offset(r[0] * hw0 * .5, cy), Offset(xb - wb, y1), Offset(xb + wb, y1)], true),
            Paint()
              ..blendMode = BlendMode.plus
              ..shader = ui.Gradient.linear(Offset(0, cy), Offset(0, y1), [Color.fromRGBO(255, 240, 205, (r[2] * I).clamp(0, 1)), const Color.fromRGBO(255, 240, 205, 0)]));
      }
      // schwebende Lichtpunkte im Lichtkegel
      for (final m in MO) {
        var yy = (m[1] - T * m[2]) % 1;
        if (yy < 0) yy += 1;
        final ly = cy + yy * (y1 - cy), hw = hw0 + (hw1 - hw0) * yy, lx = m[0] * hw * .85 + math.sin(T * m[3] + m[4]) * U * .02;
        final ma = I * (.25 + .5 * (.5 + .5 * math.sin(T * m[5] + m[4]))) * (1 - m[0].abs()) * (1 - yy * .65);
        if (ma < .02) continue;
        c.drawCircle(Offset(lx, ly), m[6], _f(Color.fromRGBO(255, 240, 205, ma.clamp(0, 1)), true));
      }
      c.restore();
    }
    _winHalo(c, D);
    outside(c, T, D, T >= 19.9 ? 7.8 : T);
    if (prev != null && prevA > 0) {
      // Überblendung beim Wechsel der Jahreszeit
      final ox = WN['ox'] as double, oy = WN['oy'] as double, ow = WN['ow'] as double, oh = WN['oh'] as double;
      c.saveLayer(Rect.fromLTWH(ox, oy, ow, oh), Paint()..color = Color.fromRGBO(0, 0, 0, prevA));
      prev.outside(c, T, D, T >= 19.9 ? 7.8 : T);
      c.restore();
    }
    _winFrame(c, D, I);
    _winLight(c, D);
    if (I > 0) {
      c.save();
      c.translate(ax, 0);
      c.rotate(-ang);
      _cone(c, I * .9, cy, one: true);
      c.restore();
    }
    _plants(c, T, I);
    c.drawRect(Rect.fromLTWH(0, H * .8, W, H * .2), Paint()..shader = ui.Gradient.linear(Offset(0, H * .8), Offset(0, H), [const Color.fromRGBO(1, 4, 2, 0), Color.fromRGBO(1, 4, 2, .78 - .3 * D)]));
    // Lampe
    final sw = LM['sw']!, sh = LM['sh']!, c0 = LM['cl']!;
    c.save();
    c.translate(ax, 0);
    c.rotate(-ang);
    c.drawLine(const Offset(0, -2), Offset(0, c0), _s(const Color.fromRGBO(150, 175, 160, .4), 1.4));
    c.drawPath(
        Path()
          ..moveTo(-sw * .09, c0)
          ..cubicTo(-sw * .12, c0 + sh * .38, -sw * .5, c0 + sh * .5, -sw * .5, c0 + sh)
          ..lineTo(sw * .5, c0 + sh)
          ..cubicTo(sw * .5, c0 + sh * .5, sw * .12, c0 + sh * .38, sw * .09, c0)
          ..close(),
        Paint()..shader = ui.Gradient.linear(Offset(-sw / 2, 0), Offset(sw / 2, 0), const [Color(0xFF07110C), Color(0xFF1F3A2C), Color(0xFF152A20), Color(0xFF050B08)], const [0, .42, .6, 1]));
    c.drawRect(Rect.fromLTWH(-sw * .07, c0 - 4, sw * .14, 6), _f(const Color(0xFF1A2E23)));
    c.drawLine(Offset(-sw * .5, c0 + sh), Offset(sw * .5, c0 + sh), _s(Color.fromRGBO(255, 226, 170, (.12 + .55 * I).clamp(0, 1)), 1.3));
    c.drawPath(Path()..addArc(Rect.fromCenter(center: Offset(0, c0 + sh), width: sw * .4, height: sw * .17), 0, math.pi), _f(I > .03 ? Color.fromRGBO(255, 246, 222, (.3 + .7 * I).clamp(0, 1)) : const Color.fromRGBO(60, 72, 66, .7)));
    c.restore();
    if (I > 0) {
      final cc = Offset(bx, by + sw * .04);
      c.drawRect(
          Rect.fromCenter(center: Offset(bx, by), width: sw * 2.4, height: sw * 2.4),
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = ui.Gradient.radial(cc, sw * 1.15, [Color.fromRGBO(255, 248, 228, (.85 * I).clamp(0, 1)), Color.fromRGBO(255, 226, 165, (.32 * I).clamp(0, 1)), const Color(0x00000000)], const [0, .22, 1]));
    }
    // Vignette (wie #splash::after)
    c.drawRect(
        Rect.fromLTWH(0, 0, W, H),
        Paint()
          ..shader = ui.Gradient.radial(Offset(W / 2, H * .28), math.sqrt(W * W + H * H) * .5, const [Color(0x00000000), Color(0x00000000), Color(0x4D000000), Color(0xA6000000)], const [0, .42, .78, 1]));
  }
}

class GardenPainter extends CustomPainter {
  GardenPainter({required this.scene, required this.t, this.prev, this.prevA = 0});
  final GardenScene scene;
  final double t;
  final GardenScene? prev;
  final double prevA;
  @override
  void paint(Canvas canvas, Size size) => scene.paint(canvas, t, prev: prev, prevA: prevA);
  @override
  bool shouldRepaint(covariant GardenPainter o) => true;
}

// ───────────────────────── Startbildschirm „Blätter“: zwei wiegende Pflanzen unten links und rechts ─────────────────────────
class LeafPlantPainter extends CustomPainter {
  LeafPlantPainter(this.t);
  final double t;

  static final ui.Picture _pic = () {
    final r = ui.PictureRecorder();
    final c = Canvas(r);
    final st = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF3B8A5C);
    c.drawPath(
        Path()
          ..moveTo(70, 420)
          ..cubicTo(80, 320, 120, 230, 210, 140),
        st..strokeWidth = 5);
    c.drawPath(
        Path()
          ..moveTo(70, 420)
          ..cubicTo(40, 340, 20, 280, 30, 200),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 4
          ..color = const Color(0xFF3B8A5C));
    final leaf = Path()
      ..moveTo(0, 0)
      ..cubicTo(22, -30, 74, -40, 116, -8)
      ..cubicTo(84, 24, 32, 26, 0, 0)
      ..close();
    final vein = Path()
      ..moveTo(4, -1)
      ..cubicTo(40, -9, 76, -11, 108, -8);
    // Verlauf objectBoundingBox (Blatt: x 0..116, y ca. -32..18)
    final lp = Paint()..shader = ui.Gradient.linear(const Offset(0, -32), const Offset(116, 18), const [Color(0xFF58B583), Color(0xFF1D6847)]);
    final vp = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0x59C4ECD5);
    for (final u in const [
      [76.0, 350.0, -20.0, 1.1],
      [76.0, 350.0, -160.0, .9],
      [100.0, 290.0, -30.0, 1.0],
      [112.0, 262.0, -150.0, .85],
      [140.0, 235.0, -45.0, 1.05],
      [130.0, 240.0, -168.0, .8],
      [210.0, 140.0, -70.0, .9],
      [40.0, 330.0, -120.0, .8],
      [28.0, 250.0, -100.0, .7],
      [30.0, 200.0, -90.0, .6],
    ]) {
      c.save();
      c.translate(u[0], u[1]);
      c.rotate(u[2] * math.pi / 180);
      c.scale(u[3]);
      c.drawPath(leaf, lp);
      c.drawPath(vein, vp);
      c.restore();
    }
    return r.endRecording();
  }();

  // CSS: sway 7s ease-in-out infinite, rotate(-4deg) → 6deg → -4deg, Drehpunkt 20 % / 100 %
  static double _sway(double t) {
    final p = (t % 7) / 7;
    final f = p < .5 ? p * 2 : (1 - p) * 2;
    final e = f < .5 ? 2 * f * f : 1 - math.pow(-2 * f + 2, 2).toDouble() / 2;
    return (-4 + 10 * e) * math.pi / 180;
  }

  /// CSS radial-gradient(ellipse at cx cy, …) mit farthest-corner
  static void _ellGrad(Canvas c, Size size, double cx, double cy, List<Color> cols, List<double> stops) {
    final w = size.width, h = size.height;
    final px = cx * w, py = cy * h;
    final dx = math.max(px, w - px), dy = math.max(py, h - py);
    final rx = dx * math.sqrt2, ry = dy * math.sqrt2;
    c.save();
    c.translate(px, py);
    c.scale(1, ry / rx);
    c.drawRect(Rect.fromCenter(center: Offset.zero, width: rx * 2, height: rx * 2), Paint()..shader = ui.Gradient.radial(Offset.zero, rx, cols, stops));
    c.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    _ellGrad(canvas, size, .5, .46, const [Color(0xFF1C4A37), Color(0xFF10301F), Color(0xFF071612), Color(0xFF020605)], const [0, .34, .66, 1]);
    void plant(double width, double left, bool mirror, double delay) {
      final s = width / 400, hh = 420 * s;
      final ox = mirror ? w + 24 - width : left;
      final oy = h + 10 - hh;
      canvas.save();
      canvas.translate(ox + width * .2 * (mirror ? -1 : 1) + (mirror ? width : 0), oy + hh);
      canvas.rotate(_sway(t + delay) * (mirror ? -1 : 1));
      canvas.translate(-(width * .2 * (mirror ? -1 : 1) + (mirror ? width : 0)), -hh);
      if (mirror) {
        canvas.translate(width, 0);
        canvas.scale(-1, 1);
      }
      canvas.scale(s);
      canvas.saveLayer(null, Paint()..color = const Color(0x99000000));
      canvas.drawPicture(_pic);
      canvas.restore();
      canvas.restore();
    }

    plant(math.min(w * .54, 400), -24, false, 0);
    plant(math.min(w * .4, 300), 0, true, 3);
    _ellGrad(canvas, size, .5, .5, const [Color(0x00000000), Color(0x00000000), Color(0x8C000000), Color(0xE0000000)], const [0, .36, .76, 1]);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant LeafPlantPainter o) => o.t != t;
}
