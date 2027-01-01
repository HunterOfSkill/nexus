import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../cardlookup.dart';
import '../catalog.dart';
import '../knife.dart';
import '../main.dart' show app, gold;
import '../store.dart';
import 'home.dart' show ItemThumb, badge42a;
import 'paywall.dart';
import '../nx_ui.dart' show NxBackground, fieldEmoji;
import '../nx_theme.dart' show NxEmoji, nxFieldEmoji;
import '../sensor.dart' show sensors, Sensors;
import '../spool.dart';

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
  String? logo; // Filament: Logo der Marke (selbst hinzugefügt)
  String? sensor; // Pflanzen: verknüpfter Feuchtigkeitssensor
  int? snMin; // eigene Gieß-Grenze (nur wenn verschoben)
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
    if ((d['logo'] ?? '').isNotEmpty) logo = d['logo'];
    if ((d['sensor'] ?? '').isNotEmpty) sensor = d['sensor'];
    final mn = int.tryParse(d['sensorMin'] ?? '');
    if (mn != null) snMin = mn;
  }

  Map<String, String> _data() {
    // Werte, die hier nicht bearbeitet werden (z. B. Sensor, Gieß-Daten), bleiben erhalten
    final m = <String, String>{...?widget.item?.data};
    for (final f in c.fields) {
      if (f.isSelect && !sel.containsKey(f.key)) m.remove(f.key);
    }
    txt.forEach((k, v) => m[k] = v.text);
    m.addAll(sel);
    if (c.key == 'filament') {
      if ((logo ?? '').isNotEmpty) {
        m['logo'] = logo!;
      } else {
        m.remove('logo');
        m.remove('logocut');
      }
    }
    final rolle = m.remove('_rolle');
    if (rolle != null && rolle.isNotEmpty) m['rolle'] = rolle;
    // Filament: Vollgewicht merken (beim Anlegen = volle Rolle; beim Rest-Rechnen = bisheriges Gewicht), damit die gezeichnete Rolle richtig gefüllt ist
    if (c.key == 'filament' && (m['voll'] ?? '').isEmpty) {
      final g = double.tryParse((m['gewicht'] ?? '').replaceAll(',', '.'));
      final old = double.tryParse((widget.item?.data['gewicht'] ?? '').replaceAll(',', '.'));
      if (widget.item == null && rolle == null && g != null && g > 0) m['voll'] = m['gewicht']!;
      if (rolle != null && old != null && g != null && old > g) m['voll'] = widget.item!.data['gewicht']!;
    }
    if (c.key == 'pflanzen' && sensors.on) {
      // Feuchtigkeitssensor + eigene Gieß-Grenze (wie auf der Webseite)
      final old = widget.item?.data['sensor'];
      if ((sensor ?? '').isEmpty) {
        m.remove('sensor');
        m.remove('sensorMin');
        m.remove('gegossenSensor');
        m.remove('sensorName');
      } else {
        m['sensor'] = sensor!;
        final sn = sensors.feed?.s[sensor]?['n'];
        if (sn != null) m['sensorName'] = '$sn';
        if (snMin != null) {
          m['sensorMin'] = '$snMin';
        } else {
          m.remove('sensorMin');
        }
        if (old != sensor || (m['gegossenSensor'] ?? '').isEmpty) m['gegossenSensor'] = '${sensors.feed?.w[sensor] ?? 0}';
      }
    }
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
        final bytes = await f.readAsBytes();
        final id = await widget.store.uploadPhoto(bytes);
        setState(() => images.add(id));
        // Filament: Marke, Material und Farbe automatisch vom Foto der Rolle erkennen (nur beim ersten Bild der Auswahl)
        if (c.key == 'filament') _picked.add((f.path, bytes));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Bild konnte nicht gespeichert werden: $e')));
      } finally {
        if (mounted) setState(() => uploading--);
      }
    }
    // Filament: alle gewählten Fotos zusammen auswerten (Etikett kann auf einem anderen Foto sein als die Farbe)
    if (c.key == 'filament' && _picked.isNotEmpty && mounted) _recognizeSpool();
  }

  /// Marken (und Hersteller usw.), die du in dieser Kategorie schon erfasst hast
  List<String> _known(String key) {
    final m = <String, String>{};
    for (final it in widget.store.items) {
      if (it.cat != c.key) continue;
      final v = (it.data[key] ?? '').trim();
      if (v.isNotEmpty) m.putIfAbsent(v.toLowerCase(), () => v);
    }
    final l = m.values.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return l;
  }

  /// Angefangene Rolle: gewogenes Gewicht − leere Rolle = Filament, das noch drauf ist.
  /// Das Gewicht der leeren Rolle merkt sich die App je Marke (und beim Eintrag).
  Future<void> _weighCalc() async {
    final brand = (txt['marke']?.text ?? '').trim();
    final prefs = await SharedPreferences.getInstance();
    final saved = (widget.item?.data['rolle'] ?? '').isNotEmpty ? widget.item!.data['rolle']! : (sel['_rolle'] ?? (brand.isNotEmpty ? prefs.getString('spool_${brand.toLowerCase()}') : null) ?? '');
    final total = TextEditingController();
    final empty = TextEditingController(text: saved);
    if (!mounted) return;
    final res = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: const Color(0xFF14181E),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(ctx).bottom),
        child: StatefulBuilder(builder: (ctx, set) {
          final t = double.tryParse(total.text.replaceAll(',', '.'));
          final e = double.tryParse(empty.text.replaceAll(',', '.'));
          final rest = t != null && e != null ? (t - e) : null;
          return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Row(children: [NxEmoji('🧮', size: 20), SizedBox(width: 8), Text('Restmenge berechnen', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700))]),
            const SizedBox(height: 6),
            const Text('Leg die angefangene Rolle auf die Waage. Die App zieht das Gewicht der leeren Rolle ab.', style: TextStyle(color: Colors.white60, fontSize: 13)),
            const SizedBox(height: 16),
            TextField(controller: total, autofocus: true, style: _fs, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: _dec('Rolle gewogen (mit Filament)', '⚖️', suffix: 'g'), onChanged: (_) => set(() {})),
            const SizedBox(height: 12),
            TextField(controller: empty, style: _fs, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: _dec(brand.isEmpty ? 'Leere Rolle wiegt' : 'Leere Rolle ($brand) wiegt', '🧵', suffix: 'g'), onChanged: (_) => set(() {})),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final v in const [['Karton', '140'], ['Kunststoff klein', '180'], ['Kunststoff', '230'], ['Bambu Lab', '250']])
                ActionChip(
                  label: Text('${v[0]} · ${v[1]} g', style: const TextStyle(fontSize: 12)),
                  visualDensity: VisualDensity.compact,
                  shape: const StadiumBorder(),
                  onPressed: () => set(() => empty.text = v[1]),
                ),
            ]),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: c.color.withValues(alpha: .14), borderRadius: BorderRadius.circular(14), border: Border.all(color: c.color.withValues(alpha: .4))),
              child: Text(
                rest == null ? 'Noch drauf: –' : (rest < 0 ? 'Die leere Rolle ist schwerer als das gewogene Gewicht – bitte prüfen.' : 'Noch drauf: ${rest.round()} g Filament'),
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: rest != null && rest < 0 ? const Color(0xFFFF7A6E) : c.color),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: rest == null || rest < 0 ? null : () => Navigator.pop(ctx, ['${rest.round()}', empty.text.trim()]),
              style: FilledButton.styleFrom(backgroundColor: c.color, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              child: const Text('Als Gewicht übernehmen', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ]);
        }),
      ),
    );
    if (res == null || !mounted) return;
    setState(() {
      txt['gewicht']!.text = res[0];
      sel['_rolle'] = res[1];
    });
    if (brand.isNotEmpty && res[1].isNotEmpty) await prefs.setString('spool_${brand.toLowerCase()}', res[1]);
  }

  /// Logo, das bei einem anderen Filament derselben Marke schon gespeichert ist
  String? _brandLogo(String brand) {
    final b = brand.trim().toLowerCase();
    if (b.isEmpty) return null;
    for (final it in widget.store.items) {
      if (it.cat == c.key && it.id != widget.item?.id && (it.data['marke'] ?? '').trim().toLowerCase() == b && (it.data['logo'] ?? '').isNotEmpty) return it.data['logo'];
    }
    return null;
  }

  Future<void> _pickLogo() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 600, imageQuality: 92);
    if (f == null) return;
    setState(() => uploading++);
    try {
      final id = await widget.store.uploadPhoto(await f.readAsBytes());
      if (mounted) setState(() => logo = id);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Logo konnte nicht gespeichert werden: $e')));
    } finally {
      if (mounted) setState(() => uploading--);
    }
  }

  Widget _logoRow() {
    final auto = logo == null ? _brandLogo(txt['marke']?.text ?? '') : null;
    final shown = logo ?? auto;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(children: [
        Container(
          width: 52,
          height: 52,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.color.withValues(alpha: .5))),
          child: shown != null ? Padding(padding: const EdgeInsets.all(4), child: ItemThumb(store: widget.store, id: shown, fit: BoxFit.contain)) : const Center(child: Text('Logo', style: TextStyle(color: Colors.black38, fontSize: 12))),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: auto != null
              ? Text('Logo von „${txt['marke']!.text.trim()}“ gefunden', style: const TextStyle(color: Colors.white70, fontSize: 13))
              : Text(logo == null ? 'Logo der Marke (optional) – z. B. Screenshot von der Website' : 'Logo der Marke', style: const TextStyle(color: Colors.white54, fontSize: 13)),
        ),
        if (auto != null)
          TextButton(onPressed: () => setState(() => logo = auto), child: Text('Übernehmen', style: TextStyle(color: c.color, fontWeight: FontWeight.w700)))
        else ...[
          TextButton(onPressed: _pickLogo, child: Text(logo == null ? 'Hinzufügen' : 'Ändern', style: TextStyle(color: c.color, fontWeight: FontWeight.w700))),
          if (logo != null) IconButton(tooltip: 'Logo entfernen', icon: const Icon(Icons.close, size: 18, color: Colors.white54), onPressed: () => setState(() => logo = null)),
        ],
      ]),
    );
  }

  bool recognizing = false;
  final Map<String, String> _auto = {}; // von der Erkennung gesetzte Werte
  final List<(String, Uint8List)> _picked = []; // Fotos dieser Bearbeitung (für die Rollen-Erkennung)

  Future<void> _recognizeSpool() async {
    setState(() => recognizing = true);
    final g = await SpoolRecognizer.recognizeMany(photos: List.of(_picked), myBrands: _known('marke'));
    if (!mounted) return;
    final filled = <String>[];
    // Feld darf gefüllt werden, wenn es leer ist oder der Wert von einer früheren Erkennung stammt (nicht selbst getippt)
    bool free(String k, String cur) => cur.trim().isEmpty || _auto[k] == cur.trim();
    setState(() {
      recognizing = false;
      if (g.brand != null && free('marke', txt['marke']?.text ?? '')) {
        txt['marke']!.text = g.brand!;
        _auto['marke'] = g.brand!;
      }
      if (g.brand != null) filled.add(g.brand!);
      final mf = c.fields.where((f) => f.key == 'material').firstOrNull;
      if (g.material != null && mf != null && mf.options.any((o) => o.key == g.material)) {
        if (free('material', sel['material'] ?? '')) {
          sel['material'] = g.material!;
          _auto['material'] = g.material!;
        }
        filled.add(mf.options.firstWhere((o) => o.key == g.material).label);
      }
      if (g.color != null) {
        if (free('farbe', txt['farbe']?.text ?? '')) {
          txt['farbe']!.text = g.color!;
          _auto['farbe'] = g.color!;
          if (g.colorHex != null) sel['farbhex'] = g.colorHex!;
        }
        filled.add(g.color!);
      }
      // Name nur vorschlagen, wenn mehr als die Farbe erkannt wurde (Marke oder Material)
      if ((g.brand != null || g.material != null) && free('_name', name.text)) {
        name.text = filled.join(' ');
        _auto['_name'] = name.text;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(filled.isEmpty
          ? (SpoolRecognizer.canRead ? 'Auf den Fotos habe ich nichts Sicheres erkannt – fotografiere am besten das Etikett.' : 'Automatisch erkennen geht nur in der App (nicht im Browser).')
          : '📷 Erkannt: ${filled.join(' · ')} – bitte kurz prüfen'),
    ));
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

  // ───────── Aussehen der Eingabefelder ─────────
  String _emo(Field f) => nxFieldEmoji[f.key] ?? fieldEmoji(f.label);

  InputDecoration _dec(String label, String emoji, {String? hint, String? suffix}) => InputDecoration(
        labelText: label,
        hintText: hint,
        suffixText: suffix,
        isDense: true,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        prefixIcon: Padding(padding: const EdgeInsets.only(left: 12, right: 8), child: NxEmoji(emoji, size: 17)),
        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        filled: true,
        fillColor: Colors.white.withValues(alpha: .06),
        labelStyle: const TextStyle(color: Colors.white60, fontSize: 14),
        floatingLabelStyle: TextStyle(color: c.color, fontSize: 14, fontWeight: FontWeight.w600),
        hintStyle: const TextStyle(color: Colors.white30),
        contentPadding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.white.withValues(alpha: .08))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c.color.withValues(alpha: .8), width: 1.5)),
      );

  static const _fs = TextStyle(fontSize: 16, color: Colors.white);

  /// kurze Felder (Zahlen, kurze Auswahl) dürfen zu zweit nebeneinander stehen
  bool _half(Field f) {
    if (c.key == 'filament' && f.key == 'gewicht') return false;
    if (f.type == 'number') return true;
    if (f.isSelect) return f.options.every((o) => o.label.length <= 16);
    return false;
  }

  Widget _section(String emoji, String title, List<Widget> children) => Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: .38),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: .09)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            NxEmoji(emoji, size: 16),
            const SizedBox(width: 8),
            Text(title, style: TextStyle(color: c.color, fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: .4)),
          ]),
          const SizedBox(height: 12),
          ...children,
        ]),
      );

  /// Felder im Raster: lange über die ganze Breite, kurze zu zweit
  Widget _grid(List<Field> fs) => LayoutBuilder(builder: (ctx, bc) {
        final half = (bc.maxWidth - 10) / 2;
        return Wrap(spacing: 10, runSpacing: 12, children: [
          for (final f in fs) SizedBox(width: _half(f) && bc.maxWidth > 300 ? half : bc.maxWidth, child: _field(f)),
        ]);
      });

  Widget _field(Field f) {
    if (f.key == 'farbe' && c.key == 'filament') {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: hexColor(fc[1]), border: Border.all(color: sel['farbhex'] == fc[1] ? gold : Colors.white24, width: sel['farbhex'] == fc[1] ? 3 : 1)),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 10),
        TextField(controller: txt['farbe'], style: _fs, decoration: _dec('Farbname', '🎨', hint: 'z. B. Galaxy Black')),
      ]);
    }
    if (f.isSelect) {
      final v = sel[f.key];
      return DropdownButtonFormField<String>(
        value: f.options.any((o) => o.key == v) ? v : null,
        isExpanded: true,
        isDense: true,
        style: _fs,
        dropdownColor: const Color(0xFF1B1E24),
        borderRadius: BorderRadius.circular(14),
        icon: const Icon(Icons.expand_more_rounded, color: Colors.white54),
        decoration: _dec(f.label, _emo(f), hint: '–'),
        hint: const Text('–', style: TextStyle(color: Colors.white30)),
        items: [
          DropdownMenuItem(value: '', child: Text('${f.label} – keine Angabe', overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white54, fontStyle: FontStyle.italic))),
          for (final o in f.options) DropdownMenuItem(value: o.key, child: Text(o.label, overflow: TextOverflow.ellipsis)),
        ],
        selectedItemBuilder: (_) => [
          const Text('–', style: TextStyle(color: Colors.white30)),
          for (final o in f.options) Text(o.label, overflow: TextOverflow.ellipsis),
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
    if (f.type == 'range') return _intervalField(f);
    if (f.type == 'datetime-local') return _dateField(f);
    final isNum = f.type == 'number';
    // Einheit aus dem Feldnamen nach hinten: „Preis (€)“ → Feld „Preis“ mit „€“ am Ende
    var label = f.label, suffix = '';
    final mm = RegExp(r'^(.*?)\s*\((€|mm|g|cm|min|EU)\)$').firstMatch(label);
    if (mm != null) {
      label = mm.group(1)!;
      suffix = mm.group(2)!;
    }
    final tf = TextField(
      controller: txt[f.key],
      style: _fs,
      maxLines: f.type == 'area' ? 8 : 1,
      minLines: f.type == 'area' ? 3 : 1,
      textCapitalization: isNum ? TextCapitalization.none : TextCapitalization.sentences,
      keyboardType: isNum ? const TextInputType.numberWithOptions(decimal: true) : (f.type == 'area' ? TextInputType.multiline : TextInputType.text),
      decoration: _dec(label, _emo(f), suffix: suffix.isEmpty ? null : suffix),
      onChanged: (c.key == 'messer' || _remember.contains(f.key)) ? (_) => setState(() {}) : null,
    );
    if (c.key == 'filament' && f.key == 'gewicht') {
      return Row(children: [
        Expanded(child: tf),
        const SizedBox(width: 8),
        FilledButton.tonal(
          onPressed: _weighCalc,
          style: FilledButton.styleFrom(backgroundColor: c.color.withValues(alpha: .2), foregroundColor: c.color, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [NxEmoji('🧮', size: 15), SizedBox(width: 6), Text('Rest berechnen', style: TextStyle(fontWeight: FontWeight.w700))]),
        ),
      ]);
    }
    if (!_remember.contains(f.key)) return tf;
    // schon erfasste Marken/Hersteller als Vorschläge zum Antippen
    final cur = txt[f.key]!.text.trim().toLowerCase();
    final sug = _known(f.key).where((v) => v.toLowerCase() != cur && (cur.isEmpty || v.toLowerCase().contains(cur))).take(12).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      tf,
      if (c.key == 'filament' && f.key == 'marke') _logoRow(),
      if (sug.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Wrap(spacing: 6, runSpacing: 6, children: [
            for (final v in sug)
              ActionChip(
                label: Text(v, style: const TextStyle(fontSize: 13)),
                visualDensity: VisualDensity.compact,
                backgroundColor: c.color.withValues(alpha: .14),
                side: BorderSide(color: c.color.withValues(alpha: .4)),
                shape: const StadiumBorder(),
                onPressed: () => setState(() => txt[f.key]!.text = v),
              ),
          ]),
        ),
    ]);
  }

  static const _remember = {'marke', 'hersteller', 'publisher', 'verlag', 'serie', 'autor', 'regie', 'kueche', 'stahl', 'griff'};

  // ───────── Pflanzen: Gießen ─────────
  static int _wDef(String? w) => w == 'viel' ? 3 : (w == 'wenig' ? 14 : 7);
  static String _ivTxt(int n) => n == 1 ? 'jeden Tag' : 'alle $n Tage';

  Widget _sliderBox({required String emoji, required String label, required String value, required Widget slider, Widget? extra}) => Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .06), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.withValues(alpha: .08))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            NxEmoji(emoji, size: 17),
            const SizedBox(width: 8),
            Expanded(child: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 14))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(color: c.color.withValues(alpha: .18), borderRadius: BorderRadius.circular(20)),
              child: Text(value, style: TextStyle(color: c.color, fontWeight: FontWeight.w800, fontSize: 14)),
            ),
          ]),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(activeTrackColor: c.color, thumbColor: c.color, inactiveTrackColor: Colors.white12, overlayColor: c.color.withValues(alpha: .15), trackHeight: 4),
            child: slider,
          ),
          if (extra != null) extra,
        ]),
      );

  Widget _intervalField(Field f) {
    final ctl = txt[f.key]!;
    final set = int.tryParse(ctl.text);
    final v = (set ?? _wDef(sel['wasser'])).clamp(1, 60);
    return _sliderBox(
      emoji: _emo(f),
      label: f.label,
      value: _ivTxt(v),
      slider: Slider(value: v.toDouble(), min: 1, max: 60, divisions: 59, onChanged: (x) => setState(() => ctl.text = '${x.round()}')),
      extra: set == null ? const Padding(padding: EdgeInsets.only(bottom: 8), child: Text('Vorschlag nach Wasserbedarf – schieben zum Ändern', style: TextStyle(color: Colors.white38, fontSize: 12))) : null,
    );
  }

  static String _two(int n) => n.toString().padLeft(2, '0');
  static String _iso(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}T${_two(d.hour)}:${_two(d.minute)}';

  Widget _dateField(Field f) {
    final ctl = txt[f.key]!;
    final d = DateTime.tryParse(ctl.text);
    final shown = d == null ? '' : '${_two(d.day)}.${_two(d.month)}.${d.year} · ${_two(d.hour)}:${_two(d.minute)} Uhr';
    Future<void> pick() async {
      final now = DateTime.now();
      final day = await showDatePicker(context: context, initialDate: d ?? now, firstDate: DateTime(2000), lastDate: now.add(const Duration(days: 1)), helpText: 'Wann gegossen?', cancelText: 'Abbrechen', confirmText: 'Weiter');
      if (day == null || !mounted) return;
      final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(d ?? now), helpText: 'Uhrzeit', cancelText: 'Abbrechen', confirmText: 'OK', builder: (ctx, ch) => MediaQuery(data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true), child: ch!));
      if (!mounted) return;
      final r = DateTime(day.year, day.month, day.day, t?.hour ?? 12, t?.minute ?? 0);
      setState(() => ctl.text = _iso(r));
    }

    return Row(children: [
      Expanded(
        child: InkWell(
          onTap: pick,
          borderRadius: BorderRadius.circular(14),
          child: InputDecorator(
            decoration: _dec(f.label, _emo(f), hint: 'Tippen zum Wählen'),
            isEmpty: shown.isEmpty,
            child: Text(shown, style: _fs),
          ),
        ),
      ),
      const SizedBox(width: 8),
      FilledButton.tonal(
        onPressed: () => setState(() => ctl.text = _iso(DateTime.now())),
        style: FilledButton.styleFrom(backgroundColor: c.color.withValues(alpha: .2), foregroundColor: c.color, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
        child: const Row(mainAxisSize: MainAxisSize.min, children: [NxEmoji('💧', size: 15), SizedBox(width: 6), Text('Jetzt', style: TextStyle(fontWeight: FontWeight.w700))]),
      ),
    ]);
  }

  /// Feuchtigkeitssensor wählen + ab welcher Bodenfeuchte gegossen werden soll (nur Besitzer)
  List<Widget> _sensorFields() {
    final s = sensors.feed?.s ?? const <String, Map<String, dynamic>>{};
    int no(String id) => int.tryParse(RegExp(r'\d+').firstMatch('${s[id]?['n'] ?? ''}')?.group(0) ?? '') ?? 999;
    final ids = s.keys.toList()..sort((a, b) => no(a).compareTo(no(b)));
    final cur = sensor != null && s.containsKey(sensor) ? sensor : null;
    final mn = (snMin ?? Sensors.minDef(sel['wasser'])).clamp(5, 80);
    String label(String id) {
      final o = s[id]!;
      final m = num.tryParse('${o['m']}');
      return '${o['n'] ?? id}${m != null ? '  ·  ${m.round()} %' : ''}';
    }

    return [
      DropdownButtonFormField<String>(
        value: cur ?? '',
        isExpanded: true,
        isDense: true,
        style: _fs,
        dropdownColor: const Color(0xFF1B1E24),
        borderRadius: BorderRadius.circular(14),
        icon: const Icon(Icons.expand_more_rounded, color: Colors.white54),
        decoration: _dec('Feuchtigkeitssensor', '📡'),
        items: [
          const DropdownMenuItem(value: '', child: Text('Kein Sensor', style: TextStyle(color: Colors.white54, fontStyle: FontStyle.italic))),
          for (final id in ids) DropdownMenuItem(value: id, child: Text(label(id), overflow: TextOverflow.ellipsis)),
        ],
        onChanged: (x) => setState(() => sensor = (x ?? '').isEmpty ? null : x),
      ),
      if (cur != null) ...[
        const SizedBox(height: 12),
        _sliderBox(
          emoji: '💧',
          label: 'Gießen ab Bodenfeuchte',
          value: '$mn %',
          slider: Slider(value: mn.toDouble(), min: 5, max: 80, divisions: 75, onChanged: (x) => setState(() => snMin = x.round())),
          extra: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(snMin == null ? 'Vorschlag nach Wasserbedarf – schieben zum Ändern' : 'Fällt die Feuchte unter $mn %, zeigt Nexus „Gießen!“', style: const TextStyle(color: Colors.white38, fontSize: 12)),
          ),
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final fields = c.fields.where((f) => f.key != 'farbhex').toList();
    const money = {'preis', 'wert', 'anzahl', 'stueck'};
    final plant = c.key == 'pflanzen';
    final water = plant ? fields.where((f) => f.key == 'giessen' || f.key == 'gegossen').toList() : <Field>[];
    // „Limitiert auf“ und „Eigene Nummer“ nur zeigen, wenn „Limitiert: Ja“ gewählt ist
    final hasLim = fields.any((f) => f.key == 'limitiert');
    fields.removeWhere((f) => hasLim && (f.key == 'auflage' || f.key == 'limnr') && sel['limitiert'] != 'ja');
    final props = fields.where((f) => !money.contains(f.key) && !water.contains(f)).toList();
    final value = fields.where((f) => money.contains(f.key)).toList();
    final withSensor = plant && sensors.on && (sensor ?? '').isNotEmpty;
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
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
            SizedBox(
              height: 104,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (var i = 0; i < images.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Stack(children: [
                      ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(width: 104, height: 104, child: ItemThumb(store: widget.store, id: images[i]))),
                      if (i == 0)
                        Positioned(
                          left: 6,
                          bottom: 6,
                          child: Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: c.color, borderRadius: BorderRadius.circular(6)), child: const Text('Hauptbild', style: TextStyle(fontSize: 10, color: Colors.black, fontWeight: FontWeight.w700))),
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
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 104,
                      decoration: BoxDecoration(color: Colors.black.withValues(alpha: .3), borderRadius: BorderRadius.circular(14), border: Border.all(color: c.color.withValues(alpha: .5))),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_a_photo_outlined, color: c.color), const SizedBox(height: 4), const Text('Bild', style: TextStyle(fontSize: 12))]),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 6),
            Text(c.key == 'filament' ? 'Bis zu 8 Bilder. Foto vom Etikett → Marke, Material und Farbe werden erkannt.' : 'Bis zu 8 Bilder. Mit ☆ legst du das Hauptbild fest.', style: const TextStyle(color: Colors.white54, fontSize: 12)),
            if (recognizing) Padding(padding: const EdgeInsets.only(top: 8), child: Row(children: [SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: c.color)), const SizedBox(width: 10), const Text('Rolle wird erkannt …', style: TextStyle(color: Colors.white70, fontSize: 13))])),
            _section('✏️', 'NAME', [
              TextField(controller: name, style: const TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.w600), textCapitalization: TextCapitalization.sentences, decoration: _dec('Name', '✏️'), onChanged: (_) => setState(() {})),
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
            ]),
            if (props.isNotEmpty) _section('🏷️', 'EIGENSCHAFTEN', [_grid(props)]),
            if (plant && (water.isNotEmpty || sensors.on))
              _section('💧', 'GIESSEN', [
                if (sensors.on) ..._sensorFields(),
                for (final f in water)
                  if (!(withSensor && f.key == 'giessen')) Padding(padding: const EdgeInsets.only(top: 12), child: _field(f)),
                if (withSensor) const Padding(padding: EdgeInsets.only(top: 8), child: Text('Mit Sensor erkennt Nexus das Gießen selbst – ein festes Intervall braucht es dann nicht.', style: TextStyle(color: Colors.white38, fontSize: 12))),
              ]),
            if (value.isNotEmpty) _section('💶', 'WERT & ANZAHL', [_grid(value)]),
            _section('📝', 'NOTIZ', [
              TextField(controller: note, style: _fs, maxLines: 6, minLines: 2, textCapitalization: TextCapitalization.sentences, decoration: _dec('Notiz (optional)', '📝')),
            ]),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: busy || uploading > 0 ? null : _save,
              style: FilledButton.styleFrom(backgroundColor: c.color, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: Text(busy ? 'Speichert …' : 'Speichern', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ),
          ]),
        ),
      ),
    );
  }
}
