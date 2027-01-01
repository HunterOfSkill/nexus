import 'package:flutter/material.dart';

import '../catalog.dart';
import '../store.dart';
import 'package:image_picker/image_picker.dart';

import '../nx_ui.dart' show NxBackground, look;
import 'home.dart' show ItemThumb;

/// Kategorie anlegen oder ändern (Premium) – eigene und eingebaute Kategorien.
/// Eigene: gleiches Format wie die Webseite. Eingebaute: Anpassung in cats/ov_<key> (Original bleibt erhalten, „Zurücksetzen“ möglich).
class CategoryEdit extends StatefulWidget {
  const CategoryEdit({super.key, required this.store, this.edit});
  final Store store;
  final NxCategory? edit;
  @override
  State<CategoryEdit> createState() => _CategoryEditState();
}

class _CategoryEditState extends State<CategoryEdit> {
  NxCategory? get e => widget.edit;
  bool get builtin => e != null && Catalog.builtinKeys.contains(e!.key);
  NxCategory? get orig => builtin ? Catalog.builtin.firstWhere((c) => c.key == e!.key) : null;

  late final TextEditingController name = TextEditingController(text: e?.name ?? '');
  late final TextEditingController single = TextEditingController(text: _singleNow());
  late Color color = e?.color ?? hexColor(palette.first);

  // eingebaute Felder (Feldname änderbar, leer = ausblenden)
  late final List<Field> baseFields = orig?.fields.where((f) => f.key != 'preis' && f.key != 'p42a' && f.key != 'farbhex').toList() ?? const [];
  late final Map<String, TextEditingController> baseCtl = {
    for (final f in baseFields) f.key: TextEditingController(text: _baseLabel(f)),
  };
  // freie Felder (eigene Kategorie: alle; eingebaute: zusätzliche)
  late final List<TextEditingController> fields = [
    for (final f in (e?.fields ?? const <Field>[]).where((f) => builtin ? f.key.startsWith('x') && RegExp(r'^x\d+$').hasMatch(f.key) : f.key != 'preis')) TextEditingController(text: f.label),
    TextEditingController(),
  ];
  bool busy = false;

  Future<void> _pickBg() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 2000, imageQuality: 88);
    if (f == null || !mounted) return;
    setState(() => busy = true);
    try {
      final id = await widget.store.uploadPhoto(await f.readAsBytes());
      await look.setCatBg(e!.key, id);
    } catch (err) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Foto konnte nicht gespeichert werden: $err')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String _singleNow() {
    if (e == null) return '';
    if (builtin) {
      final s = '${e!.doc?['os'] ?? ''}';
      if (s.isNotEmpty) return s;
      return e!.addLabel.replaceAll(RegExp(r'\s*hinzufügen$'), '');
    }
    return '${e!.doc?['s'] ?? ''}';
  }

  String _baseLabel(Field f) {
    final fl = e?.doc?['fl'];
    if (fl is Map && fl.containsKey(f.key)) return '${fl[f.key]}';
    return f.label;
  }

  Future<void> _save() async {
    if (name.text.trim().isEmpty) return;
    setState(() => busy = true);
    try {
      if (builtin) {
        final o = orig!;
        final fl = <String, String>{};
        for (final f in baseFields) {
          final v = baseCtl[f.key]!.text.trim();
          if (v != f.label) fl[f.key] = v.length > 40 ? v.substring(0, 40) : v;
        }
        final xf = <Map<String, String>>[];
        var i = 1;
        for (final c in fields) {
          final l = c.text.trim();
          if (l.isEmpty) continue;
          xf.add({'k': 'x$i', 'l': l.length > 40 ? l.substring(0, 40) : l});
          i++;
        }
        final s0 = o.addLabel.replaceAll(RegExp(r'\s*hinzufügen$'), '');
        final doc = <String, dynamic>{
          if (name.text.trim() != o.name) 'on': name.text.trim(),
          if (single.text.trim().isNotEmpty && single.text.trim() != s0) 'os': single.text.trim(),
          if (color.toARGB32() != o.color.toARGB32()) 'color': colorHex(color),
          if (fl.isNotEmpty) 'fl': fl,
          if (xf.isNotEmpty) 'xf': xf,
        };
        await widget.store.saveOverride(o.key, doc.isEmpty ? null : doc);
      } else {
        await widget.store.saveCustomCat(id: e?.key, name: name.text, singular: single.text, color: color, fieldLabels: fields.map((f) => f.text).toList());
      }
      if (mounted) Navigator.pop(context);
    } catch (err) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Speichern fehlgeschlagen: $err')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('„${e!.name}“ zurücksetzen?'),
        content: const Text('Name, Farbe und Feldnamen werden wieder wie am Anfang. Deine Einträge bleiben erhalten.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Abbrechen')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Zurücksetzen')),
        ],
      ),
    );
    if (ok != true) return;
    await widget.store.saveOverride(e!.key, null);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final c = e!;
    final n = widget.store.items.where((i) => i.cat == c.key).length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('„${c.name}“ löschen?'),
        content: Text(n == 0 ? 'Die Kategorie wird entfernt.' : 'Die Kategorie und ihre $n ${n == 1 ? 'Eintrag' : 'Einträge'} werden gelöscht. Das kann man nicht rückgängig machen.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Abbrechen')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD93636)), onPressed: () => Navigator.pop(ctx, true), child: const Text('Löschen')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => busy = true);
    try {
      await widget.store.deleteCategory(c.key);
      if (mounted) Navigator.pop(context);
    } catch (err) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Löschen fehlgeschlagen: $err')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cols = [...palette];
    if (!cols.contains(colorHex(color))) cols.insert(0, colorHex(color));
    return NxBackground(
      cat: e?.key ?? 'alle',
      scrim: .45,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(e == null ? 'Neue Kategorie' : 'Kategorie bearbeiten'),
          actions: [TextButton(onPressed: busy ? null : _save, child: const Text('Speichern'))],
        ),
        body: ListView(padding: const EdgeInsets.all(18), children: [
          TextField(controller: name, decoration: const InputDecoration(labelText: 'Name (Mehrzahl), z. B. Vögel')),
          const SizedBox(height: 12),
          TextField(controller: single, decoration: const InputDecoration(labelText: 'Einzahl für „… hinzufügen“, z. B. Vogel')),
          const SizedBox(height: 16),
          const Text('Farbe', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final p in cols)
              GestureDetector(
                onTap: () => setState(() => color = hexColor(p)),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: hexColor(p), border: Border.all(color: colorHex(color) == p ? Colors.white : Colors.transparent, width: 3)),
                ),
              ),
          ]),
          if (builtin && baseFields.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Text('Felder (Namen ändern – leer lassen blendet ein Feld aus)', style: TextStyle(color: Colors.white70)),
            for (final f in baseFields)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: TextField(controller: baseCtl[f.key], decoration: InputDecoration(labelText: f.label, hintText: 'ausgeblendet')),
              ),
          ],
          const SizedBox(height: 18),
          Text(builtin ? 'Zusätzliche Eigenschaften' : 'Eigenschaften (z. B. Art, Herkunft, Größe)', style: const TextStyle(color: Colors.white70)),
          for (var i = 0; i < fields.length; i++)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: TextField(
                controller: fields[i],
                decoration: InputDecoration(labelText: 'Eigenschaft ${i + 1}'),
                onChanged: (_) {
                  if (i == fields.length - 1 && fields[i].text.isNotEmpty && fields.length < 12) setState(() => fields.add(TextEditingController()));
                },
              ),
            ),
          const SizedBox(height: 8),
          const Text('„Preis (€)“ ist immer dabei.', style: TextStyle(color: Colors.white54, fontSize: 12)),
          if (e != null) ...[
            const SizedBox(height: 24),
            const Text('Hintergrundbild', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            const Text('Ein eigenes Foto als Hintergrund dieser Kategorie – z. B. dein Garten mit Futterstelle. Sieht echt aus statt gezeichnet.', style: TextStyle(color: Colors.white54, fontSize: 13)),
            const SizedBox(height: 10),
            Row(children: [
              Container(
                width: 64,
                height: 96,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white24), color: Colors.black26),
                child: look.catBg[e!.key] != null ? ItemThumb(store: widget.store, id: look.catBg[e!.key]!, fit: BoxFit.cover) : const Center(child: Icon(Icons.image_outlined, color: Colors.white38)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Wrap(spacing: 8, runSpacing: 8, children: [
                  FilledButton.tonal(onPressed: busy ? null : _pickBg, child: Text(look.catBg[e!.key] == null ? 'Foto wählen' : 'Foto ändern')),
                  if (look.catBg[e!.key] != null)
                    TextButton(onPressed: () => look.setCatBg(e!.key, null).then((_) => setState(() {})), child: const Text('Standard-Hintergrund')),
                ]),
              ),
            ]),
          ],
          if (e != null) ...[
            const SizedBox(height: 28),
            if (builtin && e!.doc != null)
              OutlinedButton.icon(
                onPressed: busy ? null : _reset,
                icon: const Icon(Icons.restart_alt_rounded),
                label: const Text('Auf Standard zurücksetzen'),
              ),
            if (builtin && e!.doc != null) const SizedBox(height: 10),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD93636), foregroundColor: Colors.white, minimumSize: const Size.fromHeight(48)),
              onPressed: busy ? null : _delete,
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('Kategorie löschen'),
            ),
          ],
        ]),
      ),
    );
  }
}
