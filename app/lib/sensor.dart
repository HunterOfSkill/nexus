import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'store.dart';

/// Pflanzen-Feuchtigkeitssensoren (Home Assistant → Firebase → Nexus) – 1:1 wie auf der Webseite, nur für den Besitzer.
/// Home Assistant schreibt alle 10 Minuten in users/<uid>/sensorfeed/<geheime ID>:
///   s.<Sensor> = {m: Feuchte %, n: Name, at: Zeit ms, b: Akku %, t: Temperatur °C}
///   w.<Sensor> = Zeitpunkt „gegossen erkannt“
///   h.<Sensor>.k<Platz> = Zeitfenster*1000 + Feuchte (alle 2 Std., 14 Tage)
class SensorFeed {
  SensorFeed(this.s, this.w, this.h);
  final Map<String, Map<String, dynamic>> s;
  final Map<String, num> w;
  final Map<String, Map<String, dynamic>> h;

  static SensorFeed? pick(List<Map<String, dynamic>> docs) {
    Map<String, dynamic>? best;
    for (final d in docs) {
      if (best == null || ((d['created'] as num?) ?? 0) > ((best['created'] as num?) ?? 0)) best = d;
    }
    if (best == null) return null;
    Map<String, Map<String, dynamic>> mm(dynamic v) {
      final out = <String, Map<String, dynamic>>{};
      if (v is Map) {
        v.forEach((k, x) {
          if (x is Map) out['$k'] = x.map((a, b) => MapEntry('$a', b));
        });
      }
      return out;
    }

    final w = <String, num>{};
    final wr = best['w'];
    if (wr is Map) {
      wr.forEach((k, v) {
        final n = v is num ? v : num.tryParse('$v');
        if (n != null) w['$k'] = n;
      });
    }
    return SensorFeed(mm(best['s']), w, mm(best['h']));
  }
}

class Sensors extends ChangeNotifier {
  SensorFeed? feed;
  bool enabled = false; // nur Besitzer, mit Konto, nicht in der Demo

  bool get on => enabled && feed != null;

  void setFeed(SensorFeed? f) {
    feed = f;
    notifyListeners();
  }

  void setEnabled(bool v) {
    if (v == enabled) return;
    enabled = v;
    notifyListeners();
  }

  static const old = 12 * 3600 * 1000; // ab 12 Std. ohne neue Werte: „keine neuen Werte“
  static const low = 20; // Akku ab 20 % rot
  static const slot = 7200000; // 2 Std.
  static const nSlots = 168; // 14 Tage

  int get count => feed?.s.length ?? 0;

  Map<String, dynamic>? raw(Item it) {
    if (it.cat != 'pflanzen' || (it.data['sensor'] ?? '').isEmpty) return null;
    final f = feed?.s;
    if (f == null) return null;
    final d = f[it.data['sensor']];
    if (d != null) return d;
    // Sensor neu angelernt (neue Geräte-ID in Home Assistant)? Dann über den gemerkten Namen („Nr.19“) wiederfinden
    final nm = (it.data['sensorName'] ?? '').trim().toLowerCase();
    if (nm.isEmpty) return null;
    for (final v in f.values) {
      if ('${v['n'] ?? ''}'.trim().toLowerCase() == nm) return v;
    }
    return null;
  }

  Map<String, dynamic>? of(Item it) {
    if (!on) return null;
    final s = raw(it);
    if (s == null) return null;
    final m = num.tryParse('${s['m']}');
    return m == null ? null : s;
  }

  bool has(Item it) => it.cat == 'pflanzen' && (it.data['sensor'] ?? '').isNotEmpty;

  /// Sensor liefert keine (neuen) Werte mehr – Akku leer, außer Reichweite o. ä.
  bool dead(Item it) {
    if (!has(it)) return false;
    final s = of(it);
    return s == null || age(s) > old;
  }

  static int minDef(String? w) => w == 'viel' ? 35 : (w == 'wenig' ? 20 : 25);
  int minOf(Item it) {
    final v = int.tryParse(it.data['sensorMin'] ?? '');
    return v != null && v >= 0 && v <= 100 ? v : minDef(it.data['wasser']);
  }

  static int m(Map<String, dynamic> s) => num.parse('${s['m']}').round();
  String lvl(Item it, int m) {
    final mn = minOf(it);
    return m < mn ? 'dry' : (m < mn + 15 ? 'mid' : 'ok');
  }

  static double age(Map<String, dynamic> s) {
    final at = num.tryParse('${s['at']}') ?? 0;
    return at > 0 ? math.max(0, DateTime.now().millisecondsSinceEpoch - at).toDouble() : double.infinity;
  }

  static int? bat(Map<String, dynamic> s) {
    final b = num.tryParse('${s['b'] ?? ''}');
    return b == null ? null : b.round().clamp(0, 100);
  }

  static double? tmp(Map<String, dynamic> s) {
    final t = num.tryParse('${s['t'] ?? ''}');
    return t == null ? null : (t * 10).round() / 10;
  }

  static String tmpTxt(double t) => '${t.toStringAsFixed(t == t.roundToDouble() ? 0 : 1).replaceAll('.', ',')} °C';
  static String stTxt(String lv) => lv == 'dry' ? 'Gießen!' : (lv == 'mid' ? 'Bald gießen' : 'Feucht genug');

  String name(Item it) => '${feed?.s[it.data['sensor']]?['n'] ?? ''}';
  int no(Item it) {
    final mm = RegExp(r'\d+').firstMatch(name(it));
    return mm == null ? 1000000 : int.parse(mm.group(0)!);
  }

  /// Verlauf: [Zeitfenster, Feuchte], sortiert
  List<List<double>> hist(Item it) {
    final h = feed?.h[it.data['sensor']];
    final out = <List<double>>[];
    if (h == null) return out;
    final now = (DateTime.now().millisecondsSinceEpoch / slot).floor();
    h.forEach((k, v) {
      final n = num.tryParse('$v') ?? 0;
      if (n <= 0) return;
      final sl = (n / 1000).floor();
      final mm = n % 1000;
      if (sl > now - nSlots && sl <= now + 1 && mm <= 100) out.add([sl.toDouble(), mm.toDouble()]);
    });
    out.sort((a, b) => a[0].compareTo(b[0]));
    return out;
  }

  /// Gieß-Prognose: {rate, days, at} | few | flat | null
  Prog? prog(Item it) {
    final s = of(it);
    if (s == null) return null;
    final pts = hist(it).map((e) => [...e]).toList();
    final now = DateTime.now().millisecondsSinceEpoch;
    final ns = now / slot;
    final mv = num.parse('${s['m']}').toDouble();
    if (pts.isEmpty || ns - pts.last[0] >= 1) pts.add([ns, mv]);
    // Gießen = Sprung um ≥ 5 % (oder Lücke > 1 Woche) – davon die letzten beiden suchen
    bool jump(int i) => pts[i][1] - pts[i - 1][1] >= 5 || pts[i][0] - pts[i - 1][0] > 84;
    var i0 = 0, i1 = 0;
    for (var i = pts.length - 1; i > 0; i--) {
      if (jump(i)) {
        i0 = i;
        break;
      }
    }
    for (var i = i0 - 1; i > 0; i--) {
      if (jump(i)) {
        i1 = i;
        break;
      }
    }
    // Nach dem Gießen verteilt sich das Wasser erst in der Erde (die Feuchte fällt die ersten Stunden steil) –
    // deshalb die ersten 24 Stunden (12 Werte à 2 h) nach jedem Gießen nicht mitrechnen
    double? rateOf(List<List<double>> seg0) {
      if (seg0.isEmpty) return null;
      final s0 = seg0.first[0];
      final seg = seg0.where((p) => p[0] - s0 >= 12).toList();
      if (seg.length < 4 || seg.last[0] - seg.first[0] < 6) return null;
      final n = seg.length;
      double sx = 0, sy = 0, sxx = 0, sxy = 0;
      for (final p in seg) {
        sx += p[0];
        sy += p[1];
        sxx += p[0] * p[0];
        sxy += p[0] * p[1];
      }
      final den = n * sxx - sx * sx;
      if (den == 0) return null;
      return -((n * sxy - sx * sy) / den) * 12;
    }

    // aktuelles Gieß-Intervall; ist es noch zu frisch, das Tempo vom letzten Mal nehmen
    final cur = pts.sublist(i0).map((e) => e.map((x) => x.toDouble()).toList()).toList();
    var rate = rateOf(cur);
    if (rate == null && i0 > 0) rate = rateOf(pts.sublist(i1, i0).map((e) => e.map((x) => x.toDouble()).toList()).toList());
    if (rate == null) return Prog.few();
    if (!(rate >= .5)) return Prog.flat();
    final days = math.max(0.0, (mv - minOf(it)) / rate);
    return Prog(rate, days, now + days * 864e5);
  }

  static String dueCls(Prog? p) {
    if (p == null || p.days == null) return '';
    final d = p.days!.round();
    return d <= 1 ? 'due1' : (d <= 5 ? 'due5' : '');
  }

  static const _wd = ['So', 'Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa'];
  static String wd(DateTime d) => _wd[d.weekday % 7];

  static String progTxt(Prog? p, {bool short = false}) {
    if (p == null) return '';
    if (p.few) return short ? '' : 'Frisch gegossen – Prognose ab ca. 1 Tag danach';
    if (p.flat) return short ? '' : 'Trocknet kaum – keine Prognose';
    final d = p.days!;
    if (d < .5) return short ? 'heute' : 'Heute gießen';
    if (short) return 'in ${d >= 60 ? '60+' : d.round()} T.';
    final dd = d >= 60 ? 'über 60 Tagen' : (d.round() == 1 ? 'ca. 1 Tag' : 'ca. ${d.round()} Tagen');
    final at = DateTime.fromMillisecondsSinceEpoch(p.at!.round());
    final dt = '${wd(at)}., ${at.day.toString().padLeft(2, '0')}.${at.month.toString().padLeft(2, '0')}.';
    return 'Gießen in $dd${d < 60 ? ' · $dt' : ''}';
  }

  /// Sortierung „trockenste oben“
  int dry(Item it) {
    final s = of(it);
    return s == null ? 10000 : m(s) + (age(s) > old ? 1000 : 0);
  }

  double due(Item it) {
    final s = of(it);
    if (s == null) return 1e9;
    if (age(s) > old) return 1e8 + dry(it);
    final p = prog(it);
    return p != null && p.days != null ? p.days! : 1e6 + dry(it);
  }

  /// Sortierung „Sensoren zuerst“
  int rank(Item it) {
    if (!has(it)) return 1000000;
    final s = of(it);
    if (s == null) return 100000;
    return m(s) - minOf(it) + (age(s) > old ? 10000 : 0);
  }
}

class Prog {
  Prog(this.rate, this.days, this.at)
      : few = false,
        flat = false;
  Prog.few()
      : rate = null,
        days = null,
        at = null,
        few = true,
        flat = false;
  Prog.flat()
      : rate = null,
        days = null,
        at = null,
        few = false,
        flat = true;
  final double? rate, days, at;
  final bool few, flat;
}

final sensors = Sensors();

// ───────────────────────── Farben ─────────────────────────
const snOk = Color(0xFF7FE0A0), snMid = Color(0xFFF5D36B), snDry = Color(0xFFFF9B8A), snMu = Color(0xBDF1F5F3);
const due5 = Color(0xFFFFB547), due1 = Color(0xFFFF7A6E);
Color lvCol(String lv) => lv == 'dry' ? snDry : (lv == 'mid' ? snMid : snOk);
Color? dueCol(String c) => c == 'due1' ? due1 : (c == 'due5' ? due5 : null);

String _dur(double ms) {
  final mi = (ms / 60000).round();
  if (mi < 1) return 'gerade eben';
  if (mi < 60) return '$mi Min.';
  final h = (mi / 60).round();
  if (h < 48) return '$h Std.';
  return '${(h / 24).round()} Tagen';
}

String _date(num t) {
  final d = DateTime.fromMillisecondsSinceEpoch(t.round());
  String z(int n) => n.toString().padLeft(2, '0');
  return '${z(d.day)}.${z(d.month)}.${d.year}, ${z(d.hour)}:${z(d.minute)} Uhr';
}

// ───────────────────────── Werte auf der Karte ─────────────────────────
class SensorPills extends StatelessWidget {
  const SensorPills({super.key, required this.item, this.small = false, this.dense = false});
  final Item item;
  final bool small;
  final bool dense; // kompakt auf den Karten: kleine Kapseln, alle Werte
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: sensors,
      builder: (context, _) {
        final s = sensors.of(item);
        if (s == null) return const SizedBox.shrink();
        final m = Sensors.m(s), lv = sensors.lvl(item, m), old = Sensors.age(s) > Sensors.old, b = Sensors.bat(s), t = Sensors.tmp(s);
        final pg = old ? null : sensors.prog(item);
        final pt = Sensors.progTxt(pg, short: true);
        final sm = small || dense;
        Widget pill(String txt, {Color? fg, Color? bg, Color? br}) => Opacity(
              opacity: old ? .55 : 1,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: sm ? 6 : 9, vertical: dense ? 1 : 2),
                decoration: BoxDecoration(color: bg ?? Colors.white.withValues(alpha: .08), borderRadius: BorderRadius.circular(999), border: Border.all(color: br ?? Colors.white.withValues(alpha: .26))),
                child: Text(txt, style: TextStyle(color: fg ?? const Color(0xFFE9F5EE), fontSize: sm ? 11.5 : 13, fontWeight: FontWeight.w700)),
              ),
            );
        final mc = lv == 'dry'
            ? [const Color(0xFFFFB3A6), const Color(0x2EFF503C), const Color(0x99FF5A46)]
            : lv == 'mid'
                ? [const Color(0xFFFFE2A6), const Color(0x29FFBE3C), const Color(0x8CFFBE3C)]
                : [const Color(0xFFE9F5EE), const Color(0x2E4CD07D), const Color(0x804CD07D)];
        final dc = dueCol(Sensors.dueCls(pg));
        return Padding(
          padding: EdgeInsets.only(top: dense ? 6 : 8),
          child: Wrap(spacing: sm ? 4 : 7, runSpacing: dense ? 4 : 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            pill('🌱 $m %', fg: mc[0], bg: mc[1], br: mc[2]),
            if (b != null) b <= Sensors.low ? pill('🔋 $b %', fg: const Color(0xFFFFB3A6), bg: const Color(0x2EFF503C), br: const Color(0x99FF5A46)) : pill('🔋 $b %'),
            if (t != null && !old && (!small || dense)) pill('🌡 ${Sensors.tmpTxt(t)}'),
            if (pt.isNotEmpty && (!small || dense)) pill('⏳ $pt', fg: dc, bg: dc?.withValues(alpha: .17), br: dc?.withValues(alpha: .8)),
            if (old) Text('keine neuen Werte', style: TextStyle(color: Colors.white.withValues(alpha: .6), fontSize: 12)),
          ]),
        );
      },
    );
  }
}

// ───────────────────────── Verlauf (Diagramm) ─────────────────────────
class _ChartPainter extends CustomPainter {
  _ChartPainter({required this.pts, required this.mn, required this.lv, required this.old, required this.big, this.scrub});
  final List<List<double>> pts;
  final int mn;
  final String lv;
  final bool old, big;
  final int? scrub; // Index des gezeigten Werts

  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    final now = DateTime.now().millisecondsSinceEpoch;
    final t0 = now / Sensors.slot - Sensors.nSlots;
    double X(double sl) => 4 + (sl + .5 - t0) / Sensors.nSlots * (w - 8);
    double Y(double m) => (100 - m.clamp(0, 100)) / 100 * h;
    final col = lvCol(lv);
    // Gitter
    final gl = Paint()
      ..color = Colors.white.withValues(alpha: .1)
      ..strokeWidth = 1;
    for (final v in big ? [0, 25, 50, 75, 100] : [0, 50, 100]) {
      c.drawLine(Offset(0, Y(v.toDouble())), Offset(w, Y(v.toDouble())), gl);
    }
    if (big) {
      final d0 = DateTime.fromMillisecondsSinceEpoch(now);
      final mid = DateTime(d0.year, d0.month, d0.day);
      final dl = Paint()
        ..color = Colors.white.withValues(alpha: .07)
        ..strokeWidth = 1;
      for (var i = 0; i < 15; i++) {
        final a = DateTime(mid.year, mid.month, mid.day - i);
        final xa = X(a.millisecondsSinceEpoch / Sensors.slot - .5);
        if (xa > 4 && xa < w - 4) c.drawLine(Offset(xa, 0), Offset(xa, h), dl);
      }
    }
    if (pts.length < 2) return;
    // Abschnitte (Lücke über 6 Std. = abgesetzt)
    final segs = <List<List<double>>>[];
    var g = <List<double>>[];
    for (var i = 0; i < pts.length; i++) {
      if (i > 0 && pts[i][0] - pts[i - 1][0] > 3) {
        segs.add(g);
        g = [];
      }
      g.add(pts[i]);
    }
    segs.add(g);
    final line = Path(), area = Path();
    for (final q in segs) {
      for (var i = 0; i < q.length; i++) {
        final o = Offset(X(q[i][0]), Y(q[i][1]));
        if (i == 0) {
          line.moveTo(o.dx, o.dy);
        } else {
          line.lineTo(o.dx, o.dy);
        }
      }
      if (q.length > 1) {
        area.moveTo(X(q.first[0]), h);
        for (final p in q) {
          area.lineTo(X(p[0]), Y(p[1]));
        }
        area.lineTo(X(q.last[0]), h);
        area.close();
      }
    }
    c.drawPath(area, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [col.withValues(alpha: .34), col.withValues(alpha: 0)]).createShader(Offset.zero & size));
    // Gießwert (gestrichelt)
    final tl = Paint()
      ..color = Colors.white.withValues(alpha: .6)
      ..strokeWidth = 1.2;
    for (var x = 0.0; x < w; x += 8) {
      c.drawLine(Offset(x, Y(mn.toDouble())), Offset(math.min(w, x + 4), Y(mn.toDouble())), tl);
    }
    // Lücken gestrichelt
    final gp = Paint()
      ..color = col.withValues(alpha: .55)
      ..strokeWidth = 1.4;
    void dash(Offset a, Offset b) {
      final d = (b - a).distance;
      if (d <= 0) return;
      final u = (b - a) / d;
      for (var s = 0.0; s < d; s += 6) {
        c.drawLine(a + u * s, a + u * math.min(d, s + 3), gp);
      }
    }

    for (var i = 1; i < segs.length; i++) {
      dash(Offset(X(segs[i - 1].last[0]), Y(segs[i - 1].last[1])), Offset(X(segs[i].first[0]), Y(segs[i].first[1])));
    }
    final nowSl = (now / Sensors.slot).floorToDouble();
    final la = pts.last;
    if (nowSl - la[0] > 3) dash(Offset(X(la[0]), Y(la[1])), Offset(X(nowSl), Y(la[1])));
    c.drawPath(line, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = big ? 2.2 : 1.8
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = old ? col.withValues(alpha: .5) : col);
    c.drawCircle(Offset(X(la[0]), Y(la[1])), big ? 4 : 3, Paint()..color = old ? col.withValues(alpha: .5) : col);
    if (scrub != null && scrub! < pts.length) {
      final p = pts[scrub!];
      final o = Offset(X(p[0]), Y(p[1]));
      c.drawLine(Offset(o.dx, 0), Offset(o.dx, h), Paint()
        ..color = Colors.white.withValues(alpha: .5)
        ..strokeWidth = 1);
      c.drawCircle(o, 5, Paint()..color = Colors.white);
      c.drawCircle(o, 3, Paint()..color = col);
    }
  }

  @override
  bool shouldRepaint(covariant _ChartPainter o) => o.pts != pts || o.scrub != scrub || o.lv != lv || o.old != old || o.mn != mn;
}

/// Skala rechts (bei „jetzt“)
class _Axis extends StatelessWidget {
  const _Axis({required this.height, required this.big});
  final double height;
  final bool big;
  @override
  Widget build(BuildContext context) {
    final vals = big ? [100, 75, 50, 25, 0] : [100, 50, 0];
    return SizedBox(
      width: big ? 30 : 24,
      height: height,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(left: 0, top: 0, bottom: 0, child: Container(width: 1, color: Colors.white.withValues(alpha: .35))),
        for (final v in vals)
          Positioned(
            left: 0,
            top: (100 - v) / 100 * height - 7,
            child: Row(children: [
              Container(width: 5, height: 1, color: Colors.white.withValues(alpha: .45)),
              const SizedBox(width: 3),
              Text('$v', style: TextStyle(color: snMu, fontSize: big ? 10 : 9)),
            ]),
          ),
      ]),
    );
  }
}

/// kleiner Verlauf in der Sensoren-Liste
class SensorSpark extends StatelessWidget {
  const SensorSpark({super.key, required this.item, this.height = 52});
  final Item item;
  final double height;
  @override
  Widget build(BuildContext context) {
    final pts = sensors.hist(item);
    final s = sensors.of(item);
    if (pts.length < 2) {
      return Row(children: [
        Expanded(
          child: Container(
            height: height,
            alignment: Alignment.center,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.white.withValues(alpha: .28))),
            child: const Text('Verlauf wird gesammelt …', textAlign: TextAlign.center, style: TextStyle(color: snMu, fontSize: 11)),
          ),
        ),
        _Axis(height: height, big: false),
      ]);
    }
    final lv = s != null ? sensors.lvl(item, Sensors.m(s)) : 'ok';
    final old = s == null || Sensors.age(s) > Sensors.old;
    return Row(children: [
      Expanded(child: SizedBox(height: height, child: CustomPaint(painter: _ChartPainter(pts: pts, mn: sensors.minOf(item), lv: lv, old: old, big: false)))),
      const SizedBox(width: 2),
      _Axis(height: height, big: false),
    ]);
  }
}

/// großes Diagramm in der Pflanzenkarte – antippen zeigt den genauen Wert
class SensorChart extends StatefulWidget {
  const SensorChart({super.key, required this.item});
  final Item item;
  @override
  State<SensorChart> createState() => _SensorChartState();
}

class _SensorChartState extends State<SensorChart> {
  int? scrub;

  void _at(double fx, double w, List<List<double>> pts) {
    final t0 = DateTime.now().millisecondsSinceEpoch / Sensors.slot - Sensors.nSlots;
    var best = 0;
    var bd = double.infinity;
    for (var i = 0; i < pts.length; i++) {
      final x = 4 + (pts[i][0] + .5 - t0) / Sensors.nSlots * (w - 8);
      final d = (x - fx).abs();
      if (d < bd) {
        bd = d;
        best = i;
      }
    }
    setState(() => scrub = best);
  }

  @override
  Widget build(BuildContext context) {
    final it = widget.item;
    final pts = sensors.hist(it);
    final s = sensors.of(it);
    const head = Row(children: [
      Text('📈 Verlauf', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      SizedBox(width: 8),
      Text('letzte 14 Tage', style: TextStyle(color: snMu, fontSize: 13)),
    ]);
    if (pts.length < 2) {
      return const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        head,
        SizedBox(height: 8),
        Text('Verlauf wird gesammelt … – alle 2 Stunden kommt ein Punkt dazu.', style: TextStyle(color: snMu)),
      ]);
    }
    final lv = s != null ? sensors.lvl(it, Sensors.m(s)) : 'ok';
    final old = s == null || Sensors.age(s) > Sensors.old;
    final mn = sensors.minOf(it);
    final ms = pts.map((e) => e[1].round()).toList();
    const ch = 150.0;
    // Tagesnamen (jeder 2. Tag, ab heute)
    final now = DateTime.now();
    final mid = DateTime(now.year, now.month, now.day);
    return LayoutBuilder(builder: (context, bc) {
      final w = bc.maxWidth - 32;
      final t0 = now.millisecondsSinceEpoch / Sensors.slot - Sensors.nSlots;
      double bx(double sl) => 4 + (sl - t0) / Sensors.nSlots * (w - 8);
      final labels = <Widget>[];
      for (var i = 0; i < 15; i += 2) {
        final a = DateTime(mid.year, mid.month, mid.day - i);
        final b = DateTime(mid.year, mid.month, mid.day - i + 1);
        final xa = bx(a.millisecondsSinceEpoch / Sensors.slot), xb = bx(math.min(b.millisecondsSinceEpoch, now.millisecondsSinceEpoch) / Sensors.slot);
        final x0 = math.max(xa, 4.0);
        if (xb - x0 <= 20) continue;
        final xc = (x0 + xb) / 2;
        labels.add(Positioned(
          left: xc - 22,
          width: 44,
          top: 0,
          child: Text(i == 0 ? 'heute' : '${Sensors.wd(a)} ${a.day}.', textAlign: TextAlign.center, style: const TextStyle(color: snMu, fontSize: 10.5)),
        ));
      }
      String? tip;
      double tipX = 0, tipY = 0;
      if (scrub != null && scrub! < pts.length) {
        final p = pts[scrub!];
        final a = DateTime.fromMillisecondsSinceEpoch((p[0] * Sensors.slot).round());
        final b = DateTime.fromMillisecondsSinceEpoch(((p[0] + 1) * Sensors.slot).round());
        tip = '${Sensors.wd(a)} ${a.day}.${a.month}., ${a.hour}–${b.hour} Uhr · ${p[1].round()} %';
        tipX = bx(p[0] + .5);
        tipY = (100 - p[1]) / 100 * ch;
      }
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        head,
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: w,
            height: ch,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) => scrub != null ? setState(() => scrub = null) : _at(d.localPosition.dx, w, pts),
              onHorizontalDragUpdate: (d) => _at(d.localPosition.dx, w, pts),
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(child: CustomPaint(painter: _ChartPainter(pts: pts, mn: mn, lv: lv, old: old, big: true, scrub: scrub))),
                Positioned(
                  left: 6,
                  top: (100 - mn) / 100 * ch - 16,
                  child: Text('gießen ab $mn %', style: const TextStyle(color: snMu, fontSize: 10.5)),
                ),
                if (tip != null)
                  Positioned(
                    left: tipX > w * .62 ? null : tipX + 8,
                    right: tipX > w * .62 ? w - tipX + 8 : null,
                    top: (tipY >= ch * .4 ? tipY - 30 : tipY + 10).clamp(0, ch - 22),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: const Color(0xE6101814), borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.white24)),
                      child: Text(tip, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                  ),
              ]),
            ),
          ),
          const SizedBox(width: 2),
          const _Axis(height: ch, big: true),
        ]),
        SizedBox(width: w, height: 18, child: Stack(clipBehavior: Clip.none, children: labels)),
        const SizedBox(height: 4),
        Text.rich(TextSpan(style: const TextStyle(color: snMu, fontSize: 12.5), children: [
          const TextSpan(text: 'Tiefster Wert '),
          TextSpan(text: '${ms.reduce(math.min)} %', style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white)),
          const TextSpan(text: ' · höchster '),
          TextSpan(text: '${ms.reduce(math.max)} %', style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white)),
          const TextSpan(text: ' · Antippen zeigt den genauen Wert, nochmal tippen blendet ihn aus'),
        ])),
      ]);
    });
  }
}

// ───────────────────────── Kasten in der Pflanzenkarte ─────────────────────────
class SensorPanel extends StatelessWidget {
  const SensorPanel({super.key, required this.item});
  final Item item;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: sensors,
      builder: (context, _) {
        if (!sensors.on || !sensors.has(item)) return const SizedBox.shrink();
        final s = sensors.of(item);
        Widget box(List<Widget> ch, {Color? br}) => Container(
              margin: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0x9E0E1813), borderRadius: BorderRadius.circular(16), border: Border.all(color: br ?? Colors.white24)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: ch),
            );
        if (s == null) {
          return box([
            const Row(children: [Text('🌱', style: TextStyle(fontSize: 22)), SizedBox(width: 8), Expanded(child: Text('Der Sensor meldet sich gerade nicht', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)))]),
            const SizedBox(height: 6),
            const Text('Prüfe in Home Assistant, ob er noch verbunden ist (Batterie, Reichweite).', style: TextStyle(color: snMu)),
            const SizedBox(height: 14),
            SensorChart(item: item),
          ]);
        }
        final m = Sensors.m(s), lv = sensors.lvl(item, m), age = Sensors.age(s), old = age > Sensors.old;
        final col = lvCol(lv);
        final w = sensors.feed?.w[item.data['sensor']] ?? 0;
        final pg = old ? null : sensors.prog(item);
        final b = Sensors.bat(s), t = Sensors.tmp(s);
        final rows = <List<dynamic>>[
          ['Gießen ab', '${sensors.minOf(item)} %', null],
          if (pg != null) ['Prognose', '⏳ ${Sensors.progTxt(pg)}${pg.rate != null ? ' (−${pg.rate!.toStringAsFixed(1).replaceAll('.', ',')} % pro Tag)' : ''}', dueCol(Sensors.dueCls(pg))],
          if (b != null) ['Akku', '🔋 $b %${b <= Sensors.low ? ' – fast leer' : ''}', b <= Sensors.low ? snDry : null],
          if (t != null) ['Temperatur', '🌡 ${Sensors.tmpTxt(t)}', null],
          ['Messwert', '${age.isFinite ? 'vor ${_dur(age)}' : '–'}${old ? ' – keine neuen Werte' : ''}', old ? snDry : null],
          if (w > 0) ['Gießen erkannt', _date(w), null],
        ];
        return box(br: col.withValues(alpha: .55), [
          Opacity(
            opacity: old ? .6 : 1,
            child: Wrap(crossAxisAlignment: WrapCrossAlignment.end, spacing: 10, runSpacing: 4, children: [
              const Text('🌱', style: TextStyle(fontSize: 26)),
              Text('$m %', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: col, height: 1)),
              Text(Sensors.stTxt(lv), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: col)),
              Text('Bodenfeuchte${sensors.name(item).isNotEmpty ? ' · ${sensors.name(item)}' : ''}', style: const TextStyle(color: snMu, fontSize: 13)),
            ]),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: SizedBox(
              height: 8,
              child: Stack(children: [
                Container(color: Colors.white.withValues(alpha: .12)),
                FractionallySizedBox(widthFactor: m.clamp(0, 100) / 100, child: Container(color: col)),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          SensorChart(item: item),
          const SizedBox(height: 10),
          for (final r in rows)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 7),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: Colors.white.withValues(alpha: .12)))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(flex: 4, child: Text(r[0] as String, style: const TextStyle(color: snMu))),
                Expanded(flex: 7, child: Text(r[1] as String, textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w600, color: r[2] as Color?))),
              ]),
            ),
        ]);
      },
    );
  }
}

// ───────────────────────── Sensoren-Ansicht (Liste mit Kurven) ─────────────────────────
class SensorList extends StatefulWidget {
  const SensorList({super.key, required this.items, required this.thumb, required this.onOpen, required this.onClose});
  final List<Item> items;
  final Widget Function(Item) thumb;
  final void Function(Item) onOpen;
  final VoidCallback onClose;
  @override
  State<SensorList> createState() => _SensorListState();
}

class _SensorListState extends State<SensorList> {
  static String sortBy = 'm'; // m = Feuchte, nr = Sensornummer, g = Gieß-Prognose

  Widget _btn(String label, bool on, VoidCallback tap) => GestureDetector(
        onTap: tap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: on ? const Color(0x6B2E965A) : Colors.black.withValues(alpha: .25),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: on ? const Color(0xD97FE0A0) : Colors.white38),
          ),
          child: Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: sensors,
      builder: (context, _) {
        final ps = widget.items.where(sensors.has).toList();
        final due = <String, double>{if (sortBy == 'g') for (final x in ps) x.id: sensors.due(x)};
        ps.sort((a, b) {
          // Sensoren ohne Daten immer ganz oben (rot umrandet)
          final da = sensors.dead(a), db = sensors.dead(b);
          if (da != db) return da ? -1 : 1;
          int r;
          if (sortBy == 'nr') {
            r = sensors.no(a) - sensors.no(b);
          } else if (sortBy == 'g') {
            r = due[a.id]!.compareTo(due[b.id]!);
            if (r == 0) r = sensors.dry(a) - sensors.dry(b);
            if (r == 0) r = sensors.no(a) - sensors.no(b);
          } else {
            r = sensors.dry(a) - sensors.dry(b);
            if (r == 0) r = sensors.no(a) - sensors.no(b);
          }
          return r != 0 ? r : a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 2, 2, 12),
            child: Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text.rich(
                TextSpan(children: [
                  const TextSpan(text: '📈 '),
                  const TextSpan(text: 'Sensoren', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  const TextSpan(text: ' · Bodenfeuchte der letzten 14 Tage · '),
                  WidgetSpan(alignment: PlaceholderAlignment.middle, child: Container(width: 18, height: 2, margin: const EdgeInsets.only(right: 4), child: CustomPaint(painter: _DashPainter()))),
                  const TextSpan(text: 'ab hier gießen'),
                ]),
                style: const TextStyle(fontSize: 13.5, shadows: [Shadow(color: Colors.black54, blurRadius: 3)]),
              ),
              _btn('Alle Pflanzen zeigen', false, widget.onClose),
              _btn('💧 Feuchte', sortBy == 'm', () => setState(() => sortBy = 'm')),
              _btn('Nr.', sortBy == 'nr', () => setState(() => sortBy = 'nr')),
              _btn('⏳ Gießen', sortBy == 'g', () => setState(() => sortBy = 'g')),
            ]),
          ),
          if (ps.isEmpty)
            const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('Keine Pflanze mit Sensor gefunden.')))
          else
            for (final it in ps) Padding(padding: const EdgeInsets.only(bottom: 8), child: _row(it)),
        ]);
      },
    );
  }

  /// kompakte Zeile: wenig Höhe, damit viele Pflanzen auf einen Blick passen
  Widget _row(Item it) {
    final s = sensors.of(it);
    // zwei feste Zeilen: oben Nummer + Zustand, unten Akku · Temperatur · Gießen – kein Wert wird mehr zerrissen
    final l1 = <InlineSpan>[], l2 = <InlineSpan>[];
    Widget v;
    TextStyle st([Color? c, FontWeight? fw]) => TextStyle(color: c ?? snMu, fontSize: 12.5, fontWeight: fw);
    void add(List<InlineSpan> l, String t, TextStyle style) {
      if (l.isNotEmpty) l.add(TextSpan(text: '   ', style: st()));
      l.add(TextSpan(text: t.replaceAll(' ', '\u00A0'), style: style));
    }

    final nm = sensors.name(it);
    if (nm.isNotEmpty) add(l1, nm, st(const Color(0xFFEEF3F0), FontWeight.w700));
    if (s != null) {
      final m = Sensors.m(s), lv = sensors.lvl(it, m), old = Sensors.age(s) > Sensors.old, b = Sensors.bat(s), t = Sensors.tmp(s);
      add(l1, old ? '⚠ keine neuen Werte – Sensor prüfen' : Sensors.stTxt(lv), st(old ? const Color(0xFFFF7A7C) : lvCol(lv), FontWeight.w600));
      if (b != null) add(l2, '🔋 $b %', st(b <= Sensors.low ? snDry : null));
      if (t != null && !old) add(l2, '🌡 ${Sensors.tmpTxt(t)}', st());
      if (!old) {
        final pg = sensors.prog(it);
        final pt = Sensors.progTxt(pg, short: true);
        if (pt.isNotEmpty) add(l2, '⏳ $pt', st(dueCol(Sensors.dueCls(pg)), Sensors.dueCls(pg) == 'due1' ? FontWeight.w600 : null));
      }
      v = Opacity(opacity: old ? .55 : 1, child: Text('$m %', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: lvCol(lv))));
    } else {
      add(l1, '⚠ Sensor sendet nichts – prüfen', st(const Color(0xFFFF7A7C), FontWeight.w600));
      v = const Text('–', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: snMu));
    }
    Widget line(List<InlineSpan> l) => l.isEmpty
        ? const SizedBox.shrink()
        : FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text.rich(TextSpan(children: l), maxLines: 1, softWrap: false));
    return GestureDetector(
      onTap: () => widget.onOpen(it),
      child: Container(
        height: 76,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [const Color(0xFF101A15).withValues(alpha: .62), const Color(0xFF101A15).withValues(alpha: .4)]),
          borderRadius: BorderRadius.circular(16),
          border: sensors.dead(it) ? Border.all(color: const Color(0xFFFF4D4F), width: 2.2) : Border.all(color: Colors.white.withValues(alpha: .3)),
          boxShadow: sensors.dead(it) ? const [BoxShadow(color: Color(0x66FF4D4F), blurRadius: 12)] : null,
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // Bild füllt den linken Rand der Zeile ganz aus
          SizedBox(width: 76, child: widget.thumb(it)),
          const SizedBox(width: 10),
          Expanded(
            flex: 6,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(it.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, height: 1.2)),
              const SizedBox(height: 2),
              line(l1),
              const SizedBox(height: 2),
              line(l2),
            ]),
          ),
          const SizedBox(width: 6),
          Expanded(flex: 4, child: Center(child: SensorSpark(item: it, height: 40))),
          const SizedBox(width: 6),
          SizedBox(width: 50, child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: v))),
          const SizedBox(width: 8),
        ]),
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: .6)
      ..strokeWidth = 2;
    for (var x = 0.0; x < s.width; x += 6) {
      c.drawLine(Offset(x, s.height / 2), Offset(math.min(s.width, x + 3), s.height / 2), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}
