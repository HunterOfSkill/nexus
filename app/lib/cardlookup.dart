import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

/// Sammelkarten in freien Kartendatenbanken suchen und Felder ausfüllen.
/// Pokémon: TCGdex (frei, ohne Schlüssel, mit Cardmarket-Preisen) · Magic: Scryfall · Yu-Gi-Oh!: YGOPRODeck.
/// Hinweis Scryfall: deren Daten dürfen nicht hinter eine Bezahlschranke – die Suche ist deshalb für alle frei.
class CardHit {
  CardHit({required this.game, required this.name, this.set = '', this.number = '', this.year = '', this.rarity = '', this.rarityRaw = '', this.lang = '', this.value, this.image = '', this.detailId = '', this.setId = ''});
  final String game, name;
  String set, number, year, rarity, rarityRaw, lang, image, detailId, setId;
  double? value;
}

class CardLookup {
  static const _hdr = {'Accept': 'application/json', 'User-Agent': 'NexusCollectorApp/2.4'};

  static Future<dynamic> _get(String url) async {
    final r = await http.get(Uri.parse(url), headers: _hdr).timeout(const Duration(seconds: 12));
    if (r.statusCode == 404) return null;
    if (r.statusCode != 200) throw Exception('Server antwortet nicht (${r.statusCode})');
    return jsonDecode(utf8.decode(r.bodyBytes));
  }

  /// Seltenheit aus den Datenbanken auf die Auswahl der App abbilden
  static String mapRarity(String r) {
    final s = r.toLowerCase();
    if (s.isEmpty) return '';
    if (s.contains('promo')) return 'promo';
    if (s.contains('secret') || s.contains('hyper') || s.contains('starlight') || s.contains('ghost')) return 'secret';
    if (s.contains('illustration') || s.contains('special art') || s.contains('art rare')) return 'illu';
    if (s.contains('ultra') || s.contains('double') || s.contains('mythic') || s.contains('super rare') || RegExp(r'\b(ex|gx|vmax|vstar|v)\b').hasMatch(s)) return 'ultra';
    if (s.contains('holo')) return 'holo';
    if (s.contains('uncommon') || s.contains('nicht so häufig')) return 'uncommon';
    if (s.contains('common') || s.contains('häufig')) return 'common';
    if (s.contains('rare') || s.contains('selten')) return 'rare';
    return '';
  }

  static Future<List<CardHit>> search(String game, String q) async {
    q = q.trim();
    if (q.isEmpty) return [];
    final e = Uri.encodeQueryComponent(q);
    switch (game) {
      case 'magic':
        final j = await _get('https://api.scryfall.com/cards/search?q=$e&unique=prints&order=released&include_multilingual=true');
        final out = <CardHit>[];
        for (final c in ((j?['data'] as List?) ?? []).take(40)) {
          final img = (c['image_uris']?['small']) ?? ((c['card_faces'] as List?)?.first?['image_uris']?['small']) ?? '';
          final eur = double.tryParse('${c['prices']?['eur'] ?? c['prices']?['eur_foil'] ?? ''}');
          out.add(CardHit(
            game: 'magic',
            name: '${c['printed_name'] ?? c['name']}',
            set: '${c['set_name'] ?? ''}',
            number: '${c['collector_number'] ?? ''}',
            year: '${c['released_at'] ?? ''}'.split('-').first,
            rarityRaw: '${c['rarity'] ?? ''}',
            rarity: mapRarity('${c['rarity'] ?? ''}'),
            lang: '${c['lang'] ?? ''}' == 'de' ? 'de' : ('${c['lang'] ?? ''}' == 'ja' ? 'jp' : ('${c['lang'] ?? ''}' == 'en' ? 'en' : '')),
            value: eur,
            image: '$img',
          ));
        }
        return out;
      case 'yugioh':
        final j = await _get('https://db.ygoprodeck.com/api/v7/cardinfo.php?fname=$e&language=de');
        final out = <CardHit>[];
        for (final c in ((j?['data'] as List?) ?? []).take(15)) {
          final img = ((c['card_images'] as List?)?.first?['image_url_small']) ?? '';
          final eur = double.tryParse('${(c['card_prices'] as List?)?.first?['cardmarket_price'] ?? ''}');
          final sets = (c['card_sets'] as List?) ?? const [];
          if (sets.isEmpty) {
            out.add(CardHit(game: 'yugioh', name: '${c['name']}', lang: 'de', value: (eur ?? 0) > 0 ? eur : null, image: '$img'));
          }
          for (final s in sets.take(6)) {
            out.add(CardHit(
              game: 'yugioh',
              name: '${c['name']}',
              set: '${s['set_name'] ?? ''}',
              number: '${s['set_code'] ?? ''}',
              rarityRaw: '${s['set_rarity'] ?? ''}',
              rarity: mapRarity('${s['set_rarity'] ?? ''}'),
              lang: 'de',
              value: (eur ?? 0) > 0 ? eur : null,
              image: '$img',
            ));
          }
        }
        return out;
      default: // Pokémon
        final j = await _get('https://api.tcgdex.net/v2/de/cards?name=$e');
        final out = <CardHit>[];
        for (final c in ((j as List?) ?? []).take(40)) {
          final img = c['image'] == null ? '' : '${c['image']}/low.webp';
          out.add(CardHit(game: 'pokemon', name: '${c['name']}', set: '${c['id']}'.split('-').first, number: '${c['localId'] ?? ''}', lang: 'de', image: img, detailId: '${c['id']}'));
        }
        return out;
    }
  }

  /// Pokémon: Details (Set, Seltenheit, Preis, Jahr) erst beim Antippen laden
  static Future<CardHit> details(CardHit h) async {
    if (h.game != 'pokemon' || h.detailId.isEmpty) return h;
    final c = await _get('https://api.tcgdex.net/v2/de/cards/${Uri.encodeComponent(h.detailId)}');
    if (c == null) return h;
    h.set = '${c['set']?['name'] ?? ''}';
    h.setId = '${c['set']?['id'] ?? ''}';
    final tot = c['set']?['cardCount']?['official'];
    h.number = tot != null ? '${c['localId']}/$tot' : '${c['localId'] ?? h.number}';
    h.rarityRaw = '${c['rarity'] ?? ''}';
    h.rarity = mapRarity(h.rarityRaw);
    final cm = c['pricing']?['cardmarket'];
    if (cm != null) {
      final v = cm['trend'] ?? cm['avg'] ?? cm['trend-holo'] ?? cm['avg-holo'];
      h.value = v is num ? v.toDouble() : double.tryParse('$v');
    }
    if (h.setId.isNotEmpty) {
      try {
        final s = await _get('https://api.tcgdex.net/v2/de/sets/${Uri.encodeComponent(h.setId)}');
        h.year = '${s?['releaseDate'] ?? ''}'.split('-').first;
      } catch (_) {}
    }
    return h;
  }
}

String _eur(double v) => '${v.toStringAsFixed(2).replaceAll('.', ',')} €';

/// Suchfenster: Spiel wählen, Namen eingeben, Treffer antippen → zurück an das Formular
class CardSearchSheet extends StatefulWidget {
  const CardSearchSheet({super.key, required this.game, required this.query});
  final String game, query;
  @override
  State<CardSearchSheet> createState() => _CardSearchSheetState();
}

class _CardSearchSheetState extends State<CardSearchSheet> {
  late String game = const ['pokemon', 'magic', 'yugioh'].contains(widget.game) ? widget.game : 'pokemon';
  late final TextEditingController q = TextEditingController(text: widget.query);
  List<CardHit>? hits;
  String? err;
  bool busy = false, opening = false;

  @override
  void initState() {
    super.initState();
    if (widget.query.trim().isNotEmpty) _run();
  }

  Future<void> _run() async {
    setState(() {
      busy = true;
      err = null;
    });
    try {
      final r = await CardLookup.search(game, q.text);
      if (mounted) setState(() => hits = r);
    } catch (e) {
      if (mounted) setState(() => err = 'Suche hat nicht geklappt – bitte später nochmal versuchen.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _pick(CardHit h) async {
    setState(() => opening = true);
    try {
      final d = await CardLookup.details(h);
      if (mounted) Navigator.pop(context, d);
    } catch (_) {
      if (mounted) Navigator.pop(context, h);
    }
  }

  @override
  Widget build(BuildContext context) {
    const src = {'pokemon': 'TCGdex', 'magic': 'Scryfall', 'yugioh': 'YGOPRODeck'};
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .8,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'pokemon', label: Text('Pokémon')),
                ButtonSegment(value: 'magic', label: Text('Magic')),
                ButtonSegment(value: 'yugioh', label: Text('Yu-Gi-Oh!')),
              ],
              selected: {game},
              onSelectionChanged: (s) {
                setState(() => game = s.first);
                if (q.text.trim().isNotEmpty) _run();
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: q,
              autofocus: widget.query.trim().isEmpty,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _run(),
              decoration: InputDecoration(
                labelText: 'Kartenname (z. B. Glurak, Lightning Bolt)',
                suffixIcon: IconButton(icon: const Icon(Icons.search), onPressed: _run),
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (busy || opening) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: err != null
                ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(err!, textAlign: TextAlign.center)))
                : hits == null
                    ? const Center(child: Text('Namen eingeben und suchen', style: TextStyle(color: Colors.white60)))
                    : hits!.isEmpty
                        ? const Center(child: Text('Nichts gefunden – anders schreiben oder anderes Spiel wählen', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)))
                        : ListView.builder(
                            itemCount: hits!.length,
                            itemBuilder: (_, i) {
                              final h = hits![i];
                              final sub = [if (h.set.isNotEmpty) h.set, if (h.number.isNotEmpty) '#${h.number}', if (h.rarityRaw.isNotEmpty) h.rarityRaw, if (h.year.isNotEmpty) h.year].join(' · ');
                              return ListTile(
                                onTap: opening ? null : () => _pick(h),
                                leading: SizedBox(
                                  width: 42,
                                  child: h.image.isEmpty
                                      ? const Icon(Icons.style_outlined)
                                      : Image.network(h.image, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.style_outlined)),
                                ),
                                title: Text(h.name),
                                subtitle: sub.isEmpty ? null : Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis),
                                trailing: h.value != null ? Text('ca. ${_eur(h.value!)}', style: const TextStyle(fontWeight: FontWeight.w600)) : null,
                              );
                            },
                          ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Text('Kartendaten: ${src[game]} · Preise sind Richtwerte (Cardmarket) und können abweichen.', style: const TextStyle(color: Colors.white54, fontSize: 11.5), textAlign: TextAlign.center),
          ),
        ]),
      ),
    );
  }
}
