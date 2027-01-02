import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../cloud_store.dart';
import '../demo_store.dart';
import '../main.dart' show app, gold, iap;
import '../nx_ui.dart';
import '../store.dart' show Store;
import 'category_edit.dart';
import 'login.dart';
import 'paywall.dart';
import 'splash.dart' show NxSplash;

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([app, look]),
      builder: (context, _) {
        final store = app.store;
        final all = store.allCats;
        final vis = store.visCats.map((c) => c.key).toList();
        final counts = <String, int>{};
        for (final i in store.items) {
          counts[i.cat] = (counts[i.cat] ?? 0) + 1;
        }
        final cloud = store is CloudStore ? store : null;
        String st;
        if (!app.premiumNow) {
          st = 'Ohne Abo · ${app.ownCount} von ${AppState.freeLimit} eigenen Einträgen';
        } else if (cloud != null && cloud.early) {
          st = 'Premium · dauerhaft frei (Konto von vor dem Store-Start)';
        } else if (app.premium) {
          final u = app.aboActive ? app.aboUntil : ((cloud?.premDoc?['until'] as num?)?.toInt() ?? 0);
          final d = DateTime.fromMillisecondsSinceEpoch(u);
          st = 'Premium-Abo aktiv${u > 0 ? ' · verlängert sich am ${d.day}.${d.month}.${d.year}' : ''}';
        } else {
          st = 'Kein aktives Abo – nur ansehen';
        }
        return PullToClose(
          child: Scaffold(
          backgroundColor: Colors.transparent,
          extendBodyBehindAppBar: true,
          appBar: AppBar(backgroundColor: Colors.transparent, title: const Text('Einstellungen')),
          body: NxBackground(
            cat: 'alle',
            scrim: .35,
            child: SafeArea(
              child: ListView(physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()), padding: const EdgeInsets.all(18), children: [
            if (app.owner) ...[
              _head('★ ADMIN'),
              _panel([
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Demo-Modus'),
                  subtitle: const Text('Zeigt die App so, wie Leute sie sehen, die sie gerade heruntergeladen und noch nicht gekauft haben. Deine Sammlung bleibt unverändert.'),
                  value: app.demoPref,
                  activeTrackColor: gold,
                  onChanged: app.setDemo,
                ),
              ]),
              const SizedBox(height: 18),
            ],
            _head('🎞️ AUSSEHEN'),
            _panel([
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tipps anzeigen'),
                subtitle: const Text('Kurze Hinweise wie „Ziehen zum Löschen“ (verschwinden nach 3 Sekunden).'),
                value: look.hintHold,
                activeTrackColor: gold,
                onChanged: look.setHintHold,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Bewegung anhalten'),
                subtitle: const Text('Der Hintergrund bleibt als ruhiges Bild stehen.'),
                value: look.still,
                activeTrackColor: gold,
                onChanged: look.setStill,
              ),
              const SizedBox(height: 6),
              const Text('Design', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              const Text('Standard: jede Kategorie mit eigenem Hintergrund. Oder ein ruhiger Farbverlauf für alles.', style: TextStyle(color: Colors.white54, fontSize: 13)),
              const SizedBox(height: 10),
              SizedBox(
                height: 118,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  for (final t in [null, ...nxThemes])
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: GestureDetector(
                        onTap: () => look.setTheme(t?.key ?? 'standard'),
                        child: Column(children: [
                          Container(
                            width: 58,
                            height: 86,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: look.theme == (t?.key ?? 'standard') ? gold : Colors.white24, width: look.theme == (t?.key ?? 'standard') ? 3 : 1),
                              gradient: t == null ? null : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: t.colors),
                              image: t == null ? const DecorationImage(image: AssetImage('assets/bg/phone_alle.jpg'), fit: BoxFit.cover) : null,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(t?.name ?? 'Standard', style: TextStyle(fontSize: 12, color: look.theme == (t?.key ?? 'standard') ? gold : Colors.white70)),
                        ]),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: 10),
              const Text('App-Symbol', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(spacing: 14, runSpacing: 10, children: [
                for (final e in const [['standard', 'Standard'], ['n', 'Nur N'], ['name', 'N + NEXUS']])
                  GestureDetector(
                    onTap: () async {
                      final ok = await look.setIcon(e[0]);
                      if (kIsWeb && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('In der Vorschau im Browser gibt es kein App-Symbol – der Wechsel funktioniert nur in der iPhone-App (TestFlight). Hier wird nur die Auswahl gezeigt.')));
                      } else if (!ok && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Das App-Symbol konnte nicht gewechselt werden.')));
                      }
                    },
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: look.icon == e[0] ? gold : Colors.transparent, width: 2.5),
                        ),
                        child: ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.asset('assets/icons/${e[0]}.png', width: 64, height: 64)),
                      ),
                      const SizedBox(height: 4),
                      Text(e[1], style: TextStyle(fontSize: 12, color: look.icon == e[0] ? gold : Colors.white70)),
                    ]),
                  ),
              ]),
              const SizedBox(height: 14),
              const Text('Startbildschirm', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Wrap(spacing: 12, runSpacing: 10, children: [
                for (final e in const [['nexus', 'Nexus-Netz'], ['leaf', 'Blätter'], ['garden', 'Pflanzen']])
                  GestureDetector(
                    onTap: () => look.setSplash(e[0]),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: look.splash == e[0] ? gold : Colors.white24, width: look.splash == e[0] ? 2.5 : 1),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: e[0] == 'garden'
                              ? Image.asset('assets/splash/phone_garden_${look.seasonNow}_6.jpg', width: 72, height: 156, fit: BoxFit.cover)
                              : Image.asset('assets/icons/splash_${e[0]}.jpg', width: 72, height: 156, fit: BoxFit.cover),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(e[1], style: TextStyle(fontSize: 12, color: look.splash == e[0] ? gold : Colors.white70)),
                    ]),
                  ),
              ]),
              if (look.splash == 'garden') ...[
                const SizedBox(height: 10),
                const Text('Jahreszeit im Garten', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final e in const [['auto', 'Automatisch'], ['spring', 'Frühling'], ['summer', 'Sommer'], ['autumn', 'Herbst'], ['winter', 'Winter']])
                    ChoiceChip(
                      label: Text(e[1]),
                      selected: look.season == e[0],
                      showCheckmark: false,
                      selectedColor: gold.withValues(alpha: .35),
                      onSelected: (_) => look.setSeason(e[0]),
                    ),
                ]),
              ],
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  icon: const Icon(Icons.play_circle_outline),
                  label: const Text('Startbildschirm ansehen'),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      fullscreenDialog: true,
                      builder: (ctx) => Material(type: MaterialType.transparency, child: NxSplash(style: look.splash, onDone: () => Navigator.pop(ctx))),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(children: [
                const Text('Transparenz'),
                Expanded(child: Slider(value: look.glass, onChanged: look.setGlass)),
                Text('${(look.glass * 100).round()} %'),
              ]),
            ]),
            const SizedBox(height: 18),
            _head('⭐ PREMIUM'),
            Text(st, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            if (!app.premiumNow) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Beispiele anzeigen'),
                subtitle: const Text('Erfundene Beispiel-Einträge zwischen deinen eigenen.'),
                value: app.showExamples,
                activeTrackColor: gold,
                onChanged: app.setShowExamples,
              ),
              const SizedBox(height: 4),
              FilledButton(
                onPressed: () => showPaywall(context),
                style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)),
                child: const Text('⭐ Premium holen', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
            TextButton(onPressed: iap.busy ? null : iap.restore, child: const Text('Käufe wiederherstellen')),
            const SizedBox(height: 10),
            _head('KATEGORIEN'),
            const Text('Welche Kategorien möchtest du sehen?', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final c in all)
                FilterChip(
                  label: Text('${c.name} (${counts[c.key] ?? 0})'),
                  selected: vis.contains(c.key),
                  selectedColor: c.color.withValues(alpha: .35),
                  showCheckmark: false,
                  onSelected: (on) {
                    final v = [...vis];
                    if (on) {
                      v.add(c.key);
                    } else if (v.length > 1) {
                      v.remove(c.key);
                    }
                    store.setVis(Store.visList(all.where((x) => v.contains(x.key)).map((x) => x.key).toList()));
                  },
                ),
            ]),
            const SizedBox(height: 8),
            const SizedBox(height: 10),
            const Text('Kategorien bearbeiten', style: TextStyle(fontWeight: FontWeight.w600)),
            Text(app.canCustom ? 'Name, Farbe und Felder ändern oder die Kategorie löschen – antippen.' : 'Mit Premium kannst du alle Kategorien anpassen.', style: const TextStyle(color: Colors.white60, fontSize: 13)),
            for (final c in all)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(backgroundColor: c.color, radius: 12),
                title: Text(c.name),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () {
                  if (app.canCustom) {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => CategoryEdit(store: store, edit: c)));
                  } else {
                    showPaywall(context, reason: 'cats');
                  }
                },
              ),
            const Divider(height: 36),
            _head('SPEICHERN & KONTO'),
            if (cloud != null) ...[
              Text('Angemeldet als ${cloud.user.email ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              const Text('Deine Sammlung wird mit deinem Nexus-Konto synchronisiert – auf allen Geräten und auf der Webseite gleich.', style: TextStyle(color: Colors.white60, fontSize: 13)),
              const SizedBox(height: 10),
              OutlinedButton(onPressed: app.signOut, child: const Text('Abmelden')),
            ] else ...[
              const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.phone_iphone, size: 18, color: Colors.white60),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Ohne Konto: Deine Sammlung ist nur auf diesem Gerät gespeichert und wird nicht mit anderen Geräten oder Konten synchronisiert. Löschst du die App, ist sie weg.',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ),
              ]),
              if (app.cloudAvailable) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
                  icon: const Icon(Icons.cloud_sync_outlined),
                  label: const Text('Mit Nexus-Konto anmelden (synchronisieren)'),
                ),
              ],
            ],
            const SizedBox(height: 30),
            const Center(child: Text('Nexus · App-Version V2.4.7', style: TextStyle(color: Colors.white54, fontSize: 12))),
            const SizedBox(height: 6),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Text('Genannte Marken und Spielenamen (z. B. Pokémon, Magic: The Gathering, Yu-Gi-Oh!) gehören ihren jeweiligen Inhabern. Nexus ist unabhängig und steht in keiner Verbindung zu ihnen.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 11)),
            ),
          ]),
            ),
          ),
        ));
      },
    );
  }

  Widget _panel(List<Widget> children) => Glass(
        radius: 18,
        alpha: .5,
        padding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
      );

  Widget _head(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(t, style: const TextStyle(color: Colors.white60, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1)),
      );
}
