import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../cardlookup.dart';
import '../catalog.dart';
import '../knife.dart';
import '../main.dart' show app, gold;
import '../store.dart';
import 'home.dart' show ItemThumb, badge42a;
import 'paywall.dart';
import '../nx_ui.dart' show NxBackground;

/// Eintrag anlegen oder bearbeiten – Felder kommen aus der Kategorie (wie auf der Webseite)
class EditScreen extends StatefulWidget {
  const EditScreen({super.key, required this.store, required this.cat, this.item});
  final Store store;
  final NxCategory cat;
  final Item? item;
  @override
  State<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends State<EditScreen> {
  late final TextEditingController name = TextEditingController(text: widget.item?.name ?? '');
  late final TextEditingController note = TextEditingController(text: widget.item?.note ?? '');
  final Map<String, TextEditingController> txt = {};
  final Map<String, String> sel = {};
  late List<String> images = [...?widget.item?.images];
  bool busy = false;
  int uploading = 0;

  NxCategory get c => widget.cat;

  @override
  void initState() {
    super.initState();
    final d = widget.item?.data ?? const <String, String>{};
    for (final f in c.fields) {
      if (f.isSelect) {
        if ((d[f.key] ?? '').isNotEmpty) sel[f.key] = d[f.key]!;
      } else {
        txt[f.key] = TextEditingController(text: d[f.key] ?? '');
      }
    }
    if ((d['farbhex'] ?? '').isNotEmpty) sel['farbhex'] = d['farbhex']!;
  }

  Map<String, String> _data() {
    // Werte, die hier nicht bearbeitet werden (z. B. Sensor, Gieß-Daten), bleiben erhalten
    final m = <String, String>{...?widget.item?.data};
    for (final f in c.fields) {
      if (f.isSelect && !sel.containsKey(f.key)) m.remove(f.key);
    }
    txt.forEach((k, v) => m[k] = v.text);
    m.addAll(sel);
    return m;
  }

  Future<void> _pick() async {
    if (images.length >= 8) return;
    // im Browser zeigt das System schon eine eigene Auswahl (Mediathek / Foto aufnehmen / Dateien) – dann nicht zweimal fragen
    final src = kIsWeb ? ImageSource.gallery : await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.photo_camera_outlined), title: const Text('Foto aufnehmen'), onTap: () => Navigator.pop(ctx, ImageSource.camera)),
          ListTile(leading: const Icon(Icons.photo_library_outlined), title: const Text('Aus der Mediathek'), onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
        ]),
      ),
    );
    if (src == null) return;
    final picker = ImagePicker();
    final files = <XFile>[];
    if (src == ImageSource.camera) {
      final f = await picker.pickImage(source: src, maxWidth: 2048, imageQuality: 90);
      if (f != null) files.add(f);
    } else {
      files.addAll(await picker.pickMultiImage(maxWidth: 2048, imageQuality: 90, limit: 8 - images.length));
    }
    for (final f in files.take(8 - images.length)) {
      setState(() => uploading++);
      try {
        final id = await widget.store.uploadPhoto(await f.readAsBytes());
        setState(() => images.add(id));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Bild konnte nicht gespeichert werden: $e')));
      } finally {
        if (mounted) setState(() => uploading--);
      }
    }
  }

  /// Sammelkarten: in TCGdex / Scryfall / YGOPRODeck suchen und die Felder ausfüllen
  Future<void> _cardSearch() async {
    final h = await showModalBottomSheet<CardHit>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => CardSearchSheet(game: sel['spiel'] ?? 'pokemon', query: name.text),
    );
    if (h == null || !mounted) return;
    setState(() {
      name.text = h.name;
      sel['spiel'] = h.game;
      void put(String k, String v) {
        if (v.isNotEmpty && txt[k] != null) txt[k]!.text = v;
      }

      put('set', h.set);
      put('nummer', h.number);
      put('jahr', h.year);
      if (h.value != null) put('wert', h.value!.toStringAsFixed(2));
      if (h.rarity.isNotEmpty) sel['seltenheit'] = h.rarity;
      if (h.lang.isNotEmpty) sel['sprache'] = h.lang;
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Felder ausgefüllt – bitte kurz prüfen (z. B. Variante und Zustand).')));
  }

  Future<void> _save() async {
    if (name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bitte einen Namen eingeben.')));
      return;
    }
    if (widget.item == null && !app.canAdd) {
      showPaywall(context, reason: 'limit');
      return;
    }
    setState(() => busy = true);
    final d = _data();
    if (c.key == 'messer' && (d['p42a'] ?? '').isEmpty) {
      final v = nx42a(name.text, d);
      if (v != null) d['p42a'] = v;
    }
    try {
      await widget.store.saveItem(old: widget.item, name: name.text, cat: c.key, data: d, note: note.text, images: images);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Speichern fehlgeschlagen: $e')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _field(Field f) {
    if (f.key == 'farbe' && c.key == 'filament') {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(f.label, style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final fc in filamentColors)
            GestureDetector(
              onTap: () => setState(() {
                txt['farbe']!.text = fc[0];
                sel['farbhex'] = fc[1];
              }),
              child: Tooltip(
                message: fc[0],
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: hexColor(fc[1]), border: Border.all(color: sel['farbhex'] == fc[1] ? gold : Colors.white24, width: sel['farbhex'] == fc[1] ? 3 : 1)),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 8),
        TextField(controller: txt['farbe'], decoration: const InputDecoration(labelText: 'Farbname (z. B. Galaxy Black)')),
      ]);
    }
    if (f.isSelect) {
      final v = sel[f.key];
      return DropdownButtonFormField<String>(
        value: f.options.any((o) => o.key == v) ? v : null,
        isExpanded: true,
        decoration: InputDecoration(labelText: f.label),
        items: [
          DropdownMenuItem(value: '', child: Text('${f.label} – keine Angabe', overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white54, fontStyle: FontStyle.italic))),
          for (final o in f.options) DropdownMenuItem(value: o.key, child: Text(o.label, overflow: TextOverflow.ellipsis)),
        ],
        onChanged: (x) => setState(() {
          if (x == null || x.isEmpty) {
            sel.remove(f.key);
          } else {
            sel[f.key] = x;
          }
        }),
      );
    }
    final isNum = f.type == 'number' || f.type == 'range';
    return TextField(
      controller: txt[f.key],
      maxLines: f.type == 'area' ? 6 : 1,
      minLines: f.type == 'area' ? 3 : 1,
      keyboardType: isNum ? const TextInputType.numberWithOptions(decimal: true) : (f.type == 'area' ? TextInputType.multiline : TextInputType.text),
      decoration: InputDecoration(labelText: f.type == 'range' ? '${f.label} (Tage)' : f.label, hintText: f.type == 'datetime-local' ? 'JJJJ-MM-TTTHH:MM' : null),
      onChanged: c.key == 'messer' ? (_) => setState(() {}) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final fields = c.fields.where((f) => f.key != 'farbhex').toList();
    final p42 = c.key == 'messer' ? ((sel['p42a'] ?? '').isNotEmpty ? sel['p42a'] : nx42a(name.text, _data())) : null;
    return NxBackground(
      cat: c.key,
      scrim: .45,
      child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(widget.item == null ? c.addLabel : 'Bearbeiten'),
        actions: [
          TextButton(onPressed: busy || uploading > 0 ? null : _save, child: Text(busy ? 'Speichert …' : 'Speichern', style: TextStyle(color: c.color, fontWeight: FontWeight.w700))),
        ],
      ),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          SizedBox(
            height: 104,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (var i = 0; i < images.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Stack(children: [
                    ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: 104, height: 104, child: ItemThumb(store: widget.store, id: images[i]))),
                    if (i == 0)
                      Positioned(
                        left: 6,
                        bottom: 6,
                        child: Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: c.color, borderRadius: BorderRadius.circular(6)), child: const Text('Hauptbild', style: TextStyle(fontSize: 10, color: Colors.black))),
                      )
                    else
                      Positioned(
                        left: 2,
                        bottom: 2,
                        child: IconButton(
                          tooltip: 'Als Hauptbild festlegen',
                          iconSize: 18,
                          style: IconButton.styleFrom(backgroundColor: Colors.black54),
                          icon: const Icon(Icons.star_outline),
                          onPressed: () => setState(() => images.insert(0, images.removeAt(i))),
                        ),
                      ),
                    Positioned(
                      right: 2,
                      top: 2,
                      child: IconButton(
                        tooltip: 'Bild entfernen',
                        iconSize: 18,
                        style: IconButton.styleFrom(backgroundColor: Colors.black54),
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => images.removeAt(i)),
                      ),
                    ),
                  ]),
                ),
              if (uploading > 0) const SizedBox(width: 104, child: Center(child: CircularProgressIndicator())),
              if (images.length < 8)
                InkWell(
                  onTap: _pick,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 104,
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white30)),
                    child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_a_photo_outlined), SizedBox(height: 4), Text('Bild', style: TextStyle(fontSize: 12))]),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 6),
          const Text('Bis zu 8 Bilder. Mit ☆ legst du das Hauptbild fest.', style: TextStyle(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 16),
          TextField(controller: name, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Name'), onChanged: (_) => setState(() {})),
          if (c.key == 'sammelkarten')
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: OutlinedButton.icon(
                onPressed: _cardSearch,
                icon: const Icon(Icons.manage_search_rounded),
                label: const Text('Karte in Datenbank suchen & ausfüllen'),
              ),
            ),
          if (p42 != null) Padding(padding: const EdgeInsets.only(top: 10), child: Row(children: [badge42a(p42), const SizedBox(width: 8), const Expanded(child: Text('automatisch aus den Angaben', style: TextStyle(fontSize: 12, color: Colors.white54)))])),
          for (final f in fields) Padding(padding: const EdgeInsets.only(top: 12), child: _field(f)),
          const SizedBox(height: 12),
          TextField(controller: note, maxLines: 5, minLines: 2, decoration: const InputDecoration(labelText: 'Notiz (optional)')),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: busy || uploading > 0 ? null : _save,
            style: FilledButton.styleFrom(backgroundColor: c.color, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 16)),
            child: Text(busy ? 'Speichert …' : 'Speichern', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ),
        ]),
      ),
    ));
  }
}
