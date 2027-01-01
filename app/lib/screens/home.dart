import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../catalog.dart';
import '../app_state.dart';
import '../knife.dart';
import '../main.dart' show app;
import '../nx_fx.dart' show pflScroll;
import '../nx_ui.dart';
import '../sensor.dart';
import '../store.dart';
import '../nfc.dart';
import '../spool_gauge.dart';
import '../plant_need.dart';
import '../reload_stub.dart' if (dart.library.js_interop) '../reload_web.dart';
import 'category_edit.dart';
import 'detail.dart';
import 'edit.dart';
import 'login.dart';
import 'paywall.dart';
import 'settings.dart';

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

enum Sort { newest, name, price, sensor }

const _layNames = ['klein', 'mittel', 'groß'];

class _HomeState extends State<Home> {
  // Ankerpunkte für die Tipps-Sprechblasen (schweben über allem)
  final _hintCats = LayerLink();
  final _hintCards = LayerLink();
  String sel = 'alle';
  String q = '';
  bool searching = false;
  Sort sort = Sort.newest;
  bool snMode = false; // Sensoren-Ansicht (nur Besitzer, Pflanzen)
  int lay = 1; // 0 klein, 1 mittel, 2 groß
  bool dragging = false;
  bool overBin = false;
  String? overCat; // Kategorie, über der gerade eine andere schwebt (Sortieren)
  String? dragCat; // Kategorie, die gerade gezogen wird
  String? dragPill, overPill; // Knöpfe oben verschieben

  void _applyOrder(List<String> order) {
    setState(() {
      overCat = null;
      dragCat = null;
      dragging = false;
      overBin = false;
    });
    HapticFeedback.mediumImpact();
    store.setVis(Store.visList(order));
  }
  int _taps = 0;
  Timer? _tapT;
  final _search = TextEditingController();

  Store get store => app.store;

  @override
  void dispose() {
    _tapT?.cancel();
    _search.dispose();
    super.dispose();
  }

  /// Neuer Artikel: ohne Abo bis zu 12 eigene (egal in welcher Kategorie), danach öffnet sich das Abo-Fenster
  Future<void> addItem(NxCategory c) async {
    if (!app.canAdd) {
      showPaywall(context, reason: 'limit');
      return;
    }
    await Navigator.push(context, MaterialPageRoute(builder: (_) => EditScreen(store: store, cat: c)));
  }

  void newCategory() {
    if (!app.canCustom) {
      showPaywall(context, reason: 'cats');
      return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => CategoryEdit(store: store)));
  }

  /// Logo: einmal tippen = zurück zu „Alle“, fünfmal schnell = Admin (Anmelden bzw. Demo an/aus)
  void logoTap() {
    _taps++;
    _tapT?.cancel();
    _tapT = Timer(const Duration(milliseconds: 1600), () => _taps = 0);
    if (_taps >= 5) {
      _taps = 0;
      _admin();
      return;
    }
    setState(() {
      sel = 'alle';
      q = '';
      searching = false;
      _search.clear();
    });
  }

  void _admin() {
    HapticFeedback.mediumImpact();
    if (app.owner) {
      app.setDemo(!app.demoPref);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(app.demoPref ? 'Demo-Modus an – so sehen es Leute ohne Abo' : 'Demo-Modus aus – deine Sammlung')));
    } else if (app.cloudAvailable && app.user == null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
    } else if (!app.cloudAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Die Anmeldung kommt mit dem nächsten Update (Firebase-Datei fehlt noch).')));
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
    }
  }

  void pickCategory(List<NxCategory> vis, Map<String, int> counts) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF121820),
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          ListTile(
            title: Text('Alle Kategorien (${vis.length})', style: TextStyle(fontWeight: sel == 'alle' ? FontWeight.w700 : FontWeight.w400)),
            onTap: () {
              Navigator.pop(ctx);
              setState(() => sel = 'alle');
            },
          ),
          for (final c in vis)
            ListTile(
              leading: Container(width: 14, height: 14, decoration: BoxDecoration(color: lighter(baseOf(c), .2), shape: BoxShape.circle)),
              title: Text('${c.name} (${counts[c.key] ?? 0})', style: TextStyle(fontWeight: sel == c.key ? FontWeight.w700 : FontWeight.w400)),
              onTap: () {
                Navigator.pop(ctx);
                setState(() => sel = c.key);
              },
            ),
          ListTile(
            leading: const Icon(Icons.add),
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

  /// Karte lange drücken → in den Mülleimer ziehen
  Widget _dragCard(Item it, Store st, bool small) {
    return LongPressDraggable<Object>(
      data: it,
      delay: const Duration(milliseconds: 450),
      hapticFeedbackOnStart: true,
      onDragStarted: () => setState(() => dragging = true),
      onDragEnd: (_) => setState(() {
        dragging = false;
        overBin = false;
      }),
      feedback: Material(
        color: Colors.transparent,
        child: Transform.rotate(
          angle: -.03,
          child: Container(
            width: 230,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: const Color(0xFF161C24).withValues(alpha: .95), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white24), boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 18)]),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(width: 52, height: 52, child: it.images.isNotEmpty ? ItemThumb(store: st, id: it.images.first) : Container(color: Colors.white10)),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(it.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: nxFg, fontSize: 15, fontWeight: FontWeight.w600))),
            ]),
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: .3, child: ItemCard(store: st, item: it, small: small)),
      child: ItemCard(store: st, item: it, small: small),
    );
  }

  /// Eintrag löschen (Beispiele werden nur ausgeblendet)
  Future<void> askDeleteItem(Item it, bool example) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('„${it.name}“ löschen?'),
        content: Text(example ? 'Das Beispiel wird entfernt. In den Einstellungen („Beispiele anzeigen“) kannst du die Beispiele wieder einblenden.' : 'Der Eintrag und seine Bilder werden gelöscht. Das kann man nicht rückgängig machen.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Abbrechen')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD93636)), onPressed: () => Navigator.pop(ctx, true), child: const Text('Löschen')),
        ],
      ),
    );
    if (ok != true) return;
    if (example) {
      await app.hideExample(it.id);
    } else {
      await store.deleteItem(it);
    }
  }

  /// „Kategorie löschen“: Kategorie auswählen, dann die Sicherheitsfrage (oder lange drücken und in den Mülleimer ziehen)
  void pickDelete(List<NxCategory> vis, Map<String, int> counts) {
    if (!app.canCustom) {
      showPaywall(context, reason: 'cats');
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF121820),
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text('Welche Kategorie löschen?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          ),
          for (final c in vis)
            ListTile(
              leading: Container(width: 14, height: 14, decoration: BoxDecoration(color: lighter(baseOf(c), .2), shape: BoxShape.circle)),
              title: Text('${c.name} (${counts[c.key] ?? 0})'),
              trailing: const Icon(Icons.delete_outline_rounded, color: Color(0xFFFF7A6E)),
              onTap: () {
                Navigator.pop(ctx);
                askDelete(c, store.items.where((i) => i.cat == c.key).length);
              },
            ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Text('Tipp: Du kannst eine Kategorie auch lange drücken und in den roten Mülleimer ziehen.', style: TextStyle(color: Colors.white54, fontSize: 13)),
          ),
        ]),
      ),
    );
  }

  Future<void> askDelete(NxCategory c, int n) async {
    if (!app.canCustom) {
      showPaywall(context, reason: 'cats');
      return;
    }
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
    if (ok == true) {
      if (sel == c.key) setState(() => sel = 'alle');
      await store.deleteCategory(c.key);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([app, look]),
      builder: (context, _) {
        final store = app.store;
        // eigene Einträge + (ohne Abo) die erfundenen Beispiele
        final exList = app.examplesVisible ? app.exampleItems : <Item>[];
        final exIds = exList.map((e) => e.id).toSet();
        final allItems = [...store.items, ...exList];
        final vis = store.visCats;
        final visKeys = vis.map((c) => c.key).toSet();
        if (sel != 'alle' && !visKeys.contains(sel)) sel = 'alle';
        final counts = <String, int>{};
        for (final i in allItems) {
          counts[i.cat] = (counts[i.cat] ?? 0) + 1;
        }
        final qq = katNorm(q);
        var shown = allItems.where((i) {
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
          case Sort.sensor:
            shown.sort((a, b) {
              final r = sensors.rank(a) - sensors.rank(b);
              return r != 0 ? r : a.name.toLowerCase().compareTo(b.name.toLowerCase());
            });
        }
        // Sensoren ohne Daten immer ganz nach oben (stabile Sortierung, Rest bleibt wie gewählt)
        if (sensors.on && shown.any(sensors.dead)) {
          final dead = shown.where(sensors.dead).toList();
          shown = [...dead, ...shown.where((x) => !sensors.dead(x))];
        }
        final snBtn = sel == 'pflanzen' && sensors.on && shown.any(sensors.has);
        final snView = snMode && snBtn;
        final w = MediaQuery.sizeOf(context).width;
        final base = w > 1100 ? 5 : w > 800 ? 4 : w > 560 ? 3 : 2;
        final int cols = math.max(1, math.min(6, base + (lay == 0 ? 1 : (lay == 2 ? -1 : 0))));
        final barCols = w > 900 ? 4 : w > 560 ? 3 : 2;
        final selCat = sel == 'alle' ? null : store.cat(sel);
        final premiumLine = app.premiumNow;
        final rows = <List<Item>>[];
        for (var i = 0; i < shown.length; i += cols) {
          rows.add(shown.sublist(i, math.min(i + cols, shown.length)));
        }
        const hp = 16.0;

        return Scaffold(
          backgroundColor: Colors.transparent,
          body: NxBackground(
            cat: sel,
            child: Stack(children: [
              SafeArea(
                bottom: false,
                child: NotificationListener<ScrollNotification>(
                  // für die Pflanzen unten im Hintergrund: sie wachsen beim Herunterscrollen
                  onNotification: (n) {
                    if (n.depth == 0 && n.metrics.axis == Axis.vertical) {
                      final mx = n.metrics.maxScrollExtent;
                      pflScroll.value = mx > 40 ? (n.metrics.pixels / mx).clamp(0.0, 1.0) : 0.0;
                    }
                    return false;
                  },
                  child: RefreshIndicator(
                  // nach unten ziehen = aktualisieren (im Browser wird die Seite neu geladen)
                  color: selCat?.color ?? const Color(0xFFF59650),
                  backgroundColor: const Color(0xFF1B1E24),
                  edgeOffset: 8,
                  onRefresh: () async {
                    await store.refresh();
                    await Future.delayed(const Duration(milliseconds: 400));
                    if (kIsWeb) reloadPage();
                  },
                  child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()), slivers: [
                  // Admin-Demo: goldener Hinweis oben (wie auf der Webseite)
                  if (app.adminDemo)
                    SliverToBoxAdapter(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Material(
                            color: const Color(0xFF3A2C0C).withValues(alpha: .9),
                            shape: const StadiumBorder(side: BorderSide(color: Color(0xFFE8B04A))),
                            child: InkWell(
                              customBorder: const StadiumBorder(),
                              onTap: () => app.setDemo(false),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                child: Text('Demo-Modus · Beispiel-Sammlung · beenden ✕', style: TextStyle(color: Color(0xFFF2C94C), fontWeight: FontWeight.w600)),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  // Kopfzeile wie auf der Webseite: Zahnrad oben rechts, darunter Logo links und Transparenz rechts auf einer Linie
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(hp, 6, hp, 0),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: Glass(
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
                            padding: const EdgeInsets.all(10),
                            child: const Icon(Icons.settings_outlined, color: nxFg, size: 22),
                          ),
                        ),
                        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                          GestureDetector(onTap: logoTap, behavior: HitTestBehavior.opaque, child: NxLogo(cat: sel, height: w >= 600 ? 60.0 : 46.0)),
                          if (!app.adminDemo && (app.owner || app.user == null)) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: Colors.black.withValues(alpha: .55), borderRadius: BorderRadius.circular(999), border: Border.all(color: Colors.white24)),
                              child: const Text('V2.4.6', style: TextStyle(color: nxFg, fontSize: 13)),
                            ),
                          ],
                          const SizedBox(width: 12),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 210),
                                child: Glass(
                                  radius: 18,
                                  alpha: .5,
                                  tint: const Color(0xFF6E7880),
                                  padding: const EdgeInsets.fromLTRB(12, 6, 10, 6),
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                                    const Text('Transparenz', style: TextStyle(color: nxFg, fontSize: 11)),
                                    const SizedBox(height: 4),
                                    Row(children: [
                                      Expanded(
                                        child: SliderTheme(
                                          data: SliderTheme.of(context).copyWith(trackHeight: 5, thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7), overlayShape: SliderComponentShape.noOverlay, activeTrackColor: const Color(0xFF2E8B6A), inactiveTrackColor: Colors.white, thumbColor: const Color(0xFF2E8B6A)),
                                          child: Slider(value: look.glass, onChanged: look.setGlass),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text('${(look.glass * 100).round()}%', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                                    ]),
                                  ]),
                                ),
                              ),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 2),
                        Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 12, children: [
                          // nie breiter als der Schriftzug „NEXUS“ darüber
                          SizedBox(
                            width: (w >= 600 ? 60.0 : 46.0) * 2.5,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text("The Collector's App", style: TextStyle(color: premiumLine ? nxGold : nxFg, fontSize: 19, fontWeight: premiumLine ? FontWeight.w700 : FontWeight.w400, shadows: const [Shadow(color: Color(0xE6000000), blurRadius: 4, offset: Offset(0, 1)), Shadow(color: Color(0xA6000000), blurRadius: 12)])),
                            ),
                          ),
                          if (premiumLine) Text('★ PREMIUM', style: TextStyle(color: nxGold, fontWeight: FontWeight.w800, letterSpacing: 2.2, fontSize: w >= 600 ? 13 : 11)),
                        ]),
                      ]),
                    ),
                  ),
                  // Kategorie-Auswahl + Anzahl
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(hp, 16, hp, 0),
                      child: Row(children: [
                        Expanded(
                          child: Glass(
                            onTap: () => pickCategory(vis, counts),
                            padding: const EdgeInsets.fromLTRB(22, 14, 16, 14),
                            child: Row(children: [
                              Expanded(
                                child: Text(
                                  selCat == null ? 'Alle Kategorien (${vis.length})' : '${selCat.name} (${counts[selCat.key] ?? 0})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: nxFg, fontSize: 19, fontWeight: FontWeight.w600),
                                ),
                              ),
                              const Icon(Icons.keyboard_arrow_down_rounded, color: nxFg, size: 28),
                            ]),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text('${shown.length} ${shown.length == 1 ? 'Eintrag' : 'Einträge'}', style: const TextStyle(color: nxFg, fontSize: 16)),
                      ]),
                    ),
                  ),
                  // Ansicht, Sortieren, Suchen
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(hp, 12, hp, 0),
                      child: Builder(builder: (context) {
                        // Knöpfe: lange drücken und verschieben (Reihenfolge wird gemerkt)
                        final pills = <String, Widget>{
                          'ansicht': NxPill(icon: const [Icons.view_comfy_rounded, Icons.grid_view_rounded, Icons.view_agenda_rounded][lay], label: 'Ansicht · Raster ${_layNames[lay]}', onTap: () => setState(() => lay = (lay + 1) % 3)),
                          'sort': PopupMenuButton<Sort>(
                            initialValue: sort,
                            onSelected: (s) => setState(() => sort = s),
                            color: const Color(0xFF161C24),
                            itemBuilder: (_) => [
                              const PopupMenuItem(value: Sort.newest, child: Text('Neueste zuerst')),
                              const PopupMenuItem(value: Sort.name, child: Text('Name A–Z')),
                              const PopupMenuItem(value: Sort.price, child: Text('Preis (höchster zuerst)')),
                              if (snBtn) const PopupMenuItem(value: Sort.sensor, child: Text('🌱 Sensoren zuerst')),
                            ],
                            child: const IgnorePointer(child: NxPill(icon: Icons.swap_vert_rounded, label: 'Sortieren')),
                          ),
                          if (snBtn) 'sensor': NxPill(icon: Icons.show_chart_rounded, label: 'Sensoren${sensors.count > 0 ? ' (${sensors.count})' : ''}', on: snView, onTap: () => setState(() => snMode = !snView)),
                          if (snBtn && sel == 'pflanzen') 'giess': NxPill(icon: Icons.water_drop_outlined, label: 'Gieß-Grenzen', onTap: () => showPlantNeedCheck(context, store)),
                          if (sel == 'filament' && !kIsWeb)
                            'nfc': NxPill(
                              icon: Icons.nfc_rounded,
                              label: 'NFC lesen',
                              onTap: () async {
                                final id0 = await NxNfc.readId(onMsg: (m) {
                                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
                                });
                                if (id0 == null || !mounted) return;
                                var id = id0;
                                if (id.startsWith('uid:')) {
                                  final u = id.substring(4);
                                  final hit = store.items.where((x) => x.data['nfcuid'] == u).firstOrNull;
                                  if (hit == null) {
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Chip $u ist noch keinem Filament zugeordnet – öffne das Filament und tippe auf „Chip der Rolle zuordnen“.')));
                                    return;
                                  }
                                  id = hit.id;
                                }
                                if (!store.items.any((x) => x.id == id)) {
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Dieses Filament ist nicht (mehr) in deiner Sammlung.')));
                                  return;
                                }
                                Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(store: store, id: id)));
                              },
                            ),
                          'suchen': NxPill(icon: Icons.search_rounded, label: 'Suchen', on: searching || q.isNotEmpty, onTap: () => setState(() => searching = !searching)),
                          'neu': NxPill(icon: Icons.add_rounded, label: 'Kategorie hinzufügen', onTap: newCategory),
                          'loeschen': NxPill(icon: Icons.delete_outline_rounded, label: 'Kategorie löschen', onTap: () => pickDelete(vis, counts)),
                        };
                        final def = ['ansicht', 'sort', 'sensor', 'giess', 'nfc', 'suchen', 'neu', 'loeschen'];
                        int rank(String k) {
                          final i = look.pills.indexOf(k);
                          return i >= 0 ? i : 100 + def.indexOf(k);
                        }

                        final base = pills.keys.toList()..sort((x, y) => rank(x).compareTo(rank(y)));
                        // Vorschau: so stünden die Knöpfe nach dem Loslassen
                        final order = [...base];
                        if (dragPill != null && overPill == '__end' && order.contains(dragPill)) {
                          // ans Ende (freie Fläche hinter dem letzten Knopf)
                          order.remove(dragPill);
                          order.add(dragPill!);
                        } else if (dragPill != null && overPill != null && dragPill != overPill && order.contains(dragPill) && order.contains(overPill)) {
                          final to = order.indexOf(overPill!);
                          order.remove(dragPill);
                          order.insert(to, dragPill!);
                        }
                        void apply() {
                          final full = [...order, ...look.pills.where((k) => !order.contains(k))];
                          setState(() {
                            dragPill = null;
                            overPill = null;
                          });
                          HapticFeedback.mediumImpact();
                          look.setPills(full);
                        }

                        return Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
                          for (final k in order)
                            LongPressDraggable<_PillDrag>(
                              key: ValueKey('pill_$k'),
                              data: _PillDrag(k),
                              delay: const Duration(milliseconds: 450),
                              hapticFeedbackOnStart: true,
                              onDragStarted: () => setState(() => dragPill = k),
                              // irgendwo losgelassen (nicht genau auf einem Knopf): die gezeigte Vorschau übernehmen
                              onDragEnd: (d) {
                                if (!d.wasAccepted && overPill != null && overPill != dragPill) {
                                  apply();
                                } else {
                                  setState(() {
                                    dragPill = null;
                                    overPill = null;
                                  });
                                }
                              },
                              feedback: Material(color: Colors.transparent, child: Transform.rotate(angle: -.03, child: Opacity(opacity: .95, child: IgnorePointer(child: pills[k]!)))),
                              childWhenDragging: DragTarget<_PillDrag>(
                                onWillAcceptWithDetails: (d) => d.data.id == k,
                                onAcceptWithDetails: (_) => apply(),
                                builder: (ctx, cand, rej) => DecoratedBox(
                                  position: DecorationPosition.foreground,
                                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(999), border: Border.all(color: Colors.white70, width: 2)),
                                  child: Opacity(opacity: .35, child: IgnorePointer(child: pills[k]!)),
                                ),
                              ),
                              child: DragTarget<_PillDrag>(
                                onWillAcceptWithDetails: (d) {
                                  if (d.data.id != k && overPill != k) {
                                    HapticFeedback.selectionClick();
                                    setState(() => overPill = k);
                                  }
                                  return d.data.id != k;
                                },
                                onAcceptWithDetails: (_) => apply(),
                                builder: (ctx, cand, rej) => pills[k]!,
                              ),
                            ),
                          // freie Fläche hinter dem letzten Knopf: dort ablegen = ans Ende
                          if (dragPill != null)
                            DragTarget<_PillDrag>(
                              onWillAcceptWithDetails: (d) {
                                if (overPill != '__end') {
                                  HapticFeedback.selectionClick();
                                  setState(() => overPill = '__end');
                                }
                                return true;
                              },
                              onAcceptWithDetails: (_) => apply(),
                              builder: (ctx, cand, rej) => Container(
                                width: 150,
                                height: 46,
                                decoration: BoxDecoration(borderRadius: BorderRadius.circular(999), border: Border.all(color: Colors.white.withValues(alpha: overPill == '__end' ? .6 : .18), width: 1.5)),
                                alignment: Alignment.center,
                                child: Text('hier ans Ende', style: TextStyle(color: Colors.white.withValues(alpha: .45), fontSize: 13)),
                              ),
                            ),
                        ]);
                      }),
                    ),
                  ),
                  if (searching || q.isNotEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(hp, 12, hp, 0),
                        child: Glass(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: TextField(
                            controller: _search,
                            autofocus: q.isEmpty,
                            style: const TextStyle(color: nxFg, fontSize: 17),
                            decoration: InputDecoration(
                              hintText: 'In allen Einträgen suchen …',
                              hintStyle: const TextStyle(color: Colors.white54),
                              border: InputBorder.none,
                              filled: false,
                              icon: const Icon(Icons.search_rounded, color: nxFg),
                              suffixIcon: q.isEmpty
                                  ? null
                                  : IconButton(
                                      icon: const Icon(Icons.close_rounded, color: nxFg),
                                      onPressed: () => setState(() {
                                        q = '';
                                        _search.clear();
                                        searching = false;
                                      }),
                                    ),
                            ),
                            onChanged: (v) => setState(() => q = v),
                          ),
                        ),
                      ),
                    ),
                  // Übersicht: Kategorie-Leisten  ·  in einer Kategorie: „+ … hinzufügen“
                  if (selCat == null) ...[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(hp, 16, hp, 8),
                        child: LayoutBuilder(builder: (context, bc) {
                          const gap = 8.0;
                          final bw = (bc.maxWidth - gap * (barCols - 1)) / barCols;
                          // Reihenfolge, wie sie nach dem Loslassen wäre (beim Ziehen live gezeigt)
                          final keys0 = vis.map((x) => x.key).toList();
                          final order = [...keys0];
                          if (dragCat != null && overCat != null && dragCat != overCat && order.contains(dragCat) && order.contains(overCat)) {
                            final to = order.indexOf(overCat!);
                            order.remove(dragCat);
                            order.insert(to, dragCat!);
                          }
                          const bh = catBarH;
                          final n = order.length;
                          final rows = (n + barCols - 1) ~/ barCols;
                          Rect slot(int i) {
                            final r = i ~/ barCols, col = i % barCols;
                            final full = i == n - 1 && n % barCols == 1;
                            return Rect.fromLTWH(full ? 0 : col * (bw + gap), r * (bh + gap), full ? bc.maxWidth : bw, bh);
                          }

                          return Stack(clipBehavior: Clip.none, children: [
                            SizedBox(width: bc.maxWidth, height: rows == 0 ? 0 : rows * bh + (rows - 1) * gap),
                            for (final c in vis)
                              AnimatedPositioned.fromRect(
                                key: ValueKey('bar_${c.key}'),
                                rect: slot(order.indexOf(c.key)),
                                duration: const Duration(milliseconds: 260),
                                curve: Curves.easeOutCubic,
                                child: LongPressDraggable<Object>(
                                  data: c.key,
                                  delay: const Duration(milliseconds: 450),
                                  hapticFeedbackOnStart: true,
                                  onDragStarted: () => setState(() {
                                    dragging = true;
                                    dragCat = c.key;
                                  }),
                                  onDragEnd: (d) {
                                    if (!d.wasAccepted && !overBin && overCat != null && overCat != dragCat) {
                                      _applyOrder(order);
                                    } else {
                                      setState(() {
                                        dragging = false;
                                        overBin = false;
                                        overCat = null;
                                        dragCat = null;
                                      });
                                    }
                                  },
                                  feedback: Material(
                                    color: Colors.transparent,
                                    child: Transform.rotate(
                                      angle: -.03,
                                      child: SizedBox(width: bw, child: Opacity(opacity: .93, child: CatBar(cat: c, count: counts[c.key] ?? 0, onOpen: () {}, onAdd: () {}))),
                                    ),
                                  ),
                                  // Platzhalter: zeigt, wo die Kategorie beim Loslassen landet
                                  childWhenDragging: DragTarget<Object>(
                                    onWillAcceptWithDetails: (d) => d.data == c.key,
                                    onAcceptWithDetails: (_) => _applyOrder(order),
                                    builder: (ctx, cand, rej) => DecoratedBox(
                                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(13), border: Border.all(color: Colors.white70, width: 2)),
                                      child: Opacity(opacity: .35, child: CatBar(cat: c, count: counts[c.key] ?? 0, onOpen: () {}, onAdd: () {})),
                                    ),
                                  ),
                                  // auf eine andere Kategorie ziehen = die Kategorien rücken sofort so, wie es nach dem Loslassen wäre
                                  child: DragTarget<Object>(
                                    onWillAcceptWithDetails: (d) {
                                      final ok = d.data is String && d.data != c.key;
                                      if (ok && overCat != c.key) {
                                        HapticFeedback.selectionClick();
                                        setState(() => overCat = c.key);
                                      }
                                      return ok;
                                    },
                                    onAcceptWithDetails: (_) => _applyOrder(order),
                                    builder: (ctx, cand, rej) => CatBar(cat: c, count: counts[c.key] ?? 0, onOpen: () => setState(() => sel = c.key), onAdd: () => addItem(c)),
                                  ),
                                ),
                              ),
                            if (vis.isNotEmpty && look.hintHold) Positioned(left: 0, top: 0, child: CompositedTransformTarget(link: _hintCats, child: const SizedBox(width: 1, height: 1))),
                          ]);
                        }),
                      ),
                    ),
                  ] else
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(hp, 16, hp, 4),
                        child: AddBar(cat: selCat, onTap: () => addItem(selCat)),
                      ),
                    ),
                  // Karten
                  if (!store.loaded)
                    const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator())))
                  else if (shown.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(
                          q.isNotEmpty ? 'Nichts gefunden für „$q“' : (selCat == null ? 'Noch keine Einträge.' : 'Noch keine Einträge in dieser Kategorie.'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white70, fontSize: 16),
                        ),
                      ),
                    )
                  else if (snView)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(hp, 12, hp, 60),
                      sliver: SliverToBoxAdapter(
                        child: SensorList(
                          items: shown,
                          thumb: (it) => it.images.isEmpty
                              ? Container(color: const Color(0x386CC17A), alignment: Alignment.center, child: const Text('P', style: TextStyle(color: Color(0xFF9FE0AD), fontWeight: FontWeight.w700, fontSize: 20)))
                              : ItemThumb(store: exIds.contains(it.id) ? app.examples : store, id: it.images.first),
                          onOpen: (it) => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(store: exIds.contains(it.id) ? app.examples : store, id: it.id))),
                          onClose: () => setState(() => snMode = false),
                        ),
                      ),
                    )
                  else ...[
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(hp, 12, hp, 60),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (ctx, r) => Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Stack(clipBehavior: Clip.none, children: [
                            IntrinsicHeight(
                              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                for (var k = 0; k < cols; k++) ...[
                                  if (k > 0) const SizedBox(width: 14),
                                  Expanded(child: k < rows[r].length ? _dragCard(rows[r][k], exIds.contains(rows[r][k].id) ? app.examples : store, cols >= 4 && w < 900) : const SizedBox.shrink()),
                                ],
                              ]),
                            ),
                            if (r == 0 && look.hintHold) Positioned(left: 0, top: 0, child: CompositedTransformTarget(link: _hintCards, child: const SizedBox(width: 1, height: 1))),
                            ]),
                          ),
                          childCount: rows.length,
                        ),
                      ),
                    ),
                  ],
                ]),
                ),
                ),
              ),
              // Roter Mülleimer-Kreis beim Ziehen einer Kategorie oder Karte
              if (dragging)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 34 + MediaQuery.paddingOf(context).bottom,
                  child: Center(
                    child: DragTarget<Object>(
                      onWillAcceptWithDetails: (d) {
                        if (!overBin) {
                          HapticFeedback.selectionClick();
                          setState(() {
                            overBin = true;
                            overCat = null; // über dem Mülleimer: Kategorien wieder an ihren alten Platz
                          });
                        }
                        return true;
                      },
                      onLeave: (_) => setState(() => overBin = false),
                      onAcceptWithDetails: (d) {
                        setState(() {
                          dragging = false;
                          overBin = false;
                        });
                        final data = d.data;
                        if (data is Item) {
                          askDeleteItem(data, exIds.contains(data.id));
                          return;
                        }
                        final c = store.cat('$data');
                        if (c != null) askDelete(c, store.items.where((i) => i.cat == c.key).length);
                      },
                      builder: (ctx, cand, rej) => AnimatedScale(
                        scale: overBin ? 1.25 : 1,
                        duration: const Duration(milliseconds: 160),
                        child: Container(
                          width: 84,
                          height: 84,
                          decoration: BoxDecoration(
                            color: overBin ? const Color(0xFFFF3B3B) : const Color(0xFFD93636),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(color: Colors.black.withValues(alpha: .5), blurRadius: 28, offset: const Offset(0, 8)),
                              BoxShadow(color: (overBin ? const Color(0xFFFF3B3B) : Colors.white).withValues(alpha: overBin ? .35 : .2), spreadRadius: overBin ? 10 : 4),
                            ],
                          ),
                          child: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 38),
                        ),
                      ),
                    ),
                  ),
                ),
              if (look.hintHold) ...[
                Positioned(left: 0, top: 0, child: CompositedTransformFollower(link: _hintCats, showWhenUnlinked: false, offset: const Offset(14, -64), child: const HoldHint())),
                Positioned(left: 0, top: 0, child: CompositedTransformFollower(link: _hintCards, showWhenUnlinked: false, offset: const Offset(14, -64), child: const HoldHint())),
              ],
            ]),
          ),
        );
      },
    );
  }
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

/// Karte wie auf der Webseite: Bild, farbige Linie, Name, Kategorie, Chips / Werte, Preis
class ItemCard extends StatelessWidget {
  const ItemCard({super.key, required this.store, required this.item, this.small = false});
  final Store store;
  final Item item;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final c = store.cat(item.cat);
    final base = baseOf(c);
    final accent = c?.color ?? lighter(base, .3);
    final paper = item.cat == 'rezepte';
    final blue = item.cat == 'werkzeug';
    final text = paper ? const Color(0xFF3A2A1A) : nxFg;
    final mute = paper ? const Color(0xFF7A5A3A) : Colors.white.withValues(alpha: .6);
    final info = cardInfo(item, c, p42aOf(item));
    final price = priceText(item);
    final fs = small ? .88 : 1.0;

    final List<Color> grad = paper
        ? const [Color(0xFFFBF3E2), Color(0xFFF1E4C8)]
        : blue
            ? [const Color(0xFF061E3C).withValues(alpha: look.a(.78)), const Color(0xFF061E3C).withValues(alpha: look.a(.55))]
            : [const Color(0xFF101A15).withValues(alpha: look.a(.45)), const Color(0xFF101A15).withValues(alpha: look.a(.17))];
    final border = paper ? const Color(0x59785028) : blue ? const Color(0x47C8E6FF) : Colors.white.withValues(alpha: .3);

    Widget chip(NxChip x) {
      final col = x.ok ? const Color(0xFF7FE0A0) : x.bad ? const Color(0xFFFF7A6E) : (paper ? const Color(0xFF8A5A2A) : accent);
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 10 * fs, vertical: 4 * fs),
        decoration: BoxDecoration(
          color: (x.hi || x.ok || x.bad) ? col.withValues(alpha: paper ? .14 : .2) : (paper ? Colors.black.withValues(alpha: .04) : Colors.white.withValues(alpha: .06)),
          border: Border.all(color: (x.hi || x.ok || x.bad) ? col.withValues(alpha: .75) : (paper ? const Color(0x33785028) : Colors.white.withValues(alpha: .22))),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          x.icon.isEmpty ? x.text : '${x.icon} ${x.text}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: (x.ok || x.bad) ? col : text, fontSize: 13.5 * fs, fontWeight: (x.hi || x.ok || x.bad) ? FontWeight.w600 : FontWeight.w400),
        ),
      );
    }

    Widget detailRow(NxChip x) {
      final col = x.ok ? const Color(0xFF7FE0A0) : x.bad ? const Color(0xFFFF7A6E) : text.withValues(alpha: .88);
      return Padding(
        padding: EdgeInsets.only(bottom: 4 * fs),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 24 * fs, child: Text(x.icon, style: TextStyle(fontSize: 13 * fs, height: 1.35))),
          Expanded(child: Text(x.text, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: col, fontSize: 14 * fs, height: 1.35, fontWeight: (x.ok || x.bad) ? FontWeight.w600 : FontWeight.w400))),
        ]),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
      filter: ui.ImageFilter.blur(sigmaX: look.blur, sigmaY: look.blur),
      child: Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: grad),
        // Pflanze, deren Sensor keine Daten mehr schickt: rot umrandet
        border: sensors.dead(item) ? Border.all(color: const Color(0xFFFF4D4F), width: 2.2) : Border.all(color: border),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .22), blurRadius: 28, offset: const Offset(0, 10))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(store: store, id: item.id))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              AspectRatio(
                aspectRatio: 4 / 3,
                child: Stack(fit: StackFit.expand, children: [
                  if (item.images.isNotEmpty)
                    ItemThumb(store: store, id: item.images.first)
                  else if (item.cat == 'filament')
                    Container(color: base.withValues(alpha: .18), child: Center(child: LayoutBuilder(builder: (_, bc) => SpoolGauge(item: item, size: bc.maxHeight * .62))))
                  else
                    Container(color: base.withValues(alpha: .18), child: Center(child: Text(c?.ini ?? '?', style: TextStyle(fontSize: 52, fontWeight: FontWeight.w700, color: accent.withValues(alpha: .7))))),
                  // Marken-Logo (selbst hinzugefügt) oben links
                  if ((item.data['logo'] ?? '').isNotEmpty)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Container(
                        width: small ? 30 : 42,
                        height: small ? 30 : 42,
                        padding: const EdgeInsets.all(3),
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(9), boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 6)]),
                        child: ItemThumb(store: store, id: item.data['logo']!, fit: BoxFit.contain),
                      ),
                    ),
                  // Filament: gezeichnete Rolle, Füllmenge nach Gewicht
                  if (item.images.isNotEmpty && SpoolGauge.shows(item)) Positioned(left: 8, bottom: 8, child: LayoutBuilder(builder: (_, bc) => SpoolGauge(item: item, size: small ? 30 : 44, label: !small))),
                  if (item.images.length > 1)
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Container(
                        width: 32,
                        height: 32,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: const Color(0xFF1A1A1A).withValues(alpha: .85), borderRadius: BorderRadius.circular(10)),
                        child: Text('${item.images.length}', style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                      ),
                    ),
                ]),
              ),
              Container(height: 6, color: paper ? const Color(0xFFB5651D) : base),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16 * fs, 12 * fs, 16 * fs, 14 * fs),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(item.name, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(color: text, fontSize: 19 * fs, fontWeight: FontWeight.w500, height: 1.2)),
                    const SizedBox(height: 4),
                    Text(c?.name ?? item.cat, style: TextStyle(color: paper ? const Color(0xFF9A6A3A) : accent.withValues(alpha: .85), fontSize: 15 * fs)),
                    // ordentlich: Hauptmerkmal als Kapsel, der Rest als saubere Zeilen mit Emoji
                    if (info.chips.any((x) => x.hi)) ...[
                      SizedBox(height: 10 * fs),
                      Wrap(spacing: 6, runSpacing: 6, children: [for (final x in info.chips.where((x) => x.hi)) chip(x)]),
                    ],
                    if (info.chips.any((x) => !x.hi)) ...[
                      SizedBox(height: 8 * fs),
                      for (final x in info.chips.where((x) => !x.hi)) detailRow(x),
                    ],
                    if (item.cat == 'pflanzen') SensorPills(item: item, small: small, dense: true),
                    if (info.summary.isNotEmpty) ...[
                      SizedBox(height: 10 * fs),
                      Text(info.summary, style: TextStyle(color: mute, fontSize: 14 * fs)),
                    ],
                    if (info.kv.isNotEmpty) ...[
                      SizedBox(height: 10 * fs),
                      for (final kv in info.kv)
                        kv[0].isEmpty
                            ? Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(kv[1], style: TextStyle(color: text, fontSize: 15 * fs, fontWeight: FontWeight.w600)),
                              )
                            : Container(
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                decoration: BoxDecoration(border: Border(top: BorderSide(color: text.withValues(alpha: .15)))),
                                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(kv[0], style: TextStyle(color: mute, fontSize: 15 * fs)),
                                  const SizedBox(width: 10),
                                  Expanded(child: Text(kv[1], textAlign: TextAlign.right, style: TextStyle(color: text, fontSize: 15 * fs))),
                                ]),
                              ),
                    ],
                    const Spacer(),
                    if (price.isNotEmpty) ...[
                      if (info.kv.isNotEmpty) Divider(height: 14, color: text.withValues(alpha: .2)),
                      Align(alignment: Alignment.centerRight, child: Text(price, style: TextStyle(color: text, fontSize: 19 * fs, fontWeight: FontWeight.w700))),
                    ],
                  ]),
                ),
              ),
            ]),
          ),
        ),
      ),
    )));
  }
}

/// gezogener Knopf (eigener Typ, damit ihn weder Kategorien noch Mülleimer annehmen)
class _PillDrag {
  const _PillDrag(this.id);
  final String id;
}
