# Nexus – echte App (Flutter)

Eigene App für iPhone (und später Android), gleiche Firebase-Daten wie die Webseite.

- `lib/` – App-Code (`main.dart`, `store.dart` = Daten, `iap.dart` = Abo, `screens/` = Bildschirme)
- `assets/cats.json` – Kategorien und Felder, aus `index.html` der Webseite übernommen
- `ios_assets/` – App-Icon
- Gebaut wird in Codemagic (Workflow „Nexus App (Flutter) iOS“), die Plattform-Ordner erzeugt `flutter create` beim Build.
- Version 1: Kategorien, Artikel, Bilder mit Zoom, Konto, Premium-Abo, Messer (§ 42a) und Filament. Sensoren folgen.

Automatische Builds: Änderungen in app/ auf main starten den Codemagic-Workflow „Nexus App (Flutter) iOS“.
