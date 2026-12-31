import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'catalog.dart';
import 'ocr_stub.dart' if (dart.library.io) 'ocr_mlkit.dart';

/// Ergebnis der Rollen-Erkennung
class SpoolGuess {
  String? brand, material, color, colorHex;
  bool get any => brand != null || material != null || color != null;
  String get summary => [brand, material, color].whereType<String>().join(' · ');
}

/// Filament-Rolle auf dem Foto erkennen: Marke + Material aus dem Etikett (Texterkennung), Farbe aus dem Bild
class SpoolRecognizer {
  static bool get canRead => ocrAvailable;

  /// bekannte Marken (dazu kommen immer die Marken, die du schon erfasst hast)
  static const brands = [
    'Anycubic', 'Bambu Lab', 'Prusament', 'Prusa', 'eSun', 'Sunlu', 'Elegoo', 'Polymaker', 'PolyTerra', 'PolyLite', 'Jayo', 'Creality', 'Geeetech',
    'Eryone', 'Overture', 'Kingroon', 'ColorFabb', 'Extrudr', 'Fiberlogy', 'DAS FILAMENT', 'Formfutura', '3DJake', 'Amazon Basics', 'Hatchbox',
    'Inland', 'Tinmorry', 'Kexcelled', 'Sovol', 'Flashforge', 'Qidi', 'Snapmaker', 'Spectrum', 'Devil Design', 'Rosa3D', 'Fillamentum', 'Azurefilm',
    'Ziro', 'Duramic', 'iSANMATE', 'Giantarm', 'TTYT3D', 'Voxelab', 'Artillery', 'Anker', 'Eono', 'Paramount', 'MatterHackers', 'Atomic',
    'Protopasta', 'Proto-pasta', 'Recreus', 'Filamentum', 'R3D', 'Raise3D', 'Ultimaker', 'Verbatim', 'Kimya', 'BASF', 'Ninjatek', 'NinjaFlex',
  ];

  /// Material aus dem Text → Schlüssel aus der Liste (pla, pla+, petg …)
  static String? material(String t) {
    final u = t.toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
    bool has(String re) => RegExp(re).hasMatch(u);
    if (has(r'\bPETG\b|\bPET-G\b')) {
      if (has(r'\bCF\b|CARBON')) return 'petg-cf';
      if (has(r'HIGH ?FLOW|\bHF\b')) return 'petg-hf';
      return 'petg';
    }
    if (has(r'\bASA\b')) return 'asa';
    if (has(r'\bABS\+|\bABS PLUS')) return 'abs+';
    if (has(r'\bABS\b')) return 'abs';
    if (has(r'\bTPU\b')) return has(r'\b85 ?A\b') ? 'tpu85' : (has(r'\b90 ?A\b') ? 'tpu90' : 'tpu95');
    if (has(r'\bPCTG\b')) return 'pcTg';
    if (has(r'\bNYLON\b|\bPA ?6\b|\bPA ?12\b')) return 'pa';
    if (has(r'\bPLA\b|\bPLA\+|PLA PLUS|PLA PRO')) {
      if (has(r'SILK')) return 'pla-silk';
      if (has(r'MATT')) return 'pla-matt';
      if (has(r'\bCF\b|CARBON')) return 'pla-cf';
      if (has(r'HIGH ?SPEED|\bHS\b|HYPER')) return 'pla-hs';
      if (has(r'WOOD|HOLZ')) return 'pla-wood';
      if (has(r'MARBLE|MARMOR')) return 'pla-marble';
      if (has(r'GLOW|LUMINOUS')) return 'pla-glow';
      if (has(r'GLITTER|SPARKLE|GALAXY')) return 'pla-glitter';
      if (has(r'RAINBOW|MULTI')) return 'pla-multi';
      if (has(r'TOUGH')) return 'pla-tough';
      if (has(r'PLA ?\+|PLA PLUS|PLA PRO|PLA\+')) return 'pla+';
      return 'pla';
    }
    return null;
  }

  /// Produktlinien, an denen man die Marke erkennt, auch wenn der Markenname nicht auf dem Etikett steht
  static const _lines = <String, String>{
    'PLABASIC': 'Bambu Lab', 'PLAMATTE': 'Bambu Lab', 'PETGHF': 'Bambu Lab', 'PLASILK+': 'Bambu Lab', 'PLATOUGH': 'Bambu Lab', 'BAMBU': 'Bambu Lab',
    'POLYTERRA': 'Polymaker', 'POLYLITE': 'Polymaker', 'PANCHROMA': 'Polymaker', 'HYPERPLA': 'Creality', 'HYPERSERIES': 'Creality', 'ENDER': 'Creality',
    'RAPIDPLA': 'Elegoo', 'GALAXYPLA': 'Prusament', 'PRUSAMENT': 'Prusament', 'EPLA': 'eSun', 'PLAMETA': 'Sunlu',
  };

  static String? brand(String t, Iterable<String> mine) {
    final u = t.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9 ]'), '');
    final squash = u.replaceAll(' ', '');
    // eigene Marken zuerst, längere Namen vor kürzeren
    final all = [...{...mine.where((m) => m.trim().length >= 3), ...brands}]..sort((a, b) => b.length.compareTo(a.length));
    for (final b in all) {
      final k = b.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
      if (k.length >= 3 && squash.contains(k)) return b;
    }
    final sq2 = t.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9+]'), '');
    for (final e in _lines.entries) {
      if (sq2.contains(e.key)) {
        // eigene Schreibweise der Marke bevorzugen (z. B. „Bambu Lab“ wie schon erfasst)
        return mine.firstWhere((m) => m.toLowerCase() == e.value.toLowerCase(), orElse: () => e.value);
      }
    }
    return null;
  }

  static const _colorWords = <String, String>{
    'BLACK': 'Schwarz', 'SCHWARZ': 'Schwarz', 'WHITE': 'Weiß', 'WEISS': 'Weiß', 'WEIß': 'Weiß', 'GREY': 'Grau', 'GRAY': 'Grau', 'GRAU': 'Grau',
    'SILVER': 'Silber', 'SILBER': 'Silber', 'RED': 'Rot', 'ROT': 'Rot', 'ORANGE': 'Orange', 'YELLOW': 'Gelb', 'GELB': 'Gelb', 'GREEN': 'Grün',
    'GRÜN': 'Grün', 'GRUEN': 'Grün', 'BLUE': 'Blau', 'BLAU': 'Blau', 'PURPLE': 'Lila', 'VIOLET': 'Lila', 'LILA': 'Lila', 'PINK': 'Pink',
    'BROWN': 'Braun', 'BRAUN': 'Braun', 'BEIGE': 'Beige', 'GOLD': 'Gold', 'BRONZE': 'Bronze', 'TURQUOISE': 'Türkis', 'TÜRKIS': 'Türkis',
  };

  static String? colorWord(String t) {
    final words = t.toUpperCase().split(RegExp(r'[^A-ZÄÖÜß]+'));
    for (final w in words) {
      final c = _colorWords[w];
      if (c != null) return c;
    }
    return null;
  }

  /// auffälligste Farbe im Bild (Schwarz/Weiß/Grau der Spule und des Etiketts zählen kaum)
  static List<String>? dominantColor(Uint8List bytes) => dominantColorScored(bytes)?.$1;

  /// Farbe + wie farbig das Bild ist (Anteil kräftiger Pixel) – beim Vergleich mehrerer Fotos gewinnt das farbigste
  static (List<String>, double)? dominantColorScored(Uint8List bytes) {
    final im0 = img.decodeImage(bytes);
    if (im0 == null) return null;
    final im = img.copyResize(im0, width: 80);
    final hist = List<double>.filled(24, 0);
    final sum = List.generate(24, (_) => [0.0, 0.0, 0.0, 0.0]);
    var colorful = 0, n = 0;
    final iw = im.width.toDouble(), ih = im.height.toDouble();
    for (final p in im) {
      final r = p.r / 255, g = p.g / 255, b = p.b / 255;
      final dx = p.x / iw - .5, dy = p.y / ih - .5;
      final cw = math.exp(-(dx * dx + dy * dy) / (2 * .28 * .28)); // Bildmitte zählt mehr (dort ist meist die Rolle)
      final mx = [r, g, b].reduce((a, x) => a > x ? a : x), mn = [r, g, b].reduce((a, x) => a < x ? a : x);
      final v = mx, s = mx == 0 ? 0.0 : (mx - mn) / mx;
      n++;
      if (s < .35 || v < .22) continue;
      colorful++;
      double h;
      final d = mx - mn;
      if (mx == r) {
        h = ((g - b) / d) % 6;
      } else if (mx == g) {
        h = (b - r) / d + 2;
      } else {
        h = (r - g) / d + 4;
      }
      final bi = ((h / 6) * 24).floor() % 24;
      // kräftige Farben zählen viel mehr; Haut- und Holztöne (Hand, Boden) fast gar nicht
      var w = s * s * v * cw;
      final hd = h * 60;
      if (hd >= 5 && hd <= 50 && s < .7) w *= .15;
      hist[bi] += w;
      sum[bi][0] += r * w;
      sum[bi][1] += g * w;
      sum[bi][2] += b * w;
      sum[bi][3] += w;
    }
    if (n == 0 || colorful < n * .04) return null; // kaum Farbe → lieber nichts raten
    var best = 0;
    for (var i = 1; i < 24; i++) {
      if (hist[i] > hist[best]) best = i;
    }
    final w = sum[best][3];
    final rgb = [sum[best][0] / w, sum[best][1] / w, sum[best][2] / w];
    // nächste Farbe aus der Filament-Farbliste
    List<String>? pick;
    var bd = 1e9;
    for (final fc in filamentColors) {
      final h = fc[1].substring(1);
      final cr = int.parse(h.substring(0, 2), radix: 16) / 255, cg = int.parse(h.substring(2, 4), radix: 16) / 255, cb = int.parse(h.substring(4, 6), radix: 16) / 255;
      final dd = (cr - rgb[0]) * (cr - rgb[0]) * 1.2 + (cg - rgb[1]) * (cg - rgb[1]) * 1.6 + (cb - rgb[2]) * (cb - rgb[2]);
      if (dd < bd) {
        bd = dd;
        pick = fc;
      }
    }
    return pick == null ? null : (pick, colorful / n);
  }

  /// mehrere Fotos derselben Rolle: Text aller Fotos zusammen, Farbe vom farbigsten Foto
  static Future<SpoolGuess> recognizeMany({required List<(String, Uint8List)> photos, required Iterable<String> myBrands}) async {
    final g = SpoolGuess();
    final texts = <String>[];
    for (final p in photos) {
      try {
        final t = await ocrFile(p.$1);
        if (t.isNotEmpty) texts.add(t);
      } catch (_) {}
    }
    final text = texts.join('\n');
    if (text.isNotEmpty) {
      g.brand = brand(text, myBrands);
      g.material = material(text);
      final cw = colorWord(text);
      if (cw != null) {
        g.color = cw;
        g.colorHex = filamentColors.firstWhere((f) => f[0] == cw)[1];
      }
    }
    if (g.color == null) {
      (List<String>, double)? best;
      for (final p in photos) {
        try {
          final r = dominantColorScored(p.$2);
          if (r != null && (best == null || r.$2 > best.$2)) best = r;
        } catch (_) {}
      }
      if (best != null) {
        g.color = best.$1[0];
        g.colorHex = best.$1[1];
      }
    }
    return g;
  }

  static Future<SpoolGuess> recognize({required String path, required Uint8List bytes, required Iterable<String> myBrands}) async {
    final g = SpoolGuess();
    var text = '';
    try {
      text = await ocrFile(path);
    } catch (_) {}
    if (text.isNotEmpty) {
      g.brand = brand(text, myBrands);
      g.material = material(text);
      final cw = colorWord(text);
      if (cw != null) {
        g.color = cw;
        g.colorHex = filamentColors.firstWhere((f) => f[0] == cw)[1];
      }
    }
    if (g.color == null) {
      try {
        final dc = dominantColor(bytes);
        if (dc != null) {
          g.color = dc[0];
          g.colorHex = dc[1];
        }
      } catch (_) {}
    }
    return g;
  }
}
