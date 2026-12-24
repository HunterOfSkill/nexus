import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../main.dart' show gold;
import '../store.dart';
import 'category_edit.dart';
import 'paywall.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final free = store.isFree;
        final all = store.allCats;
        final vis = store.visCats.map((c) => c.key).toList();
        final counts = <String, int>{};
        for (final i in store.items) {
          counts[i.cat] = (counts[i.cat] ?? 0) + 1;
        }
        String st;
        if (store.demo) {
          st = 'Demo-Modus: du siehst Nexus wie neue Nutzer (Gratis-Version).';
        } else if (free) {
          st = 'Gratis-Version · ${store.items.length} von ${Prem.limit} Artikeln';
        } else if (store.premWhy == 'early') {
          st = 'Premium · dauerhaft frei (Konto von vor dem Store-Start)';
        } else {
          final u = (store.premDoc?['until'] as num?)?.toInt() ?? 0;
          final d = DateTime.fromMillisecondsSinceEpoch(u);
          st = 'Premium-Abo aktiv${u > 0 ? ' · bis ${d.day}.${d.month}.${d.year}' : ''}';
        }
        return Scaffold(
          appBar: AppBar(title: const Text('Einstellungen')),
          body: ListView(padding: const EdgeInsets.all(18), children: [
            const Text('⭐ PREMIUM & KATEGORIEN', style: TextStyle(color: Colors.white60, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1)),
            const SizedBox(height: 6),
            Text(st, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            if (free) ...[
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () => showPaywall(context, store),
                style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)),
                child: const Text('⭐ Premium holen', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
            if (store.canDemo || store.demo)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Demo-Modus'),
                subtitle: const Text('So sehen es Leute, die die App neu laden'),
                value: store.demo,
                onChanged: store.setDemo,
              ),
            const SizedBox(height: 14),
            if (free) ...[
              Text('Wähle deine ${Prem.cats} Kategorien:', style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 8),
              for (var i = 0; i < Prem.cats; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: DropdownButtonFormField<String>(
                    value: i < vis.length ? vis[i] : null,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: 'Kategorie ${i + 1}'),
                    items: [for (final c in all) DropdownMenuItem(value: c.key, child: Text('${c.name} (${counts[c.key] ?? 0})'))],
                    onChanged: (k) {
                      if (k == null) return;
                      final v = [...vis.take(Prem.cats)];
                      while (v.length < Prem.cats) {
                        v.add(all.firstWhere((c) => !v.contains(c.key)).key);
                      }
                      final other = v[1 - i];
                      v[i] = k;
                      if (other == k) v[1 - i] = all.firstWhere((c) => c.key != k).key;
                      store.setVis(v);
                    },
                  ),
                ),
            ] else ...[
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
                      store.setVis(all.where((x) => v.contains(x.key)).map((x) => x.key).toList());
                    },
                  ),
              ]),
              const SizedBox(height: 12),
              for (final c in store.customCats)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(backgroundColor: c.color, radius: 12),
                  title: Text(c.name),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CategoryEdit(store: store, edit: c))),
                ),
            ],
            const Divider(height: 36),
            Text('Angemeldet als ${store.user.email ?? ''}', style: const TextStyle(color: Colors.white60)),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                if (context.mounted) Navigator.popUntil(context, (r) => r.isFirst);
              },
              child: const Text('Abmelden'),
            ),
            const SizedBox(height: 30),
            const Center(child: Text('Nexus · App-Version 2.0.0', style: TextStyle(color: Colors.white38, fontSize: 12))),
          ]),
        );
      },
    );
  }
}
