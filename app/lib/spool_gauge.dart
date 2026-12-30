import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'catalog.dart' show hexColor;
import 'store.dart';

/// Gezeichnete Filament-Rolle: Farbe vom Eintrag (bzw. vom Foto erkannt), Füllmenge passt sich dem Gewicht an
class SpoolGauge extends StatelessWidget {
  const SpoolGauge({super.key, required this.item, this.size = 46, this.label = true});
  final Item item;
  final double size;
  final bool label;

  /// volle Rolle: 1 kg (größere Rollen: das eingetragene Gewicht zählt dann als voll)
  static double fullOf(Item it) {
    final g = double.tryParse((it.data['gewicht'] ?? '').replaceAll(',', '.'));
    final voll = double.tryParse((it.data['voll'] ?? '').replaceAll(',', '.'));
    if (voll != null && voll > 0) return voll;
    if (g == null) return 1000;
    // ohne gemerktes Vollgewicht: 1 kg, 2 kg oder 3 kg – Rollen mit etwas mehr (z. B. 1100 g) gelten als voll
    if (g <= 1250) return math.max(1000, g);
    if (g <= 2250) return math.max(2000, g);
    return math.max(3000, g);
  }

  static double? fraction(Item it) {
    final g = double.tryParse((it.data['gewicht'] ?? '').replaceAll(',', '.'));
    if (g == null) return null;
    return (g / fullOf(it)).clamp(0.0, 1.0);
  }

  static bool shows(Item it) => it.cat == 'filament' && ((it.data['gewicht'] ?? '').isNotEmpty || (it.data['farbhex'] ?? '').isNotEmpty);

  @override
  Widget build(BuildContext context) {
    final f = fraction(item) ?? 1.0;
    final col = hexColor(item.data['farbhex'], const Color(0xFF00AE42));
    final spool = SizedBox(width: size, height: size, child: CustomPaint(painter: _SpoolPainter(f, col)));
    if (!label) return spool;
    final g = double.tryParse((item.data['gewicht'] ?? '').replaceAll(',', '.'));
    return Column(mainAxisSize: MainAxisSize.min, children: [
      spool,
      if (g != null)
        Container(
          margin: EdgeInsets.only(top: size * .06),
          padding: EdgeInsets.symmetric(horizontal: size * .1, vertical: size * .03),
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: .6), borderRadius: BorderRadius.circular(99)),
          child: Text('${(f * 100).round()} % · ${g.round()} g', style: TextStyle(color: Colors.white, fontSize: math.max(9, size * .16), fontWeight: FontWeight.w700)),
        ),
    ]);
  }
}

class _SpoolPainter extends CustomPainter {
  _SpoolPainter(this.f, this.col);
  final double f;
  final Color col;
  @override
  void paint(Canvas c, Size s) {
    final o = s.center(Offset.zero);
    final R = s.shortestSide / 2;
    final hub = R * .34, maxR = R * .9;
    // Schatten + Flansch (dunkler Kunststoff)
    c.drawCircle(o.translate(0, R * .05), R, Paint()
      ..color = Colors.black.withValues(alpha: .45)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, R * .08));
    c.drawCircle(o, R, Paint()..color = const Color(0xFF1C1F24));
    c.drawCircle(o, R, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = R * .05
      ..color = const Color(0xFF3A3F46));
    // leerer Bereich (man sieht durch die Rolle)
    c.drawCircle(o, maxR, Paint()..color = const Color(0xFF0F1114));
    // aufgewickeltes Filament: Radius je nach Füllmenge (Fläche wächst mit dem Quadrat)
    final fr = math.sqrt(hub * hub + f * (maxR * maxR - hub * hub));
    if (f > 0.005) {
      c.drawCircle(o, fr, Paint()
        ..shader = RadialGradient(colors: [Color.lerp(col, Colors.black, .35)!, col, Color.lerp(col, Colors.white, .18)!, col], stops: const [0, .55, .8, 1]).createShader(Rect.fromCircle(center: o, radius: fr)));
      // Wicklungen
      final wp = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(.5, R * .012)
        ..color = Colors.black.withValues(alpha: .18);
      for (var r = hub + R * .05; r < fr; r += R * .045) {
        c.drawCircle(o, r, wp);
      }
      c.drawCircle(o, fr, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, R * .025)
        ..color = Colors.white.withValues(alpha: .25));
    }
    // Speichen des Flanschs (über dem Filament, halbtransparent)
    final sp = Paint()
      ..color = const Color(0xFF2A2E34).withValues(alpha: .55)
      ..strokeWidth = R * .1
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / 3;
      c.drawLine(o + Offset(math.cos(a), math.sin(a)) * hub, o + Offset(math.cos(a), math.sin(a)) * maxR, sp);
    }
    // Nabe
    c.drawCircle(o, hub, Paint()..color = const Color(0xFF2A2E34));
    c.drawCircle(o, hub * .55, Paint()..color = const Color(0xFF0B0D10));
    c.drawCircle(o, hub, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = R * .03
      ..color = col.withValues(alpha: .8));
  }

  @override
  bool shouldRepaint(covariant _SpoolPainter o) => o.f != f || o.col != col;
}
