import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart' show Color;
import 'package:path_provider/path_provider.dart';

import 'catalog.dart';
import 'store.dart';

/// Ohne Konto: alles bleibt nur auf diesem Gerät (Ordner der App). Keine Synchronisierung mit anderen Geräten.
/// nexus.json = {items:{id:{…}}, cats:{id:{…}}}, Bilder als Dateien photos/<id>.jpg und thumbs/<id>.jpg
class LocalStore extends Store {
  LocalStore({this.folder = 'nexus'}) {
    _load();
  }
  final String folder;
  late Directory _dir;
  bool _mem = false; // Web-Vorschau: nur im Speicher (kein Dateisystem)
  Map<String, Map<String, dynamic>> _items = {};
  Map<String, Map<String, dynamic>> _cats = {};

  @override
  String get kind => 'local';

  static String newId() {
    const a = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final r = Random.secure();
    return List.generate(20, (_) => a[r.nextInt(a.length)]).join();
  }

  Future<void> _load() async {
    try {
      final base = await getApplicationDocumentsDirectory();
      _dir = Directory('${base.path}/$folder');
      await Directory('${_dir.path}/photos').create(recursive: true);
      await Directory('${_dir.path}/thumbs').create(recursive: true);
    } catch (_) {
      _mem = true;
      _apply();
      loaded = true;
      notifyListeners();
      return;
    }
    final f = File('${_dir.path}/nexus.json');
    if (await f.exists()) {
      try {
        final m = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
        _items = ((m['items'] as Map?) ?? {}).map((k, v) => MapEntry('$k', Map<String, dynamic>.from(v as Map)));
        _cats = ((m['cats'] as Map?) ?? {}).map((k, v) => MapEntry('$k', Map<String, dynamic>.from(v as Map)));
      } catch (_) {}
    }
    _apply();
    loaded = true;
    notifyListeners();
  }

  void _apply() {
    items = _items.entries.map((e) => Item.from(e.key, e.value)).toList();
    final cs = <NxCategory>[];
    final hid = <String>{};
    final ovs = <String, Map<String, dynamic>>{};
    List<String>? vis;
    _cats.forEach((id, m) {
      if (m['ov'] is String && Catalog.builtinKeys.contains(m['ov']) && id == 'ov_${m['ov']}') ovs[m['ov'] as String] = m;
      if (id == 'nx_vis' && m['vis'] is List) vis = (m['vis'] as List).map((e) => '$e').toList();
      if (m['hide'] is String && Catalog.builtinKeys.contains(m['hide'])) hid.add(m['hide'] as String);
      final c = Catalog.custom(id, m);
      if (c != null) cs.add(c);
    });
    cs.sort((a, b) => a.ts.compareTo(b.ts));
    customCats = cs;
    hidden = hid;
    ov = ovs;
    visPref = vis;
  }

  @override
  Future<void> saveOverride(String key, Map<String, dynamic>? doc) async {
    if (doc == null) {
      _cats.remove('ov_$key');
    } else {
      _cats['ov_$key'] = {...doc, 'ov': key, 'ts': DateTime.now().millisecondsSinceEpoch};
    }
    await _save();
  }

  Future<void> _save() async {
    _apply();
    notifyListeners();
    if (_mem) return;
    final f = File('${_dir.path}/nexus.json');
    final tmp = File('${_dir.path}/nexus.json.tmp');
    await tmp.writeAsString(jsonEncode({'items': _items, 'cats': _cats, 'v': 1}));
    await tmp.rename(f.path);
  }

  @override
  Future<void> setVis(List<String> keys) async {
    _cats['nx_vis'] = {'vis': keys, 'ts': DateTime.now().millisecondsSinceEpoch};
    await _save();
  }

  @override
  Future<void> saveCustomCat({String? id, required String name, required String singular, required Color color, required List<String> fieldLabels}) async {
    final key = id ?? newId();
    final old = id == null ? null : cat(id);
    _cats[key] = Store.customCatDoc(name: name, singular: singular, color: color, fieldLabels: fieldLabels, ts: old?.ts ?? DateTime.now().millisecondsSinceEpoch);
    // neue Kategorie gleich auf der Startseite zeigen
    final v = visPref;
    if (id == null && v != null && !v.contains(key)) _cats['nx_vis'] = {'vis': [...v, key], 'ts': DateTime.now().millisecondsSinceEpoch};
    await _save();
  }

  @override
  Future<String> saveItem({Item? old, required String name, required String cat, required Map<String, String> data, required String note, required List<String> images}) async {
    final id = old?.id ?? newId();
    _items[id] = {'name': name.trim(), 'cat': cat, 'data': Store.cleanData(data), 'note': note.trim(), 'images': images, 'ts': old?.ts ?? DateTime.now().millisecondsSinceEpoch};
    await _save();
    if (old != null) {
      for (final p in old.images) {
        if (!images.contains(p)) await deletePhoto(p);
      }
    }
    return id;
  }

  @override
  Future<void> removeCat(String key) async {
    if (Catalog.builtinKeys.contains(key)) {
      _cats['hide_$key'] = {'hide': key, 'ts': DateTime.now().millisecondsSinceEpoch};
    } else {
      _cats.remove(key);
    }
    await _save();
  }

  @override
  Future<void> deleteItem(Item it) async {
    _items.remove(it.id);
    await _save();
    for (final p in it.images) {
      await deletePhoto(p);
    }
  }

  Future<Uint8List?> _file(String sub, String id) async {
    if (_mem) return sub == 'photos' ? photos[id] : thumbs[id];
    final f = File('${_dir.path}/$sub/$id.jpg');
    return await f.exists() ? await f.readAsBytes() : null;
  }

  @override
  Future<Uint8List?> readThumb(String id) => _file('thumbs', id);
  @override
  Future<Uint8List?> readPhoto(String id) => _file('photos', id);

  @override
  Future<String> uploadPhoto(Uint8List raw) async {
    final packed = await packPhoto(raw);
    final id = newId();
    if (!_mem) {
      await File('${_dir.path}/photos/$id.jpg').writeAsBytes(packed[0]);
      await File('${_dir.path}/thumbs/$id.jpg').writeAsBytes(packed[1]);
    }
    photos[id] = packed[0];
    thumbs[id] = packed[1];
    return id;
  }

  @override
  Future<void> deletePhoto(String id) async {
    for (final sub in _mem ? const <String>[] : const ['photos', 'thumbs']) {
      try {
        final f = File('${_dir.path}/$sub/$id.jpg');
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    photos.remove(id);
    thumbs.remove(id);
  }
}
