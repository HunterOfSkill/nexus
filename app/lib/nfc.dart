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
  /// Tag verbinden: beschreiben, wenn es geht (notfalls gekürzt); sonst die Seriennummer des Chips merken.
  /// Gibt (Meldung, Seriennummer) zurück – die Seriennummer wird beim Filament gespeichert.
  static Future<(String, String?)> connect(Item it, NxCategory? c) async {
    if (!await available()) return ('NFC ist auf diesem Gerät nicht verfügbar.', null);
    final uri = NdefRecord.createUri(Uri.parse(link(it.id)));
    final full = text(it, c).split('\n');
    final tries = <NdefMessage>[
      NdefMessage([uri, NdefRecord.createText(full.join('\n'))]),
      if (full.length > 2) NdefMessage([uri, NdefRecord.createText(full.take(2).join('\n'))]),
      NdefMessage([uri, NdefRecord.createText(full.first)]),
      NdefMessage([uri]),
    ];
    String? result, uid;
    await NfcManager.instance.startSession(
      pollingOptions: {NfcPollingOption.iso14443},
      alertMessage: 'Halte das iPhone an den NFC-Tag bzw. Chip der Spule',
      onDiscovered: (tag) async {
        uid = uidOf(tag);
        final ndef = Ndef.from(tag);
        final msg = ndef != null && ndef.isWritable ? tries.where((m) => m.byteLength <= ndef.maxSize).firstOrNull : null;
        if (msg != null) {
          try {
            await ndef!.write(msg);
            result = msg != tries.first ? '✅ Tag beschrieben (gekürzt, der Tag ist klein) – iPhone dranhalten öffnet dieses Filament.' : '✅ Tag beschrieben – iPhone dranhalten öffnet dieses Filament.';
            await NfcManager.instance.stopSession(alertMessage: 'Fertig ✅');
            return;
          } catch (_) {
            // Schreiben ging schief → unten die Seriennummer nehmen
          }
        }
        if (uid != null) {
          result = '✅ Chip verbunden (Seriennummer $uid) – der Chip lässt sich nicht beschreiben, „NFC lesen“ erkennt ihn trotzdem.';
          await NfcManager.instance.stopSession(alertMessage: 'Chip verbunden ✅');
        } else {
          result = 'Dieser Tag lässt sich weder beschreiben noch erkennen.';
          await NfcManager.instance.stopSession(errorMessage: result);
        }
      },
      onError: (e) async {
        result ??= e.message;
      },
    );
    for (var i = 0; i < 600 && result == null; i++) {
      await Future.delayed(const Duration(milliseconds: 100));
    }
    return (result ?? 'Abgebrochen.', uid);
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
  const NfcWriteButton({super.key, required this.item, required this.cat, required this.store});
  final Item item;
  final NxCategory? cat;
  final Store store;
  @override
  Widget build(BuildContext context) {
    final cur = item.data['nfcuid'] ?? '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          icon: const Icon(Icons.nfc_rounded),
          label: const Text('NFC-Tag verbinden'),
          onPressed: () async {
            final (msg, uid) = await NxNfc.connect(item, cat);
            if (uid != null) {
              // derselbe Chip gehört nur zu einem Filament
              for (final o in store.items.where((x) => x.id != item.id && x.data['nfcuid'] == uid)) {
                await store.saveItem(old: o, name: o.name, cat: o.cat, data: Map.of(o.data)..remove('nfcuid'), note: o.note, images: o.images);
              }
              if (item.data['nfcuid'] != uid) await store.saveItem(old: item, name: item.name, cat: item.cat, data: Map.of(item.data)..['nfcuid'] = uid, note: item.note, images: item.images);
            }
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
          },
        ),
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Text('Beschreibt den Tag – oder merkt sich bei festen Chips die Seriennummer.', style: TextStyle(color: Colors.white38, fontSize: 12)),
        ),
        if (cur.isNotEmpty) Text('Verbunden: $cur', style: const TextStyle(color: Colors.white38, fontSize: 12)),
      ]),
    );
  }
}
