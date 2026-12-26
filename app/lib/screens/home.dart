import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../catalog.dart';
import '../knife.dart';
import '../demo_store.dart';
import '../main.dart' show app, card, gold;
import '../store.dart';
import 'category_edit.dart';
import 'detail.dart';
import 'edit.dart';
import 'paywall.dart';
import 'settings.dart';

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

enum Sort { newest, name, price }

class _HomeState extends State<Home> {
  String sel = 'alle';
  String q = '';
  Sort sort = Sort.newest;
  Store get store => app.store;

  /// Neuer Artikel: erst mit Abo (oder Konto von vor dem Store-Start) – im Demo-Modus öffnet sich das Abo-Fenster
  Future<void> addItem(NxCategory c) async {
    if (!app.canEdit) {
      showPaywall(context, reason: 'demo');
      return;
    }
    await Navigator.push(context, MaterialPageRoute(builder: (_) => EditScreen(store: store, cat: c)));
  }

  void pickCategoryToAdd() {
    final cats = store.visCats;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          for (final c in cats)
            ListTile(
              leading: CircleAvatar(backgroundColor: c.color, child: Text(c.ini, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w700))),
              title: Text(c.addLabel),
              onTap: () {
                Navigator.pop(ctx);
                addItem(c);
              },
            ),
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.add)),
            title: const Text('Neue Kategorie anlegen'),
            onTap: () {
              Navigator.pop(ctx);
              newCategory();
            },
          ),
        ]),
      ),
    );
  }

  void newCategory() {
    if (!app.canEdit) {
      showPaywall(context, reason: 'demo');
      return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => CategoryEdit(store: store)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final store = app.store;
        final vis = store.visCats;
        final visKeys = vis.map((c) => c.key).toSet();
        if (sel != 'alle' && !visKeys.contains(sel)) sel = 'alle';
        final counts = <String, int>{};
        for (final i in store.items) {
          counts[i.cat] = (counts[i.cat] ?? 0) + 1;
        }
        final qq = katNorm(q);
        var shown = store.items.where((i) {
          if (!visKeys.contains(i.cat)) return false;
          if (sel != 'alle' && i.cat != sel) return false;
          if (qq.isEmpty) return true;
          return katNorm([i.name, i.note, ...i.data.values].join(' ')).contains(qq);
        }).toList();
        switch (sort) {
          case Sort.newest:
            shown.sort((a, b) => b.ts.compareTo(a.ts));
          case Sort.name:
            shown.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
          case Sort.price:
            shown.sort((a, b) => (b.price ?? -1).compareTo(a.price ?? -1));
        }
        final w = MediaQuery.sizeOf(context).width;
        final cols = w > 1100 ? 5 : w > 800 ? 4 : w > 560 ? 3 : 2;
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: CustomScrollView(slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 8, 4),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('NEXUS', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: 4, color: gold)),
                        if (app.premium)
                          const Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 10, children: [
                            Text("The Collector's App", style: TextStyle(color: Color(0xFFF2C94C), fontWeight: FontWeight.w700)),
                            Text('★ PREMIUM', style: TextStyle(color: Color(0xFFF2C94C), fontWeight: FontWeight.w800, letterSpacing: 2.4, fontSize: 13)),
                          ])
                        else
                          const Text("The Collector's App", style: TextStyle(color: Colors.white60)),
                      ]),
                    ),
                    IconButton(
                      tooltip: 'Einstellungen',
                      icon: const Icon(Icons.settings_outlined),
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
                    ),
                  ]),
                ),
              ),
              if (store is DemoStore)
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(14, 8, 14, 4),
                    padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                    decoration: BoxDecoration(color: gold.withValues(alpha: .12), border: Border.all(color: gold.withValues(alpha: .6)), borderRadius: BorderRadius.circular(16)),
                    child: Row(children: [
                      const Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Demo-Modus', style: TextStyle(fontWeight: FontWeight.w800)),
                          Text('Erfundene Beispiele zum Ausprobieren. Deine eigene Sammlung legst du mit Premium an.', style: TextStyle(fontSize: 13, color: Colors.white70)),
                        ]),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(onPressed: () => showPaywall(context), style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black), child: const Text('Premium')),
                    ]),
                  ),
                ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 48,
                  child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14), children: [
                    _chip('Alle', sel == 'alle', gold, () => setState(() => sel = 'alle'), count: vis.fold<int>(0, (s, c) => s + (counts[c.key] ?? 0))),
                    for (final c in vis) _chip(c.name, sel == c.key, c.color, () => setState(() => sel = c.key), count: counts[c.key] ?? 0),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                      child: ActionChip(avatar: const Icon(Icons.add, size: 18), label: const Text('Kategorie'), onPressed: newCategory),
                    ),
                  ]),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
                  child: Row(children: [
                    Expanded(
                      child: TextField(
                        decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Suchen …', isDense: true),
                        onChanged: (v) => setState(() => q = v),
                      ),
                    ),
                    PopupMenuButton<Sort>(
                      tooltip: 'Sortieren',
                      icon: const Icon(Icons.swap_vert),
                      initialValue: sort,
                      onSelected: (s) => setState(() => sort = s),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: Sort.newest, child: Text('Neueste zuerst')),
                        PopupMenuItem(value: Sort.name, child: Text('Name A–Z')),
                        PopupMenuItem(value: Sort.price, child: Text('Preis (höchster zuerst)')),
                      ],
                    ),
                  ]),
                ),
              ),
              if (!store.loaded)
                const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
              else if (shown.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(q.isNotEmpty ? 'Nichts gefunden für „$q“' : 'Noch keine Einträge. Tippe unten auf „Neu“.', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60)),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 100),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: .66),
                    delegate: SliverChildBuilderDelegate(
                      (ctx, i) => ItemCard(store: store, item: shown[i]),
                      childCount: shown.length,
                    ),
                  ),
                ),
            ]),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () {
              if (sel != 'alle') {
                final c = store.cat(sel);
                if (c != null) {
                  addItem(c);
                  return;
                }
              }
              pickCategoryToAdd();
            },
            backgroundColor: sel != 'alle' ? (store.cat(sel)?.color ?? gold) : gold,
            foregroundColor: Colors.black,
            icon: const Icon(Icons.add),
            label: Text(sel != 'alle' ? (store.cat(sel)?.addLabel ?? 'Neu') : 'Neu'),
          ),
        );
      },
    );
  }

  Widget _chip(String label, bool on, Color c, VoidCallback tap, {int? count}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: ChoiceChip(
          label: Text(count == null ? label : '$label ($count)'),
          selected: on,
          onSelected: (_) => tap(),
          selectedColor: c.withValues(alpha: .35),
          side: BorderSide(color: on ? c : Colors.white24),
          showCheckmark: false,
        ),
      );
}

/// Vorschaubild aus der Sammlung (lädt nach und wiederholt bei Fehlern)
class ItemThumb extends StatelessWidget {
  const ItemThumb({super.key, required this.store, required this.id, this.full = false, this.fit = BoxFit.cover});
  final Store store;
  final String id;
  final bool full;
  final BoxFit fit;
  @override
  Widget build(BuildContext context) {
    final cached = full ? store.cachedPhoto(id) : store.cachedThumb(id);
    if (cached != null) return Image.memory(cached, fit: fit, gaplessPlayback: true);
    return FutureBuilder<Uint8List?>(
      future: full ? store.photo(id) : store.thumb(id),
      builder: (ctx, s) {
        final b = s.data ?? (full ? store.cachedThumb(id) : null);
        if (b != null) return Image.memory(b, fit: fit, gaplessPlayback: true);
        return Container(color: Colors.white.withValues(alpha: .05), child: const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))));
      },
    );
  }
}

/// Farbiges Abzeichen für § 42a WaffG (grün = konform, rot = Führverbot / verboten)
Widget badge42a(String? v) {
  if (v == null || v.isEmpty) return const SizedBox.shrink();
  final ok = v == 'ja';
  final txt = ok ? '✓ § 42a-konform' : v == 'verbot' ? '✕ Verbotener Gegenstand' : '✕ § 42a: Führverbot';
  final c = ok ? const Color(0xFF7FE0A0) : const Color(0xFFFF7A6E);
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(color: c.withValues(alpha: .14), border: Border.all(color: c.withValues(alpha: .8)), borderRadius: BorderRadius.circular(999)),
    child: Text(txt, style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w700)),
  );
}

String? p42aOf(Item it) => it.cat != 'messer' ? null : ((it.data['p42a'] ?? '').isNotEmpty ? it.data['p42a'] : nx42a(it.name, it.data));

class ItemCard extends StatelessWidget {
  const ItemCard({super.key, required this.store, required this.item});
  final Store store;
  final Item item;
  @override
  Widget build(BuildContext context) {
    final c = store.cat(item.cat);
    final color = c?.color ?? gold;
    final chips = <String>[];
    for (final k in (c?.group ?? const <String>[])) {
      if (k == 'p42a') continue;
      final f = c!.field(k);
      final v = f?.show(item.data[k]) ?? '';
      if (v.isNotEmpty) chips.add(k == 'laenge' && item.cat == 'messer' ? '$v mm' : v);
      if (chips.length >= 3) break;
    }
    final p = item.price;
    return Material(
      color: card,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(store: store, id: item.id))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            flex: 5,
            child: Stack(fit: StackFit.expand, children: [
              if (item.images.isNotEmpty)
                ItemThumb(store: store, id: item.images.first)
              else if (item.cat == 'filament')
                Container(color: color.withValues(alpha: .12), child: Center(child: Icon(Icons.album, size: 64, color: hexColor(item.data['farbhex'], color))))
              else
                Container(color: color.withValues(alpha: .12), child: Center(child: Text(c?.ini ?? '?', style: TextStyle(fontSize: 46, fontWeight: FontWeight.w700, color: color.withValues(alpha: .6))))),
              if (item.images.length > 1)
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(999)),
                    child: Text('${item.images.length}', style: const TextStyle(fontSize: 12)),
                  ),
                ),
            ]),
          ),
          Container(height: 3, color: color),
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, height: 1.2)),
                Text(c?.name ?? item.cat, style: TextStyle(color: color, fontSize: 12)),
                const SizedBox(height: 6),
                if (item.cat == 'messer') badge42a(p42aOf(item)),
                const SizedBox(height: 4),
                Expanded(
                  child: Wrap(spacing: 4, runSpacing: 4, clipBehavior: Clip.hardEdge, children: [
                    for (final t in chips)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(border: Border.all(color: Colors.white24), borderRadius: BorderRadius.circular(999)),
                        child: Text(t, style: const TextStyle(fontSize: 11), overflow: TextOverflow.ellipsis),
                      ),
                  ]),
                ),
                if (p != null) Align(alignment: Alignment.centerRight, child: Text('${p.toStringAsFixed(2).replaceAll('.', ',')} €', style: const TextStyle(fontWeight: FontWeight.w800))),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
