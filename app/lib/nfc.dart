import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:nfc_manager/nfc_manager.dart';

import 'catalog.dart';
import 'store.dart';

/// Filament: NFC-Tag beschreiben und lesen – gleiches Format wie die Web-App
/// (Link „…/nexus/#nx=<ID>“ + Text mit den Filament-Daten), damit Tags aus beiden funktionieren.
class NxNfc {
  static Future<bool> available() async {
    if (kIsWeb) return false;
    try {
      return await NfcManager.instance.isAvailable();
    } catch (_) {
      return false;
    }
  }

  /// Seriennummer (UID) eines beliebigen Chips – auch fester Chips auf Filamentrollen, die man nicht beschreiben kann
  static String? uidOf(NfcTag tag) {
    for (final v in tag.data.values) {
      if (v is Map && v['identifier'] is List) {
        final b = (v['identifier'] as List).cast<int>();
        if (b.isEmpty) return null;
        return b.map((x) => x.toRadixString(16).padLeft(2, '0')).join(':').toUpperCase();
      }
    }
    return null;
  }

  /// Chip der Rolle (z. B. vom Hersteller) einlesen, um ihn dem Filament zuzuordnen
  static Future<String?> readUid({void Function(String)? onMsg}) async {
    if (!await available()) {
      onMsg?.call('NFC ist auf diesem Gerät nicht verfügbar.');
      return null;
    }
    String? uid;
    var done = false;
    await NfcManager.instance.startSession(
      pollingOptions: {NfcPollingOption.iso14443},
      alertMessage: 'Halte das iPhone an den Chip der Rolle',
      onDiscovered: (tag) async {
        uid = uidOf(tag);
        done = true;
        if (uid != null) {
          await NfcManager.instance.stopSession(alertMessage: 'Chip erkannt ✅');
        } else {
          await NfcManager.instance.stopSession(errorMessage: 'Dieser Chip hat keine lesbare Nummer.');
        }
      },
      onError: (e) async {
        done = true;
      },
    );
    for (var i = 0; i < 600 && !done; i++) {
      await Future.delayed(const Duration(milliseconds: 100));
    }
    return uid;
  }

  static String link(String id) => 'https://hunterofskill.github.io/nexus/#nx=${Uri.encodeComponent(id)}';

  static String text(Item it, NxCategory? c) {
    final d = it.data;
    String opt(String k) {
      final f = c?.fields.where((f) => f.key == k).firstOrNull;
      return f?.options.where((o) => o.key == d[k]).firstOrNull?.label ?? (d[k] ?? '');
    }

    final ls = <String>[it.name];
    if ((d['material'] ?? '').isNotEmpty) ls.add('Material: ${opt('material')}');
    if ((d['marke'] ?? '').isNotEmpty) ls.add('Marke: ${d['marke']}');
    if ((d['farbe'] ?? '').isNotEmpty || (d['farbhex'] ?? '').startsWith('#')) ls.add('Farbe: ${d['farbe'] ?? ''}${(d['farbhex'] ?? '').startsWith('#') ? ' (${d['farbhex']})' : ''}');
    if ((d['gewicht'] ?? '').isNotEmpty) ls.add('Gewicht: ${d['gewicht']} g');
    if ((d['preis'] ?? '').isNotEmpty) ls.add('Preis: ${d['preis']} €');
    return ls.join('\n');
  }

  /// Tag beschreiben. Gibt eine Meldung für den Nutzer zurück.
  static Future<String> write(Item it, NxCategory? c) async {
    if (!await available()) return 'NFC ist auf diesem Gerät nicht verfügbar.';
    // passt alles drauf? Sonst kürzer: erst nur die ersten Zeilen, zuletzt nur der Link (öffnet trotzdem das Filament)
    final uri = NdefRecord.createUri(Uri.parse(link(it.id)));
    final full = text(it, c).split('\n');
    final tries = <NdefMessage>[
      NdefMessage([uri, NdefRecord.createText(full.join('\n'))]),
      if (full.length > 2) NdefMessage([uri, NdefRecord.createText(full.take(2).join('\n'))]),
      NdefMessage([uri, NdefRecord.createText(full.first)]),
      NdefMessage([uri]),
    ];
    String? result;
    await NfcManager.instance.startSession(
      pollingOptions: {NfcPollingOption.iso14443}, // NTAG-Aufkleber; ohne FeliCa/ISO15693 (bräuchten weitere Einträge)
      alertMessage: 'Halte das iPhone oben an den NFC-Tag der Spule',
      onDiscovered: (tag) async {
        final ndef = Ndef.from(tag);
        if (ndef == null || !ndef.isWritable) {
          result = 'Dieser Tag lässt sich nicht beschreiben.';
          await NfcManager.instance.stopSession(errorMessage: result);
          return;
        }
        final msg = tries.where((m) => m.byteLength <= ndef.maxSize).firstOrNull;
        if (msg == null) {
          result = 'Der Tag ist zu klein (${ndef.maxSize} Bytes) – nicht einmal der Link passt drauf.';
          await NfcManager.instance.stopSession(errorMessage: 'Tag zu klein');
          return;
        }
        final short = msg != tries.first;
        try {
          await ndef.write(msg);
          result = short ? '✅ Tag beschrieben (gekürzt, der Tag ist klein) – iPhone an die Spule halten öffnet dieses Filament.' : '✅ Tag beschrieben – iPhone an die Spule halten öffnet jetzt dieses Filament.';
          await NfcManager.instance.stopSession(alertMessage: 'Fertig ✅');
        } catch (e) {
          result = 'Schreiben fehlgeschlagen: $e';
          await NfcManager.instance.stopSession(errorMessage: 'Schreiben fehlgeschlagen');
        }
      },
      onError: (e) async {
        result ??= e.message;
      },
    );
    // warten, bis die Sitzung zu Ende ist
    for (var i = 0; i < 600 && result == null; i++) {
      await Future.delayed(const Duration(milliseconds: 100));
    }
    return result ?? 'Abgebrochen.';
  }

  /// Tag lesen → ID des Filaments (oder null). [onMsg] bekommt Hinweise für den Nutzer.
  static Future<String?> readId({void Function(String)? onMsg}) async {
    if (!await available()) {
      onMsg?.call('NFC ist auf diesem Gerät nicht verfügbar.');
      return null;
    }
    String? id;
    var done = false;
    await NfcManager.instance.startSession(
      pollingOptions: {NfcPollingOption.iso14443}, // NTAG-Aufkleber; ohne FeliCa/ISO15693 (bräuchten weitere Einträge)
      alertMessage: 'Halte das iPhone oben an den NFC-Tag der Spule',
      onDiscovered: (tag) async {
        final ndef = Ndef.from(tag);
        final m = ndef?.cachedMessage ?? (ndef != null ? await ndef.read() : null);
        for (final r in m?.records ?? const <NdefRecord>[]) {
          final s = utf8.decode(r.payload, allowMalformed: true);
          final mm = RegExp(r'#nx=([^&\s]+)').firstMatch(s);
          if (mm != null) {
            id = Uri.decodeComponent(mm.group(1)!);
            break;
          }
        }
        // kein Nexus-Link drauf? Dann über die Seriennummer des Chips suchen (Chip vorher dem Filament zugeordnet)
        if (id == null) {
          final u = uidOf(tag);
          if (u != null) id = 'uid:$u';
        }
        done = true;
        if (id != null) {
          await NfcManager.instance.stopSession(alertMessage: 'Gelesen ✅');
        } else {
          await NfcManager.instance.stopSession(errorMessage: 'Auf diesem Tag ist kein Nexus-Filament gespeichert.');
          onMsg?.call('Auf diesem Tag ist kein Nexus-Filament gespeichert.');
        }
      },
      onError: (e) async {
        done = true;
      },
    );
    for (var i = 0; i < 600 && !done; i++) {
      await Future.delayed(const Duration(milliseconds: 100));
    }
    return id;
  }
}

/// Knopf „NFC-Tag beschreiben“ in der Filament-Karte
class NfcWriteButton extends StatelessWidget {
  const NfcWriteButton({super.key, required this.item, required this.cat});
  final Item item;
  final NxCategory? cat;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          icon: const Icon(Icons.nfc_rounded),
          label: const Text('NFC-Tag beschreiben'),
          onPressed: () async {
            final r = await NxNfc.write(item, cat);
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(r)));
          },
        ),
      );
}

/// Knopf „Chip der Rolle zuordnen“: feste Hersteller-Chips über ihre Seriennummer erkennen
class NfcAssignButton extends StatelessWidget {
  const NfcAssignButton({super.key, required this.item, required this.store});
  final Item item;
  final Store store;
  @override
  Widget build(BuildContext context) {
    final cur = item.data['nfcuid'] ?? '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          icon: const Icon(Icons.link_rounded),
          label: Text(cur.isEmpty ? 'Chip der Rolle zuordnen' : 'Chip neu zuordnen'),
          onPressed: () async {
            final u = await NxNfc.readUid(onMsg: (m) {
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
            });
            if (u == null) return;
            // derselbe Chip darf nur an einem Filament hängen
            for (final o in store.items.where((x) => x.id != item.id && x.data['nfcuid'] == u)) {
              await store.saveItem(old: o, name: o.name, cat: o.cat, data: Map.of(o.data)..remove('nfcuid'), note: o.note, images: o.images);
            }
            await store.saveItem(old: item, name: item.name, cat: item.cat, data: Map.of(item.data)..['nfcuid'] = u, note: item.note, images: item.images);
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('✅ Chip $u zugeordnet – „NFC lesen“ öffnet jetzt dieses Filament.')));
          },
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(cur.isEmpty ? 'Für Chips, die schon auf der Rolle sind und sich nicht beschreiben lassen.' : 'Zugeordnet: $cur', style: const TextStyle(color: Colors.white38, fontSize: 12)),
        ),
      ]),
    );
  }
}
