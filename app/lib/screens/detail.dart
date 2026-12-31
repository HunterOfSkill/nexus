import 'package:flutter/material.dart';
import '../nfc.dart';
import '../spool_gauge.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';

import '../catalog.dart';
import '../main.dart' show app, gold;
import 'paywall.dart';
import '../demo_store.dart';
import '../sensor.dart';
import '../store.dart';
import 'edit.dart';
import '../nx_ui.dart' show NxBackground, PullToClose;
import 'home.dart' show ItemThumb, badge42a, p42aOf;

class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key, required this.store, required this.id});
  final Store store;
  final String id;
  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  bool nfcOn = false;
  @override
  void initState() {
    super.initState();
    NxNfc.available().then((v) {
      if (mounted && v) setState(() => nfcOn = true);
    });
  }

  int page = 0;

  Item? get item {
    for (final i in widget.store.items) {
      if (i.id == widget.id) return i;
    }
    return null;
  }

  Future<void> _delete(Item it) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Wirklich löschen?'),
        content: Text(widget.store is DemoStore ? 'Das Beispiel „${it.name}“ wird entfernt. In den Einstellungen („Beispiele anzeigen“) kannst du die Beispiele wieder einblenden.' : '„${it.name}“ und seine Bilder werden gelöscht.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Abbrechen')),
          FilledButton(onPressed: () => Navigator.pop(c, true), style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD9534F)), child: const Text('Löschen')),
        ],
      ),
    );
    if (ok == true) {
      if (widget.store is DemoStore) {
        await app.hideExample(it.id); // Beispiel: nur ausblenden
      } else {
        await widget.store.deleteItem(it);
      }
      if (mounted) Navigator.pop(context);
    }
  }

  void _zoom(Item it, int start) {
    Navigator.push(context, PageRouteBuilder(opaque: false, pageBuilder: (_, __, ___) => ZoomView(store: widget.store, ids: it.images, start: start)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final it = item;
        if (it == null) return const Scaffold(body: Center(child: Text('Eintrag nicht gefunden')));
        final c = widget.store.cat(it.cat);
        final color = c?.color ?? gold;
        final rows = <MapEntry<String, String>>[];
        for (final f in c?.fields ?? const <Field>[]) {
          if (f.key == 'p42a' || f.key == 'farbhex') continue;
          var v = f.show(it.data[f.key]);
          if (v.isEmpty) continue;
          if (f.key == 'preis') v = '${v.replaceAll('.', ',')} €';
          rows.add(MapEntry(f.label, v));
        }
        return NxBackground(
          cat: it.cat,
          scrim: .45,
          // nach unten wischen (oben in der Karte) schließt sie – wie bei den Einstellungen
          child: PullToClose(
          child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            centerTitle: false,
            // Titel links nur bis kurz vor die Mitte – in der Mitte sitzt der rote Mülleimer
            title: ConstrainedBox(constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width / 2 - 90), child: Text(c?.name ?? '', overflow: TextOverflow.ellipsis)),
            // Löschen in der Mitte und rot, damit man ihn nicht aus Versehen statt „Bearbeiten“ antippt
            flexibleSpace: SafeArea(
              child: Center(
                child: IconButton(
                  tooltip: 'Löschen',
                  icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFFF5A5F)),
                  style: IconButton.styleFrom(backgroundColor: const Color(0x33FF5A5F), side: const BorderSide(color: Color(0x66FF5A5F))),
                  onPressed: () => _delete(it),
                ),
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Bearbeiten',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () {
                  if (widget.store is! DemoStore) {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => EditScreen(store: widget.store, cat: c!, item: it)));
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Das ist ein Beispiel – ändern geht nicht, aber du kannst es löschen und deinen eigenen Eintrag anlegen.')));
                  }
                },
              ),
            ],
          ),
          body: ListView(physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()), padding: const EdgeInsets.only(bottom: 40), children: [
            if (it.images.isNotEmpty)
              AspectRatio(
                aspectRatio: 4 / 3,
                child: Stack(children: [
                  PageView.builder(
                    itemCount: it.images.length,
                    onPageChanged: (p) => setState(() => page = p),
                    itemBuilder: (_, i) => GestureDetector(
                      onTap: () => _zoom(it, i),
                      child: Container(color: Colors.black26, child: ItemThumb(store: widget.store, id: it.images[i], full: true, fit: BoxFit.contain)),
                    ),
                  ),
                  if (it.images.length > 1)
                    Positioned(
                      bottom: 10,
                      left: 0,
                      right: 0,
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        for (var i = 0; i < it.images.length; i++)
                          Container(margin: const EdgeInsets.all(3), width: 7, height: 7, decoration: BoxDecoration(shape: BoxShape.circle, color: i == page ? Colors.white : Colors.white38)),
                      ]),
                    ),
                ]),
              ),
            Container(height: 3, color: color),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(it.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                if (it.cat == 'messer') badge42a(p42aOf(it)),
                if (it.cat == 'filament' && (it.data['farbhex'] ?? '').isNotEmpty)
                  Row(children: [
                    Container(width: 18, height: 18, decoration: BoxDecoration(shape: BoxShape.circle, color: hexColor(it.data['farbhex']), border: Border.all(color: Colors.white38))),
                    const SizedBox(width: 8),
                    Text(it.data['farbe'] ?? ''),
                  ]),
              ]),
            ),
            if (it.cat == 'pflanzen') SensorPanel(item: it),
            if (SpoolGauge.shows(it)) Padding(padding: const EdgeInsets.only(top: 14), child: Center(child: SpoolGauge(item: it, size: 120))),
            if (it.cat == 'filament' && nfcOn) NfcWriteButton(item: it, cat: c),
            if (it.cat == 'filament' && nfcOn) NfcAssignButton(item: it, store: widget.store),
            if (it.cat == 'sammelkarten' && (it.data['cert'] ?? '').trim().isNotEmpty && (it.data['grading'] ?? 'none') != 'none') _certButton(it),
            for (final r in rows)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Colors.white12))),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(flex: 4, child: Text(r.key, style: const TextStyle(color: Colors.white60))),
                  Expanded(flex: 6, child: Text(r.value, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w600))),
                ]),
              ),
            if (it.note.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Notiz', style: TextStyle(color: Colors.white60)),
                  const SizedBox(height: 4),
                  Text(it.note),
                ]),
              ),
          ]),
        )));
      },
    );
  }
}

/// Sammelkarten: Zertifikat bei der Grading-Firma prüfen
Widget _certButton(Item it) {
  final g = it.data['grading'] ?? '';
  final n = (it.data['cert'] ?? '').trim();
  const names = {'psa': 'PSA', 'bgs': 'BGS', 'cgc': 'CGC', 'sgc': 'SGC', 'tag': 'TAG', 'ace': 'ACE'};
  final firm = names[g] ?? 'Grading';
  final url = g == 'psa'
      ? 'https://www.psacard.com/cert/${Uri.encodeComponent(n)}'
      : g == 'cgc'
          ? 'https://www.cgccards.com/certlookup/${Uri.encodeComponent(n)}/'
          : 'https://www.google.com/search?q=${Uri.encodeQueryComponent('$firm Zertifikat $n')}';
  return Padding(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
    child: OutlinedButton.icon(
      onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
      icon: const Text('🏅', style: TextStyle(fontSize: 18)),
      label: Text('Zertifikat $n bei $firm prüfen'),
    ),
  );
}

/// Bild-Vollansicht: zwei Finger zoomen, Doppeltipp, seitlich wischen blättert, nach unten wischen schließt
class ZoomView extends StatefulWidget {
  const ZoomView({super.key, required this.store, required this.ids, required this.start});
  final Store store;
  final List<String> ids;
  final int start;
  @override
  State<ZoomView> createState() => _ZoomViewState();
}

class _ZoomViewState extends State<ZoomView> {
  late final PageController pc = PageController(initialPage: widget.start);
  late int cur = widget.start;
  double drag = 0;
  bool zoomed = false;

  @override
  Widget build(BuildContext context) {
    final op = (1 - (drag.abs() / 400)).clamp(.3, 1.0);
    return Scaffold(
      backgroundColor: Colors.black.withValues(alpha: .96 * op),
      body: GestureDetector(
        onVerticalDragUpdate: zoomed ? null : (d) => setState(() => drag += d.delta.dy),
        onVerticalDragEnd: zoomed
            ? null
            : (d) {
                if (drag > 110 || (d.primaryVelocity ?? 0) > 700) {
                  Navigator.pop(context);
                } else {
                  setState(() => drag = 0);
                }
              },
        child: Stack(children: [
          Transform.translate(
            offset: Offset(0, drag > 0 ? drag : 0),
            child: PhotoViewGallery.builder(
              pageController: pc,
              itemCount: widget.ids.length,
              backgroundDecoration: const BoxDecoration(color: Colors.transparent),
              onPageChanged: (i) => setState(() => cur = i),
              scaleStateChangedCallback: (s) => setState(() => zoomed = s != PhotoViewScaleState.initial),
              builder: (ctx, i) => PhotoViewGalleryPageOptions.customChild(
                child: ItemThumb(store: widget.store, id: widget.ids[i], full: true, fit: BoxFit.contain),
                minScale: PhotoViewComputedScale.contained,
                maxScale: PhotoViewComputedScale.contained * 6,
                initialScale: PhotoViewComputedScale.contained,
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: IconButton.filledTonal(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close), tooltip: 'Schließen'),
              ),
            ),
          ),
          if (widget.ids.length > 1)
            SafeArea(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(999)),
                  child: Text('${cur + 1} / ${widget.ids.length}'),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
