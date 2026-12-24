import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

import 'catalog.dart';

/// Ein Eintrag der Sammlung – gleiches Format wie die Webseite:
/// users/<uid>/items/<id> = {name, cat, data:{…}, note, images:[ids], ts}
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
  double? get price => double.tryParse((data['preis'] ?? '').replaceAll(',', '.'));
}

/// Premium – dieselben Regeln wie die Webseite:
/// ohne Premium 2 Kategorien (wählbar) und insgesamt 12 Artikel; Konten bis zum Stichtag bleiben dauerhaft Premium.
class Prem {
  static const limit = 12;
  static const cats = 2;
  static final cutoff = DateTime.utc(2026, 12, 24, 0, 20);
}

class Store extends ChangeNotifier {
  Store(this.user) {
    _uid = user.uid;
    _start();
  }
  final User user;
  late final String _uid;
  final _db = FirebaseFirestore.instance;
  StreamSubscription? _itemsSub, _catsSub;

  List<Item> items = [];
  List<Category> customCats = [];
  Set<String> hidden = {};
  List<String>? visPref;
  Map<String, dynamic>? premDoc;
  bool loaded = false;
  bool demo = false;

  CollectionReference<Map<String, dynamic>> col(String n) => _db.collection('users').doc(_uid).collection(n);

  void _start() {
    SharedPreferences.getInstance().then((p) {
      demo = p.getBool('nx_demo') ?? false;
      notifyListeners();
    });
    _itemsSub = col('items').snapshots().listen((s) {
      items = s.docs.map((d) => Item.from(d.id, d.data())).toList();
      loaded = true;
      notifyListeners();
    }, onError: (_) {});
    _catsSub = col('cats').snapshots().listen((s) {
      final cs = <Category>[];
      final hid = <String>{};
      List<String>? vis;
      Map<String, dynamic>? prem;
      for (final d in s.docs) {
        final m = d.data();
        if (d.id == 'nx_vis' && m['vis'] is List) vis = (m['vis'] as List).map((e) => '$e').toList();
        if (d.id == 'nx_prem') prem = m;
        if (m['hide'] is String && Catalog.builtinKeys.contains(m['hide'])) hid.add(m['hide'] as String);
        final c = Catalog.custom(d.id, m);
        if (c != null) cs.add(c);
      }
      cs.sort((a, b) => a.ts.compareTo(b.ts));
      customCats = cs;
      hidden = hid;
      visPref = vis;
      premDoc = prem;
      notifyListeners();
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _itemsSub?.cancel();
    _catsSub?.cancel();
    super.dispose();
  }

  // ---------- Kategorien ----------
  List<Category> get allCats => [...Catalog.builtin.where((c) => !hidden.contains(c.key)), ...customCats];
  Category? cat(String key) {
    for (final c in [...Catalog.builtin, ...customCats]) {
      if (c.key == key) return c;
    }
    return null;
  }

  /// Sichtbare Kategorien: ohne Premium die 2 gewählten (sonst die mit den meisten Artikeln)
  List<Category> get visCats {
    final a = allCats;
    final v = visPref == null ? <Category>[] : a.where((c) => visPref!.contains(c.key)).toList();
    if (isFree) {
      if (v.isNotEmpty) return v.take(Prem.cats).toList();
      final n = <String, int>{};
      for (final i in items) {
        n[i.cat] = (n[i.cat] ?? 0) + 1;
      }
      final s = [...a]..sort((x, y) {
          final d = (n[y.key] ?? 0) - (n[x.key] ?? 0);
          return d != 0 ? d : a.indexOf(x) - a.indexOf(y);
        });
      final keep = s.take(Prem.cats).map((c) => c.key).toSet();
      return a.where((c) => keep.contains(c.key)).toList();
    }
    return v.isNotEmpty ? v : a;
  }

  Future<void> setVis(List<String> keys) async {
    visPref = keys;
    notifyListeners();
    await col('cats').doc('nx_vis').set({'vis': keys, 'ts': DateTime.now().millisecondsSinceEpoch});
  }

  Future<void> saveCustomCat({String? id, required String name, required String singular, required Color color, required List<String> fieldLabels}) async {
    final ref = id == null ? col('cats').doc() : col('cats').doc(id);
    final old = id == null ? null : cat(id);
    final fields = <Map<String, String>>[];
    for (var i = 0; i < fieldLabels.length; i++) {
      final l = fieldLabels[i].trim();
      if (l.isNotEmpty) fields.add({'k': 'f${i + 1}', 'l': l.length > 40 ? l.substring(0, 40) : l});
    }
    await ref.set({
      'n': name.trim(),
      's': singular.trim(),
      'color': colorHex(color),
      'th': '',
      'fields': fields,
      'ts': old?.ts ?? DateTime.now().millisecondsSinceEpoch,
    });
  }

  // ---------- Premium ----------
  String get premWhy {
    final created = user.metadata.creationTime;
    if (created != null && created.toUtc().isBefore(Prem.cutoff)) return 'early';
    if (premAbo) return 'abo';
    return '';
  }

  bool get premAbo {
    final p = premDoc;
    if (p == null || p['active'] != true) return false;
    final until = (p['until'] as num?)?.toInt() ?? 0;
    return until == 0 || until > DateTime.now().millisecondsSinceEpoch;
  }

  bool get isFree => demo || premWhy.isEmpty;
  bool get canDemo => premWhy == 'early';
  bool get atLimit => isFree && items.length >= Prem.limit;

  Future<void> setDemo(bool on) async {
    demo = on;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool('nx_demo', on);
  }

  Future<void> setPremium({required bool active, required int until, required String product}) async {
    final nd = {'active': active, 'until': until, 'product': product, 'src': 'ios', 'ts': DateTime.now().millisecondsSinceEpoch};
    premDoc = nd;
    notifyListeners();
    await col('cats').doc('nx_prem').set(nd);
  }

  // ---------- Einträge ----------
  Future<String> saveItem({Item? old, required String name, required String cat, required Map<String, String> data, required String note, required List<String> images}) async {
    final ref = old == null ? col('items').doc() : col('items').doc(old.id);
    final clean = <String, String>{};
    data.forEach((k, v) {
      if (v.trim().isNotEmpty) clean[k] = v.trim();
    });
    await ref.set({
      'name': name.trim(),
      'cat': cat,
      'data': clean,
      'note': note.trim(),
      'images': images,
      'ts': old?.ts ?? DateTime.now().millisecondsSinceEpoch,
    });
    // Bilder, die nicht mehr gebraucht werden, aufräumen
    if (old != null) {
      for (final id in old.images) {
        if (!images.contains(id)) await deletePhoto(id);
      }
    }
    return ref.id;
  }

  Future<void> deleteItem(Item it) async {
    await col('items').doc(it.id).delete();
    for (final id in it.images) {
      await deletePhoto(id);
    }
  }

  // ---------- Bilder ----------
  // users/<uid>/photos/<id> = {d: "data:image/jpeg;base64,…"} (groß, max. 1024 px) und thumbs/<id> (klein, 360 px)
  final Map<String, Uint8List> _thumbs = {};
  final Map<String, Uint8List> _photos = {};
  final Map<String, Future<Uint8List?>> _loading = {};

  static Uint8List? _fromDataUrl(String? s) {
    if (s == null) return null;
    final i = s.indexOf(',');
    if (i < 0) return null;
    try {
      return base64Decode(s.substring(i + 1));
    } catch (_) {
      return null;
    }
  }

  Uint8List? cachedThumb(String id) => _thumbs[id] ?? _photos[id];
  Uint8List? cachedPhoto(String id) => _photos[id];

  Future<Uint8List?> _read(String colName, String id) async {
    final ref = col(colName).doc(id);
    DocumentSnapshot<Map<String, dynamic>>? s;
    for (var n = 0; n < 6; n++) {
      try {
        s = await ref.get();
        break;
      } catch (_) {
        await Future.delayed(Duration(milliseconds: 600 * (1 << n)));
      }
    }
    return s != null && s.exists ? _fromDataUrl(s.data()?['d'] as String?) : null;
  }

  Future<Uint8List?> thumb(String id) {
    final c = cachedThumb(id);
    if (c != null) return Future.value(c);
    return _loading['t$id'] ??= () async {
      var b = await _read('thumbs', id);
      b ??= await photo(id);
      if (b != null) _thumbs[id] = b;
      _loading.remove('t$id');
      return b;
    }();
  }

  Future<Uint8List?> photo(String id) {
    final c = _photos[id];
    if (c != null) return Future.value(c);
    return _loading['p$id'] ??= () async {
      final b = await _read('photos', id);
      if (b != null) _photos[id] = b;
      _loading.remove('p$id');
      return b;
    }();
  }

  /// Foto speichern: groß (max. 1024 px, < 400 KB) und klein (360 px) als JPEG, wie die Webseite
  Future<String> uploadPhoto(Uint8List raw) async {
    final packed = await compute(_pack, raw);
    final ref = col('photos').doc();
    final now = DateTime.now().millisecondsSinceEpoch;
    await ref.set({'d': 'data:image/jpeg;base64,${base64Encode(packed[0])}', 'ts': now});
    await col('thumbs').doc(ref.id).set({'d': 'data:image/jpeg;base64,${base64Encode(packed[1])}', 'ts': now});
    _photos[ref.id] = packed[0];
    _thumbs[ref.id] = packed[1];
    return ref.id;
  }

  Future<void> deletePhoto(String id) async {
    try {
      await col('photos').doc(id).delete();
      await col('thumbs').doc(id).delete();
    } catch (_) {}
    _photos.remove(id);
    _thumbs.remove(id);
  }
}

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
