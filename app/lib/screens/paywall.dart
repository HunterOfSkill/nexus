import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../iap.dart';
import '../main.dart' show app, gold, iap;

/// Abo-Fenster: erscheint, wenn man im Demo-Modus etwas anlegen, ändern oder löschen will
void showPaywall(BuildContext context, {String reason = ''}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => Paywall(reason: reason),
  );
}

class Paywall extends StatelessWidget {
  const Paywall({super.key, required this.reason});
  final String reason;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([iap, app]),
      builder: (context, _) {
        if (app.premiumNow) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('⭐ Danke! Premium ist aktiv.', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                const Text('Jetzt kannst du deine eigene Sammlung anlegen.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 16),
                FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Los geht’s')),
              ]),
            ),
          );
        }
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('⭐', style: TextStyle(fontSize: 44)),
              const SizedBox(height: 6),
              const Text('Für mehr jetzt Premium-Funktionen einschalten', textAlign: TextAlign.center, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, height: 1.25)),
              if (reason.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    reason == 'limit'
                        ? 'Ohne Abo sind ${AppState.freeLimit} eigene Einträge frei – die hast du angelegt. Mit Premium werden es unbegrenzt viele.'
                        : reason == 'cats'
                            ? 'Eigene Kategorien anlegen, ändern und löschen gibt es mit Premium.'
                            : 'Ohne Abo kannst du bis zu ${AppState.freeLimit} eigene Einträge anlegen. Mit Premium unbegrenzt viele, dazu eigene Kategorien.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
              const SizedBox(height: 14),
              for (final t in const [
                'Eigene Kategorien anlegen und die vorhandenen nutzen und ändern',
                'Unbegrenzt viele Einträge mit Fotos',
                'Kein Konto nötig – alles bleibt auf deinem Gerät',
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [const Icon(Icons.check, color: Color(0xFF7FE0A0), size: 20), const SizedBox(width: 8), Expanded(child: Text(t))]),
                ),
              const SizedBox(height: 16),
              _buy(Iap.yearly, 'Jährlich', '${iap.price(Iap.yearly)} / Jahr', '2 Monate geschenkt', true),
              const SizedBox(height: 10),
              _buy(Iap.monthly, 'Monatlich', '${iap.price(Iap.monthly)} / Monat', 'jederzeit monatlich kündbar', false),
              if (iap.message != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(iap.message!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70))),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .05), borderRadius: BorderRadius.circular(12)),
                child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.phone_iphone, size: 18, color: Colors.white60),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Ohne Konto wird deine Sammlung nur auf diesem Gerät gespeichert und nicht mit anderen Geräten synchronisiert. Wer synchronisieren möchte, meldet sich in den Einstellungen mit einem Nexus-Konto an.',
                      style: TextStyle(fontSize: 12, color: Colors.white60),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 10),
              const Text(
                'Bezahlt wird über deine Apple-ID. Das Abo verlängert sich automatisch, wenn du es nicht mindestens 24 Stunden vor Ablauf kündigst. Kündigen kannst du jederzeit in den Einstellungen deiner Apple-ID.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: Colors.white54),
              ),
              Wrap(alignment: WrapAlignment.center, children: [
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

  Widget _buy(String id, String title, String price, String? hint, bool main) {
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
