import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

/// Ein Feld einer Kategorie, z. B. „Klingenlänge (mm)“.
/// Typen wie auf der Webseite: text (Standard), number, area, range, datetime-local; mit Optionen = Auswahl.
class Field {
  final String key;
  final String label;
  final List<Option> options;
  final String type;
  const Field(this.key, this.label, {this.options = const [], this.type = 'text'});
  bool get isSelect => options.isNotEmpty;
  String show(String? v) {
    if (v == null || v.isEmpty) return '';
    if (isSelect) {
      for (final o in options) {
        if (o.key == v) return o.label;
      }
    }
    return v;
  }
}

class Option {
  final String key;
  final String label;
  const Option(this.key, this.label);
}

/// Eine Kategorie (eingebaut oder selbst angelegt).
class NxCategory {
  final String key;
  final String name;
  final String addLabel;
  final String ini;
  final Color color;
  final List<Field> fields;
  final List<String> group; // Felder, die auf der Karte erscheinen
  final bool custom;
  final int ts;
  final Map<String, dynamic>? doc;
  const NxCategory({
    required this.key,
    required this.name,
    required this.addLabel,
    required this.ini,
    required this.color,
    required this.fields,
    required this.group,
    this.custom = false,
    this.ts = 0,
    this.doc,
  });
  Field? field(String k) {
    for (final f in fields) {
      if (f.key == k) return f;
    }
    return null;
  }
}

/// Farben der eingebauten Kategorien (dunkle Ansicht der Webseite)
const builtinColors = <String, Color>{
  'messer': Color(0xFFD9895E),
  'pflanzen': Color(0xFF6CC17A),
  'filme': Color(0xFFA597E6),
  'schuhe': Color(0xFFFF6B5F),
  'filament': Color(0xFF3DDC76),
  'werkzeug': Color(0xFF6FB6FF),
  'rezepte': Color(0xFFE3A35C),
  'sammelkarten': Color(0xFFE6C34A),
  'games': Color(0xFF9B7BFF),
  'buecher': Color(0xFF4FC3B0),
  'figuren': Color(0xFFE86FB0),
};

const palette = ['#e0a64f', '#e0645c', '#d05fa8', '#a597e6', '#6fb4e8', '#4fb3a0', '#8cc152', '#b8896a'];

Color hexColor(String? s, [Color fallback = const Color(0xFFE0A64F)]) {
  if (s == null) return fallback;
  final m = RegExp(r'^#([0-9a-fA-F]{6})$').firstMatch(s.trim());
  if (m == null) return fallback;
  return Color(0xFF000000 | int.parse(m.group(1)!, radix: 16));
}

String colorHex(Color c) {
  final v = c.toARGB32() & 0xFFFFFF;
  return '#${v.toRadixString(16).padLeft(6, '0')}';
}

/// Filament-Farben wie auf der Webseite
const filamentColors = <List<String>>[
  ['Schwarz', '#111111'], ['Weiß', '#f4f4f2'], ['Grau', '#8a8f96'], ['Silber', '#c0c6cc'],
  ['Rot', '#d32f2f'], ['Orange', '#f57c00'], ['Gelb', '#fbc02d'], ['Grün', '#2e9d48'],
  ['Hellgrün', '#8bc34a'], ['Türkis', '#14b8a6'], ['Blau', '#1e63c6'], ['Hellblau', '#5fb4ff'],
  ['Lila', '#7b3fb8'], ['Pink', '#ec4899'], ['Braun', '#7a4a2a'], ['Beige', '#d9c3a0'],
  ['Gold', '#d4a017'], ['Bronze', '#a86b32'],
];

class Catalog {
  static final List<NxCategory> builtin = [];
  static List<String> get builtinKeys => builtin.map((c) => c.key).toList();

  /// Liest die Kategorien und Felder (gleiche Liste wie die Webseite, assets/cats.json).
  static Future<void> load() async {
    if (builtin.isNotEmpty) return;
    final raw = jsonDecode(await rootBundle.loadString('assets/cats.json')) as Map<String, dynamic>;
    final cats = raw['cats'] as Map<String, dynamic>;
    final fields = raw['fields'] as Map<String, dynamic>;
    final groups = raw['groups'] as Map<String, dynamic>;
    for (final e in cats.entries) {
      final c = e.value as Map<String, dynamic>;
      final fl = (fields[e.key] as List? ?? []).map((f) => _field(f as List)).toList();
      builtin.add(NxCategory(
        key: e.key,
        name: (c['n'] as List)[0] as String,
        addLabel: (c['add'] as List)[0] as String,
        ini: c['ini'] as String? ?? e.key[0].toUpperCase(),
        color: builtinColors[e.key] ?? const Color(0xFFE0A64F),
        fields: fl,
        group: ((groups[e.key] as List?) ?? []).map((x) => '$x').toList(),
      ));
    }
  }

  static Field _field(List f) {
    final opts = <Option>[];
    if (f.length > 3 && f[3] is List) {
      for (final o in f[3] as List) {
        final l = o as List;
        opts.add(Option('${l[0]}', '${l[1]}'));
      }
    }
    final type = f.length > 4 && f[4] is String ? f[4] as String : 'text';
    return Field('${f[0]}', '${f[1]}', options: opts, type: type);
  }

  /// Eigene Kategorien aus der Sammlung „cats“ (Dokumente mit Name n)
  static NxCategory? custom(String id, Map<String, dynamic> d) {
    if (!RegExp(r'^[A-Za-z0-9_-]{1,64}$').hasMatch(id) || builtinKeys.contains(id) || d['n'] == null) return null;
    final nm = '${d['n']}'.length > 40 ? '${d['n']}'.substring(0, 40) : '${d['n']}';
    final sg = '${d['s'] ?? ''}'.isEmpty ? nm : '${d['s']}';
    final fl = <Field>[];
    final grp = <String>[];
    for (final x in (d['fields'] as List? ?? [])) {
      if (x is Map && RegExp(r'^f\d{1,3}$').hasMatch('${x['k']}') && '${x['l'] ?? ''}'.isNotEmpty) {
        fl.add(Field('${x['k']}', '${x['l']}'));
        grp.add('${x['k']}');
      }
    }
    fl.add(const Field('preis', 'Preis (€)', type: 'number'));
    return NxCategory(
      key: id,
      name: nm,
      addLabel: '$sg hinzufügen',
      ini: nm.isEmpty ? '?' : nm[0].toUpperCase(),
      color: hexColor(d['color'] as String?),
      fields: fl,
      group: grp,
      custom: true,
      ts: (d['ts'] as num?)?.toInt() ?? 0,
      doc: d,
    );
  }
}
