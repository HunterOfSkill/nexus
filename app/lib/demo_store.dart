import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'store.dart';

/// Demo ohne Abo: erfundene Beispiel-Sammlung. Alles lässt sich ansehen, suchen, sortieren und zoomen –
/// Anlegen, Ändern und Löschen öffnet das Abo-Fenster. Die Bilder werden auf dem Gerät gezeichnet.
class DemoStore extends Store {
  DemoStore() {
    items = _demo();
    loaded = true;
  }

  @override
  String get kind => 'demo';
  @override
  bool get readOnly => true;

  static const _emoji = {'messer': '🔪', 'pflanzen': '🌿', 'filme': '🎬', 'schuhe': '👟', 'filament': '🧵', 'werkzeug': '🔧', 'rezepte': '🍲', 'sammelkarten': '🃏', 'games': '🎮', 'buecher': '📚', 'figuren': '🗿'};

  static List<Item> _demo() {
    var n = 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    Item it(String cat, String name, Map<String, String> d, {String note = '', int pics = 2}) {
      n++;
      return Item(id: 'demo$n', name: name, cat: cat, data: d, note: note, images: [for (var i = 0; i < pics; i++) 'demo$n-$i'], ts: now - n * 3600000);
    }

    return [
      it('messer', 'Nordwind Jäger', {'hersteller': 'Nordwind Blades', 'typ': 'fest', 'bauart': 'full', 'stahl': '1095 Carbonstahl', 'griff': 'Micarta', 'laenge': '165', 'gesamt': '300', 'gewicht': '320', 'preis': '89.90'}, note: 'Beispiel: Ein erfundenes Messer für den Demo-Modus.'),
      it('messer', 'Falke Taschenmesser', {'hersteller': 'Falke & Co.', 'typ': 'tasche', 'bauart': 'klapp', 'stahl': 'Sandvik 12C27', 'griff': 'G10', 'laenge': '75', 'gewicht': '92', 'arret': 'keine (Slipjoint)', 'oeff': 'Nagelhau', 'preis': '39.95'}),
      it('messer', 'Kumo Flipper', {'hersteller': 'Kumo', 'typ': 'tasche', 'bauart': 'klapp', 'stahl': 'D2', 'laenge': '88', 'arret': 'Liner Lock', 'oeff': 'Flipper', 'preis': '54.00'}),
      it('pflanzen', 'Monstera Deliciosa', {'gattung': 'Monstera', 'familie': 'Araceae · Aronstabgewächse', 'standort': 'hell', 'wasser': 'mittel', 'winterhart': 'nein', 'preis': '24.99'}),
      it('pflanzen', 'Zwergbanane', {'gattung': 'Musa', 'familie': 'Musaceae · Bananengewächse', 'standort': 'sonnig', 'wasser': 'viel', 'winterhart': 'nein'}),
      it('pflanzen', 'Olivenbaum', {'gattung': 'Olea', 'familie': 'Oleaceae · Ölbaumgewächse', 'standort': 'sonnig', 'wasser': 'wenig', 'winterhart': 'ja', 'preis': '49.00'}),
      it('filme', 'Der Sternenpfad', {'reihe': 'Sternenpfad', 'teil': '1', 'genre': 'fantasy', 'jahr': '2019', 'fsk': '12', 'format': 'bluray', 'gesehen': 'ja', 'preis': '14.99'}),
      it('filme', 'Nachtzug ins Blaue', {'genre': 'drama', 'jahr': '2013', 'fsk': '12', 'format': 'dvd', 'gesehen': 'nein', 'preis': '7.99'}),
      it('schuhe', 'Air Wave Retro', {'marke': 'Wave', 'modell': 'Retro', 'typ': 'sneaker', 'hoehe': 'low', 'groesse': '43', 'farbe': 'Weiß/Blau', 'material': 'Leder', 'limitiert': 'ja', 'preis': '129.00'}),
      it('schuhe', 'Trail Boot Pro', {'marke': 'Alpinor', 'typ': 'stiefel', 'hoehe': 'mid', 'groesse': '43', 'farbe': 'Braun', 'material': 'Wildleder', 'preis': '159.00'}),
      it('filament', 'Galaxy Black PLA', {'material': 'pla', 'marke': 'PrintStar', 'farbe': 'Schwarz', 'farbhex': '#111111', 'gewicht': '1000', 'stueck': '2', 'preis': '19.99'}),
      it('filament', 'Silk Gold PLA', {'material': 'pla-silk', 'marke': 'PrintStar', 'farbe': 'Gold', 'farbhex': '#d4a017', 'gewicht': '1000', 'stueck': '1', 'preis': '22.99'}),
      it('werkzeug', 'Kombizange 180 mm', {'hersteller': 'Werkmeister', 'artnr': '03 02 180', 'typ': 'kombi', 'groesse': '180 mm', 'preis': '29.90'}),
      it('werkzeug', 'Wasserpumpenzange 250 mm', {'hersteller': 'Werkmeister', 'artnr': '87 01 250', 'edition': 'Limited', 'edjahr': '2026', 'typ': 'wapu', 'groesse': '250 mm', 'preis': '44.00'}),
      it('rezepte', 'Kürbissuppe', {'gang': 'suppe', 'kueche': 'Deutsch', 'zeit': '40 Min.', 'portionen': '4', 'schwierigkeit': 'leicht', 'zutaten': '1 Hokkaido-Kürbis\n2 Kartoffeln\n1 Zwiebel\n800 ml Brühe\n200 ml Kokosmilch', 'schritte': 'Alles würfeln, anbraten, mit Brühe 20 Min. kochen, pürieren, Kokosmilch dazu.'}),
      it('sammelkarten', 'Flammendrache (Holo)', {'spiel': 'pokemon', 'set': 'Funkenfeuer', 'nummer': '006/102', 'jahr': '2021', 'sprache': 'de', 'seltenheit': 'holo', 'variante': 'holo', 'grading': 'psa', 'note': '9', 'cert': '12345678', 'preis': '120.00'}, note: 'Beispiel: eine erfundene, gegradete Karte.', pics: 0),
      it('sammelkarten', 'Waldläuferin', {'spiel': 'magic', 'set': 'Grünwald', 'nummer': '187', 'jahr': '2019', 'sprache': 'en', 'seltenheit': 'rare', 'variante': 'reverse', 'zustand': 'nm', 'grading': 'none', 'anzahl': '2', 'preis': '8.50'}, pics: 0),
      it('games', 'Sternenjäger Odyssee', {'plattform': 'switch', 'genre': 'adventure', 'format': 'disc', 'vollst': 'cib', 'zustand': 'wieneu', 'region': 'pal', 'publisher': 'Nordlicht Games', 'jahr': '2022', 'usk': '12', 'gespielt': 'durch', 'preis': '39.99'}, note: 'Beispiel: ein erfundenes Spiel.', pics: 0),
      it('buecher', 'Die Chroniken von Ankerhafen – Band 1', {'art': 'comic', 'autor': 'Lena Morgen', 'reihe': 'Chroniken von Ankerhafen', 'band': '1', 'verlag': 'Leuchtturm Verlag', 'einband': 'hc', 'sprache': 'de', 'jahr': '2020', 'besonders': 'erst', 'zustand': 'gut', 'gelesen': 'ja', 'preis': '18.00'}, pics: 0),
      it('figuren', 'Kapitän Wolke', {'typ': 'funko', 'serie': 'Himmelspiraten', 'hersteller': 'Popfigur Co.', 'nummer': '512', 'groesse': '10', 'verpackung': 'ovp', 'besonders': 'exclusive', 'zustand': 'neu', 'jahr': '2023', 'preis': '24.99'}, pics: 0),
    ];
  }

  // Nichts speichern – die Oberfläche öffnet vorher das Abo-Fenster
  @override
  Future<void> setVis(List<String> keys) async {
    visPref = keys;
    notifyListeners();
  }

  @override
  Future<void> saveCustomCat({String? id, required String name, required String singular, required Color color, required List<String> fieldLabels}) async {}
  @override
  Future<String> saveItem({Item? old, required String name, required String cat, required Map<String, String> data, required String note, required List<String> images}) async => '';
  @override
  Future<void> deleteItem(Item it) async {}

  @override
  Future<void> removeCat(String key) async {}

  @override
  Future<void> saveOverride(String key, Map<String, dynamic>? doc) async {}
  @override
  Future<String> uploadPhoto(Uint8List raw) async => '';
  @override
  Future<void> deletePhoto(String id) async {}

  @override
  Future<Uint8List?> readThumb(String id) => _asset(id, 360);
  @override
  Future<Uint8List?> readPhoto(String id) => _asset(id, 900);

  /// Gezeichnete Beispielbilder aus assets/demo (gleiche Motive wie auf der Webseite); falls eins fehlt: Symbolbild
  Future<Uint8List?> _asset(String id, int w) async {
    try {
      final d = await rootBundle.load('assets/demo/$id.jpg');
      return d.buffer.asUint8List();
    } catch (_) {
      return _draw(id, w);
    }
  }

  /// Beispielbild: Farbverlauf der Kategorie mit großem Symbol
  Future<Uint8List?> _draw(String id, int w) async {
    Item? item;
    for (final i in items) {
      if (i.images.contains(id)) item = i;
    }
    if (item == null) return null;
    final c = cat(item.cat)?.color ?? const Color(0xFFE8B04A);
    final h = (w * 3 / 4).round();
    final rec = ui.PictureRecorder();
    final cv = Canvas(rec);
    final variant = id.endsWith('-1');
    final paint = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(w.toDouble(), h.toDouble()),
        [Color.lerp(c, Colors.black, variant ? .55 : .25)!, Color.lerp(c, Colors.black, variant ? .2 : .7)!],
      );
    cv.drawRect(Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), paint);
    final tp = TextPainter(text: TextSpan(text: _emoji[item.cat] ?? '⭐', style: TextStyle(fontSize: h * .45)), textDirection: TextDirection.ltr)..layout();
    tp.paint(cv, Offset((w - tp.width) / 2, (h - tp.height) / 2 - h * .04));
    final lb = TextPainter(
      text: TextSpan(text: 'Beispiel', style: TextStyle(fontSize: h * .07, color: Colors.white70, fontWeight: FontWeight.w600)),
      textDirection: TextDirection.ltr,
    )..layout();
    lb.paint(cv, Offset(w - lb.width - h * .05, h - lb.height - h * .04));
    final im = await rec.endRecording().toImage(w, h);
    final bd = await im.toByteData(format: ui.ImageByteFormat.png);
    return bd?.buffer.asUint8List();
  }
}
