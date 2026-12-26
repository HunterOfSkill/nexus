import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color;
import 'package:image/image.dart' as img;

import 'catalog.dart';

/// Ein Eintrag der Sammlung – gleiches Format wie die Webseite:
/// {name, cat, data:{…}, note, images:[ids], ts}
class Item {
  final String id;
  final String name;
  final String cat;
  final Map<String, String> data;
  final String note;
  final List<String> images;
  final int ts;
  const Item({required this.id, required this.name, required this.cat, required this.data, required this.note, required this.images, required this.ts});

  factory Item.from(String id, Map<String, dynamic> m) {
    final d = <String, String>{};
    (m['data'] as Map?)?.forEach((k, v) {
      if (v != null) d['$k'] = '$v';
    });
    return Item(
      id: id,
      name: '${m['name'] ?? ''}',
      cat: '${m['cat'] ?? ''}',
      data: d,
      note: '${m['note'] ?? ''}',
      images: ((m['images'] as List?) ?? []).map((e) => '$e').toList(),
      ts: (m['ts'] as num?)?.toInt() ?? 0,
    );
  }
  Map<String, dynamic> toMap() => {'name': name, 'cat': cat, 'data': data, 'note': note, 'images': images, 'ts': ts};
  double? get price => double.tryParse((data['preis'] ?? '').replaceAll(',', '.'));
}

/// Gemeinsame Grundlage für die drei Speicherarten:
/// DemoStore (erfundene Beispiele, nur ansehen), LocalStore (nur auf dem Gerät), CloudStore (Nexus-Konto, synchronisiert).
abstract class Store extends ChangeNotifier {
  List<Item> items = [];
  List<NxCategory> customCats = [];
  Set<String> hidden = {};
  List<String>? visPref;
  bool loaded = false;

  /// Demo: alles ansehen, nichts anlegen/ändern
  bool get readOnly => false;

  /// 'demo' | 'local' | 'cloud'
  String get kind;

  // ---------- Kategorien ----------
  List<NxCategory> get allCats => [...Catalog.builtin.where((c) => !hidden.contains(c.key)), ...customCats];
  NxCategory? cat(String key) {
    for (final c in [...Catalog.builtin, ...customCats]) {
      if (c.key == key) return c;
    }
    return null;
  }

  List<NxCategory> get visCats {
    final a = allCats;
    final v = visPref == null ? <NxCategory>[] : a.where((c) => visPref!.contains(c.key)).toList();
    return v.isNotEmpty ? v : a;
  }

  Future<void> setVis(List<String> keys);
  Future<void> saveCustomCat({String? id, required String name, required String singular, required Color color, required List<String> fieldLabels});

  static Map<String, dynamic> customCatDoc({required String name, required String singular, required Color color, required List<String> fieldLabels, required int ts}) {
    final fields = <Map<String, String>>[];
    for (var i = 0; i < fieldLabels.length; i++) {
      final l = fieldLabels[i].trim();
      if (l.isNotEmpty) fields.add({'k': 'f${i + 1}', 'l': l.length > 40 ? l.substring(0, 40) : l});
    }
    return {'n': name.trim(), 's': singular.trim(), 'color': colorHex(color), 'th': '', 'fields': fields, 'ts': ts};
  }

  // ---------- Einträge ----------
  Future<String> saveItem({Item? old, required String name, required String cat, required Map<String, String> data, required String note, required List<String> images});
  Future<void> deleteItem(Item it);

  /// Kategorie entfernen: eigene Kategorie löschen, eingebaute ausblenden (wie die Webseite: cats/hide_<key>)
  Future<void> removeCat(String key);

  /// Kategorie samt ihren Einträgen löschen
  Future<void> deleteCategory(String key) async {
    for (final it in items.where((i) => i.cat == key).toList()) {
      await deleteItem(it);
    }
    await removeCat(key);
  }

  static Map<String, String> cleanData(Map<String, String> data) {
    final clean = <String, String>{};
    data.forEach((k, v) {
      if (v.trim().isNotEmpty) clean[k] = v.trim();
    });
    return clean;
  }

  // ---------- Bilder ----------
  final Map<String, Uint8List> thumbs = {};
  final Map<String, Uint8List> photos = {};
  final Map<String, Future<Uint8List?>> _loading = {};

  Uint8List? cachedThumb(String id) => thumbs[id] ?? photos[id];
  Uint8List? cachedPhoto(String id) => photos[id];

  Future<Uint8List?> readThumb(String id);
  Future<Uint8List?> readPhoto(String id);

  Future<Uint8List?> thumb(String id) {
    final c = cachedThumb(id);
    if (c != null) return Future.value(c);
    return _loading['t$id'] ??= () async {
      var b = await readThumb(id);
      b ??= await photo(id);
      if (b != null) thumbs[id] = b;
      _loading.remove('t$id');
      return b;
    }();
  }

  Future<Uint8List?> photo(String id) {
    final c = photos[id];
    if (c != null) return Future.value(c);
    return _loading['p$id'] ??= () async {
      final b = await readPhoto(id);
      if (b != null) photos[id] = b;
      _loading.remove('p$id');
      return b;
    }();
  }

  Future<String> uploadPhoto(Uint8List raw);
  Future<void> deletePhoto(String id);
}

/// Foto verkleinern: groß (max. 1024 px, < 400 KB) und klein (360 px) als JPEG – wie die Webseite
Future<List<Uint8List>> packPhoto(Uint8List raw) => compute(_pack, raw);

List<Uint8List> _pack(Uint8List raw) {
  final src = img.decodeImage(raw);
  if (src == null) throw Exception('Bild nicht lesbar');
  final im = img.bakeOrientation(src);
  Uint8List enc(int max, int q, int lim) {
    var m = max;
    var qq = q;
    Uint8List out = Uint8List(0);
    for (var k = 0; k < 8; k++) {
      final s = m / (im.width > im.height ? im.width : im.height);
      final r = s < 1 ? img.copyResize(im, width: (im.width * s).round(), height: (im.height * s).round(), interpolation: img.Interpolation.average) : im;
      out = Uint8List.fromList(img.encodeJpg(r, quality: qq));
      if (out.length * 4 / 3 < lim) break;
      m = (m * 0.82).round();
      qq = qq - 5 < 50 ? 50 : qq - 5;
    }
    return out;
  }

  return [enc(1024, 72, 400000), enc(360, 68, 60000)];
}
