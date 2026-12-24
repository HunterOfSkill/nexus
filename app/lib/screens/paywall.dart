import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../iap.dart';
import '../main.dart' show gold, iap;
import '../store.dart';

/// Premium-Fenster: erscheint erst, wenn man den 13. Artikel oder eine neue Kategorie anlegen will
void showPaywall(BuildContext context, Store store, {String reason = ''}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => Paywall(store: store, reason: reason),
  );
}

class Paywall extends StatelessWidget {
  const Paywall({super.key, required this.store, required this.reason});
  final Store store;
  final String reason;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([iap, store]),
      builder: (context, _) {
        if (!store.isFree) {
          return const SafeArea(
            child: Padding(padding: EdgeInsets.fromLTRB(24, 8, 24, 32), child: Text('⭐ Danke! Premium ist aktiv.', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
          );
        }
        final why = reason == 'items'
            ? 'Du hast schon ${store.items.length} Artikel angelegt – in der Gratis-Version sind bis zu ${Prem.limit} möglich.'
            : reason == 'cats'
                ? 'In der Gratis-Version kannst du ${Prem.cats} Kategorien nutzen. Mehr Kategorien und eigene gibt es mit Premium.'
                : '';
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('⭐', style: TextStyle(fontSize: 44)),
              const SizedBox(height: 6),
              const Text('Für mehr jetzt Premium-Funktionen einschalten', textAlign: TextAlign.center, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, height: 1.25)),
              if (why.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(why, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70))),
              const SizedBox(height: 14),
              for (final t in const ['Unbegrenzt viele Artikel', 'Alle Kategorien – und so viele eigene, wie du willst', 'Auf allen deinen Geräten'])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [const Icon(Icons.check, color: Color(0xFF7FE0A0), size: 20), const SizedBox(width: 8), Expanded(child: Text(t))]),
                ),
              const SizedBox(height: 16),
              _buy(context, Iap.yearly, 'Jährlich', '${iap.price(Iap.yearly)} / Jahr', '2 Monate geschenkt', true),
              const SizedBox(height: 10),
              _buy(context, Iap.monthly, 'Monatlich', '${iap.price(Iap.monthly)} / Monat', null, false),
              if (iap.message != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(iap.message!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70))),
              const SizedBox(height: 12),
              const Text(
                'Das Abo verlängert sich automatisch und ist jederzeit in den Einstellungen deiner Apple-ID kündbar. Die Zahlung erfolgt über deine Apple-ID.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: Colors.white54),
              ),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                TextButton(onPressed: () => launchUrl(Uri.parse('https://www.apple.com/legal/internet-services/itunes/dev/stdeula/')), child: const Text('Nutzungsbedingungen', style: TextStyle(fontSize: 12))),
                TextButton(onPressed: iap.busy ? null : iap.restore, child: const Text('Käufe wiederherstellen', style: TextStyle(fontSize: 12))),
              ]),
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Später')),
            ]),
          ),
        );
      },
    );
  }

  Widget _buy(BuildContext context, String id, String title, String price, String? hint, bool main) {
    final child = Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            if (hint != null) Text(hint, style: const TextStyle(fontSize: 12)),
          ]),
        ),
        Text(price, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      ]),
    );
    final onTap = iap.busy ? null : () => iap.buy(id);
    return SizedBox(
      width: double.infinity,
      child: main
          ? FilledButton(onPressed: onTap, style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))), child: child)
          : OutlinedButton(onPressed: onTap, style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))), child: child),
    );
  }
}
