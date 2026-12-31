import 'package:flutter/material.dart';

import 'sensor.dart';
import 'store.dart';

/// Empfohlene Gieß-Grenze (Bodenfeuchte in %) je Pflanzengruppe – Richtwerte für kapazitive Sensoren.
/// Regenwald-Pflanzen wollen gleichmäßig feucht bleiben, Sukkulenten fast trocken.
class PlantNeed {
  const PlantNeed(this.min, this.group);
  final int min;
  final String group;

  static const _rules = <(String, int, String)>[
    // Pfeilwurzgewächse (Maranta, Calathea …): nie ganz austrocknen lassen
    (r'maranta|calathea|goeppertia|ctenanthe|stromanthe|marantaceae', 35, 'Pfeilwurzgewächs – gleichmäßig feucht'),
    (r'farn|nephrolepis|asplenium|adiantum|pteris|davallia|polypodium|blechnum|fittonia|selaginella', 40, 'Farn / Mosaikpflanze – mag es dauerhaft feucht'),
    (r'spathiphyllum|einblatt|colocasia|cyperus', 38, 'Feuchtigkeitsliebend'),
    (r'musa|banane|ensete|strelitzia|paradiesvogel', 35, 'Banane & Verwandte – viel Wasser'),
    (r'alocasia|anthurium|syngonium|caladium|begonia|aglaonema|dieffenbachia', 30, 'Tropisch, leicht feucht halten'),
    (r'monstera|philodendron|epipremnum|efeutute|scindapsus|rhaphidophora|araceae', 25, 'Aronstab – obere Erde darf abtrocknen'),
    (r'ficus|pilea|tradescantia|chlorophytum|grünlilie|dracaena|drachenbaum|yucca|schefflera|areca|dypsis|kentia|chamaedorea|palme', 22, 'Darf zwischendurch etwas abtrocknen'),
    (r'hoya|peperomia|rhipsalis|ceropegia|senecio|curio', 15, 'Halbsukkulent – fast trocken werden lassen'),
    (r'orchid|phalaenopsis', 15, 'Orchidee (Rinde) – Sensor nur grob'),
    (r'sansevieria|dracaena trifasciata|bogenhanf|zamioculcas|glücksfeder|kakt|cact|aloe|echeveria|crassula|haworthia|euphorbia|sukkulent|succulent|beaucarnea|elefantenfuß', 10, 'Sukkulent – trocken werden lassen'),
  ];

  /// Vorschlag aus Gattung, Familie und Name; null = keine Gruppe erkannt
  static PlantNeed? of(Item it) {
    final t = '${it.data['gattung'] ?? ''} ${it.data['familie'] ?? ''} ${it.name}'.toLowerCase();
    for (final r in _rules) {
      if (RegExp(r.$1).hasMatch(t)) return PlantNeed(r.$2, r.$3);
    }
    return null;
  }
}

/// Alle Pflanzen mit Sensor durchgehen: aktuelle Gieß-Grenze ↔ Vorschlag, auswählen und übernehmen
Future<void> showPlantNeedCheck(BuildContext context, Store store) async {
  final plants = store.items.where((it) => it.cat == 'pflanzen' && (it.data['sensor'] ?? '').isNotEmpty).toList()..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  final rows = [
    for (final it in plants)
      (it: it, cur: sensors.minOf(it), need: PlantNeed.of(it)),
  ];
  final pick = <String>{for (final r in rows) if (r.need != null && r.need!.min != r.cur) r.it.id};
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: const Color(0xFF14181E),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .85,
        maxChildSize: .95,
        builder: (ctx, sc) => Column(children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 6),
            child: Text('💧 Gieß-Grenzen prüfen', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Text('Vorschlag nach Pflanzenart (Gattung/Familie/Name). Angehakte Pflanzen bekommen den neuen Wert. Richtwerte – je nach Erde und Topf kannst du später feinjustieren.', style: TextStyle(color: Colors.white60, fontSize: 13)),
          ),
          Expanded(
            child: rows.isEmpty
                ? const Center(child: Text('Keine Pflanze mit Sensor gefunden.', style: TextStyle(color: Colors.white54)))
                : ListView(controller: sc, children: [
                    for (final r in rows)
                      CheckboxListTile(
                        value: pick.contains(r.it.id),
                        onChanged: r.need == null || r.need!.min == r.cur ? null : (v) => set(() => v == true ? pick.add(r.it.id) : pick.remove(r.it.id)),
                        activeColor: const Color(0xFF7BD389),
                        title: Text(r.it.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(
                          r.need == null ? 'jetzt ${r.cur} % · Art nicht erkannt – bitte Gattung eintragen' : '${r.need!.group}\njetzt ${r.cur} %  →  Vorschlag ${r.need!.min} %${r.need!.min == r.cur ? '  ✓ passt' : ''}',
                          style: TextStyle(fontSize: 12.5, color: r.need != null && r.need!.min == r.cur ? const Color(0xFF7BD389) : Colors.white60),
                        ),
                        isThreeLine: r.need != null,
                      ),
                  ]),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: FilledButton(
                onPressed: pick.isEmpty ? null : () => Navigator.pop(ctx, true),
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF7BD389), foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14), minimumSize: const Size.fromHeight(48)),
                child: Text(pick.isEmpty ? 'Alles passt' : '${pick.length} Pflanzen übernehmen', style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ),
        ]),
      ),
    ),
  );
  if (ok != true) return;
  var n = 0;
  for (final r in rows) {
    if (!pick.contains(r.it.id) || r.need == null) continue;
    final d = Map<String, String>.from(r.it.data)..['sensorMin'] = '${r.need!.min}';
    await store.saveItem(old: r.it, name: r.it.name, cat: r.it.cat, data: d, note: r.it.note, images: r.it.images);
    n++;
  }
  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('💧 Gieß-Grenze bei $n Pflanzen angepasst')));
}
