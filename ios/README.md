# Nexus als iPhone-App

Kleine iPhone-Hülle (SwiftUI + WKWebView), die https://hunterofskill.github.io/nexus/ im Vollbild zeigt.
Updates an `index.html` sind sofort in der App – ein neuer Build ist nur für Änderungen in diesem Ordner nötig.

- Bundle-ID: `de.hunterofskill.nexus`
- Gebaut wird mit Codemagic (`codemagic.yaml` im Hauptordner, Workflow „Nexus iOS“), wie bei hello-tj: XcodeGen erzeugt das Xcode-Projekt, Upload zu TestFlight ohne automatische Beta-Prüfung.
- Signierung in Codemagic: Profil `nexus-appstore` (App Store) und das vorhandene Zertifikat `hellotj-dist`.
- Links auf andere Seiten öffnen in Safari; `alert()` der Seite erscheint als iOS-Dialog; Anmeldung bleibt gespeichert.
