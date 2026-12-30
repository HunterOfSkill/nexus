import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' show Color;

import 'catalog.dart';
import 'sensor.dart';
import 'store.dart';

/// Nexus-Konto: Daten in Firebase, gleich wie die Webseite (users/<uid>/items, cats, photos, thumbs)
class CloudStore extends Store {
  CloudStore(this.user) {
    _start();
  }
  final User user;
  final _db = FirebaseFirestore.instance;
  StreamSubscription? _itemsSub, _catsSub, _snSub;
  Map<String, dynamic>? premDoc;

  @override
  String get kind => 'cloud';

  CollectionReference<Map<String, dynamic>> col(String n) => _db.collection('users').doc(user.uid).collection(n);

  /// Konten bis zum Store-Start (24.12.2026, 01:20 Uhr) bleiben dauerhaft Premium
  static final cutoff = DateTime.utc(2026, 12, 24, 0, 20);
  bool get early {
    final c = user.metadata.creationTime;
    return c != null && c.toUtc().isBefore(cutoff);
  }

  /// Abo, das auf einem anderen Gerät (oder auf der Webseite über die alte iPhone-Hülle) gespeichert wurde
  bool get premAbo {
    final p = premDoc;
    if (p == null || p['active'] != true) return false;
    final until = (p['until'] as num?)?.toInt() ?? 0;
    return until == 0 || until > DateTime.now().millisecondsSinceEpoch;
  }

  void _start() {
    // Pflanzensensoren (Home Assistant schreibt sie ins Konto) – angezeigt nur für den Besitzer
    _snSub = col('sensorfeed').snapshots().listen((s) {
      sensors.setFeed(SensorFeed.pick(s.docs.map((d) => d.data()).toList()));
      notifyListeners();
    }, onError: (_) {});
    _itemsSub = col('items').snapshots().listen((s) {
      items = s.docs.map((d) => Item.from(d.id, d.data())).toList();
      loaded = true;
      notifyListeners();
    }, onError: (_) {});
    _catsSub = col('cats').snapshots().listen((s) {
      final cs = <NxCategory>[];
      final hid = <String>{};
      final ovs = <String, Map<String, dynamic>>{};
      List<String>? vis;
      Map<String, dynamic>? prem;
      for (final d in s.docs) {
        final m = d.data();
        if (d.id == 'nx_vis' && m['vis'] is List) vis = (m['vis'] as List).map((e) => '$e').toList();
        if (d.id == 'nx_prem') prem = m;
        if (m['hide'] is String && Catalog.builtinKeys.contains(m['hide'])) hid.add(m['hide'] as String);
        if (m['ov'] is String && Catalog.builtinKeys.contains(m['ov']) && d.id == 'ov_${m['ov']}') ovs[m['ov'] as String] = m;
        final c = Catalog.custom(d.id, m);
        if (c != null) cs.add(c);
      }
      cs.sort((a, b) => a.ts.compareTo(b.ts));
      customCats = cs;
      hidden = hid;
      ov = ovs;
      visPref = vis;
      premDoc = prem;
      notifyListeners();
    }, onError: (_) {});
  }

  @override
  Future<void> refresh() async {
    _itemsSub?.cancel();
    _catsSub?.cancel();
    _snSub?.cancel();
    _start();
    try {
      await col('items').get(const GetOptions(source: Source.server)).timeout(const Duration(seconds: 6));
    } catch (_) {}
  }

  @override
  void dispose() {
    _itemsSub?.cancel();
    _catsSub?.cancel();
    _snSub?.cancel();
    sensors.setFeed(null);
    super.dispose();
  }

  @override
  Future<void> setVis(List<String> keys) async {
    visPref = keys;
    notifyListeners();
    await col('cats').doc('nx_vis').set({'vis': keys, 'ts': DateTime.now().millisecondsSinceEpoch});
  }

  @override
  Future<void> saveCustomCat({String? id, required String name, required String singular, required Color color, required List<String> fieldLabels}) async {
    final ref = id == null ? col('cats').doc() : col('cats').doc(id);
    final old = id == null ? null : cat(id);
    await ref.set(Store.customCatDoc(name: name, singular: singular, color: color, fieldLabels: fieldLabels, ts: old?.ts ?? DateTime.now().millisecondsSinceEpoch));
    // neue Kategorie gleich auf der Startseite zeigen (nicht erst in den Einstellungen einschalten)
    final v = visPref;
    if (id == null && v != null && !v.contains(ref.id)) await setVis([...v, ref.id]);
  }

  @override
  Future<void> saveOverride(String key, Map<String, dynamic>? doc) async {
    final ref = col('cats').doc('ov_$key');
    if (doc == null) {
      await ref.delete();
    } else {
      await ref.set({...doc, 'ov': key, 'ts': DateTime.now().millisecondsSinceEpoch});
    }
  }

  Future<void> savePremium({required bool active, required int until, required String product}) async {
    final nd = {'active': active, 'until': until, 'product': product, 'src': 'ios', 'ts': DateTime.now().millisecondsSinceEpoch};
    premDoc = nd;
    notifyListeners();
    await col('cats').doc('nx_prem').set(nd);
  }

  @override
  Future<String> saveItem({Item? old, required String name, required String cat, required Map<String, String> data, required String note, required List<String> images}) async {
    final ref = old == null ? col('items').doc() : col('items').doc(old.id);
    await ref.set({'name': name.trim(), 'cat': cat, 'data': Store.cleanData(data), 'note': note.trim(), 'images': images, 'ts': old?.ts ?? DateTime.now().millisecondsSinceEpoch});
    if (old != null) {
      for (final id in old.images) {
        if (!images.contains(id)) await deletePhoto(id);
      }
    }
    return ref.id;
  }

  @override
  Future<void> removeCat(String key) async {
    if (Catalog.builtinKeys.contains(key)) {
      await col('cats').doc('hide_$key').set({'hide': key, 'ts': DateTime.now().millisecondsSinceEpoch});
    } else {
      await col('cats').doc(key).delete();
    }
  }

  @override
  Future<void> deleteItem(Item it) async {
    await col('items').doc(it.id).delete();
    for (final id in it.images) {
      await deletePhoto(id);
    }
  }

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

  @override
  Future<Uint8List?> readThumb(String id) => _read('thumbs', id);
  @override
  Future<Uint8List?> readPhoto(String id) => _read('photos', id);

  @override
  Future<String> uploadPhoto(Uint8List raw) async {
    final packed = await packPhoto(raw);
    final ref = col('photos').doc();
    final now = DateTime.now().millisecondsSinceEpoch;
    await ref.set({'d': 'data:image/jpeg;base64,${base64Encode(packed[0])}', 'ts': now});
    await col('thumbs').doc(ref.id).set({'d': 'data:image/jpeg;base64,${base64Encode(packed[1])}', 'ts': now});
    photos[ref.id] = packed[0];
    thumbs[ref.id] = packed[1];
    return ref.id;
  }

  @override
  Future<void> deletePhoto(String id) async {
    try {
      await col('photos').doc(id).delete();
      await col('thumbs').doc(id).delete();
    } catch (_) {}
    photos.remove(id);
    thumbs.remove(id);
  }
}
