# Änderungsprotokoll – Nexus

Versionsnummern nach dem Muster **Groß.Funktion.Korrektur** (Semantic Versioning):

- **Erste Zahl:** großer Umbau oder eine Änderung, die für Nutzer etwas grundlegend ändert. Die anderen Zahlen fangen wieder bei 0 an.
- **Zweite Zahl:** neue Funktion oder neues sichtbares Element. Die letzte Zahl fängt wieder bei 0 an.
- **Dritte Zahl:** Fehlerbehebung oder kleine Anpassung.

Gezählt wird ab dem Start auf GitHub am 23.11.2026 (1.0.0). Die Nummer steht in der App neben dem Titel, sichtbar nur für das Besitzer-Konto.

## 2.21.1 – 26.12.2026 · Verbesserung
- Sensor-Liste: Pflanzenfotos deutlich größer (füllen die Höhe des Kästchens, auf dem Handy 64 × ~108 px statt 44 × 44 px). Die Kästchen bleiben gleich hoch, das Diagramm gibt dafür etwas Breite ab.

## 2.21.0 – 26.12.2026 · Neue Funktion
- Kategorie in der Hauptansicht lange gedrückt halten (ca. ½ Sekunde): Sie hängt am Finger und unten erscheint ein roter Mülleimer-Kreis. Hineinziehen und loslassen → Sicherheitsfrage → Kategorie samt Einträgen löschen. Woanders loslassen bricht ab; kurzes Tippen öffnet die Kategorie wie bisher.

## 2.20.0 – 26.12.2026 · Neue Funktion
- Demo-Modus: Jedes Beispiel hat jetzt zwei eigene gezeichnete Bilder (Jagdmesser, Taschenmesser, Flipper, Monstera, Zwergbanane, Olivenbaum, zwei Filmplakate, Sneaker, Wanderstiefel, Filamentrollen in Schwarz und Gold, Kombizange, Wasserpumpenzange, Kürbissuppe) – auch in der echten App.
- Mit Premium ist „The Collector's App“ goldgelb, „★ Premium“ steht direkt dahinter.

## 2.19.0 – 26.12.2026 · Neue Funktion
- Wer Premium hat (Abo, frühe Konten, Besitzer), sieht unter „The Collector's App“ ein goldgelbes „★ Premium“ – auch in der echten App.
- Demo-Modus sieht jetzt aus wie frisch heruntergeladen: Admin-Kästchen (Besucherzahlen) und Versionsnummer sind ausgeblendet, kein „Premium“-Schriftzug.

## 2.18.0 – 26.12.2026 · Neue Funktion
- Demo-Modus (Einstellungen, nur Besitzer) zeigt jetzt die App so, wie Leute ohne Abo sie sehen: alle Kategorien mit einer erfundenen Beispiel-Sammlung (15 Artikel mit gezeichneten Beispielbildern).
- Ansehen, Suchen, Sortieren und Zoomen gehen; Hinzufügen, Bearbeiten, Löschen und neue Kategorien öffnen das Premium-Fenster.
- Die echte Sammlung bleibt dabei unberührt – im Demo-Modus wird nichts gespeichert. Sensoren und Messer-Onlinesuche sind im Demo ausgeblendet.

## 2.17.0 – 26.12.2026 · Neue Funktion
- Einstellungen: Schalter „Bewegung anhalten“ – alle Hintergrund-Bewegungen in allen Kategorien stehen still, es bleibt das fertige Bild (wird pro Gerät gemerkt)

## 2.16.0 – 24.12.2026 · Neue Funktion
- Premium-Abo (0,99 €/Monat oder 9,99 €/Jahr, Kauf über Apple in der iPhone-App): ohne Premium 2 Kategorien (in den Einstellungen per Auswahlmenü wählbar) und insgesamt 12 Artikel; beim 13. Artikel oder einer neuen Kategorie erscheint das Premium-Fenster mit den Preisen
- Konten, die bis 24.12.2026, 01:20 Uhr angelegt wurden, bleiben dauerhaft Premium; was über der Grenze liegt, bleibt erhalten
- Einstellungen: Abschnitt „Premium & Kategorien“ – mit Premium beliebige Kategorien ein- und ausblenden; für den Besitzer ein Demo-Modus (Gratis-Ansicht wie neue Nutzer)
- Registrierung wieder für alle offen
- iPhone-App: Kauf, Wiederherstellen und Abo-Stand über StoreKit; der Abo-Stand gilt danach auf allen Geräten

## 2.15.1 – 24.12.2026 · Korrektur
- Detailansicht: nach unten wischen (wenn das Fenster ganz oben ist) schließt sie – das Fenster folgt dem Finger und springt bei kurzem Wischen zurück; auf dem Diagramm und beim seitlichen Blättern in der Galerie passiert nichts

## 2.15.0 – 24.12.2026 · Neue Funktion
- Bild-Vollansicht: Antippen eines Bilds in der Detailansicht öffnet es im Vollbild – mit zwei Fingern zoomen (bis 6-fach), mit einem Finger verschieben, Doppeltipp zoomt 2,5-fach rein bzw. zurück, zur Seite wischen blättert, nach unten wischen schließt; am PC Mausrad, Pfeiltasten und Esc

## 2.14.1 – 23.12.2026 · Korrektur
- Bilder: Scheitert das Laden eines Bilds (z. B. direkt nach dem Start, wenn die Verbindung noch nicht steht), versucht die App es automatisch erneut – nach 1, 2, 4 … Sekunden und wenn die App wieder geöffnet wird oder das Internet zurückkommt
- Solange ein Bild noch lädt, zeigt die Karte einen sanft pulsierenden Platzhalter statt eines kaputten Bilds mit dem Namen darin

## 2.14.0 – 22.12.2026 · Neue Funktion
- Sensoren-Übersicht: dritter Sortier-Knopf „⏳ Gießen“ – die Pflanze, die als Nächstes gegossen werden muss, steht oben; ohne Prognose danach nach Feuchte
- Gieß-Prognose farbig: noch 5 Tage oder weniger orange, noch 1 Tag oder weniger rot (Karten, Sensoren-Übersicht, Detailansicht)

## 2.13.3 – 22.12.2026 · Korrektur
- Gieß-Prognose („⏳ in X T.“): verschwindet nicht mehr, wenn im Sensor-Verlauf eine Lücke ist (Home Assistant hat eine Weile nichts abgelegt); neu gerechnet wird nur nach dem Gießen (Feuchte springt um 5 % oder mehr nach oben) oder nach über 7 Tagen Pause

## 2.13.2 – 21.12.2026 · Korrektur
- Bilder im Formular: eigener Knopf „📷 Bilder auswählen“ statt des Browser-Standardfelds („Dateien auswählen / Keine … ausgewählt“); zeigt danach „Mehr Bilder 3/8“ und bei 8 Bildern „Alle Plätze voll“
- Hinweistext über dem Bilder-Feld größer und besser lesbar

## 2.13.1 – 20.12.2026 · Korrektur
- Verlauf in der Pflanzenkarte: Beim seitlichen Wischen über das Diagramm bleibt die Seite jetzt stehen, auch wenn der Finger dabei etwas nach oben oder unten wandert; senkrecht wischen scrollt weiter normal

## 2.13.0 – 19.12.2026 · Neue Funktion
- Sensoren-Übersicht: zwei Knöpfe neben „Alle Pflanzen zeigen“ – „💧 Feuchte“ (die trockenste oben) und „Nr.“ (nach Sensornummer); der aktive Knopf leuchtet grün, die Wahl merkt sich das Gerät

## 2.12.4 – 19.12.2026 · Korrektur
- Sensoren-Übersicht: sortiert nach Bodenfeuchte, die trockenste Pflanze steht ganz oben (vorher nach Sensornummer); bei gleichem Wert entscheidet die Sensornummer, Sensoren mit veralteten Werten folgen danach, Sensoren ohne Werte stehen ganz unten

## 2.12.3 – 19.12.2026 · Korrektur
- Pflanzensensoren: Erkennt ein Sensor das Gießen, wird nur noch seine eigene Pflanze als gegossen eingetragen (vorher alle Pflanzen außer den winterharten); Pflanzen ohne Sensor trägt man selbst ein
- Einmalige Korrektur: Der automatische Eintrag aus der Nacht zum 19.12.2026 wird bei allen Pflanzen zurückgenommen, die ihn nur über die alte Regel bekommen hatten (der Zeitpunkt davor kommt zurück); Pflanzen, deren eigener Sensor gemessen hat, behalten ihn

## 2.12.2 – 18.12.2026 · Korrektur
- Pflanzen mit Sensor: Gießintervall ausgeblendet (Karte, Detailansicht, Formular) – Sensor und Gieß-Prognose übernehmen; ohne Sensor bleibt alles wie bisher

## 2.12.1 – 18.12.2026 · Korrektur
- Versionsnummer nach Semantic Versioning (vorher V5.2) und dieses Änderungsprotokoll

## 2.12.0 – 17.12.2026 · Neue Funktion
- Ganze Bilder in der Detailansicht, klare Vorschaubilder, Versionsnummer für den Besitzer (`073a8c3`)

## 2.11.1 – 17.12.2026 · Korrektur
- Pflanzen-Verlauf: Wert-Anzeige verschwindet beim nächsten Tippen (`d581359`)

## 2.11.0 – 16.12.2026 · Neue Funktion
- Sensoren: Temperatur bei jeder Pflanze anzeigen (Liste und Karten) (`862f4e4`)

## 2.10.3 – 12.12.2026 · Korrektur
- Sensoren: Anzahl am Knopf, Stab-Symbol vor der Sensornummer (`2401923`)

## 2.10.2 – 12.12.2026 · Korrektur
- iPhone: Heranzoomen mit zwei Fingern abgeschaltet (Safari stürzte dabei ab) (`11accc2`)

## 2.10.1 – 12.12.2026 · Korrektur
- Pflanzen: Gießintervall nur noch über „Bearbeiten“ änderbar (`a2bccc4`)

## 2.10.0 – 12.12.2026 · Neue Funktion
- Sensoren-Ansicht: Sensornummer bei jeder Pflanze anzeigen (`41ade16`)

## 2.9.2 – 12.12.2026 · Korrektur
- Sensoren-Ansicht: nach Sensornummer sortiert (Nr. 1, Nr. 2, …) (`d196ae3`)

## 2.9.1 – 12.12.2026 · Korrektur
- Hintergrund: N und Lichtpunkte nicht mehr verzerrt (`3c7863f`)

## 2.9.0 – 11.12.2026 · Neue Funktion
- Pflanzen: Gieß-Prognose aus dem Feuchte-Verlauf („Gießen in ca. X Tagen“) (`ba9be09`)

## 2.8.2 – 11.12.2026 · Korrektur
- Pflanzen-Verlauf: Lücken ohne Verbindung gestrichelt mit „keine Verbindung“ (`35c5fb0`)

## 2.8.1 – 11.12.2026 · Korrektur
- Messer-Karten: feste, aufgeräumte Ordnung der Eigenschaften (`5f9e084`)

## 2.8.0 – 11.12.2026 · Neue Funktion
- Messer: § 42a auf den Karten und in der Detailansicht grün (konform) bzw. rot (Führverbot) (`42fb05a`)

## 2.7.1 – 11.12.2026 · Korrektur
- Messer-Suche: echte Knivesandtools-Beschriftungen, Typ aus Titel/Adresse, „aus einem Stück“ = Full Tang (`fa8af4d`)

## 2.7.0 – 11.12.2026 · Neue Funktion
- Messer: Knivesandtools-Suche (nur Besitzer), Bauart, § 42a WaffG und weitere Eigenschaften (`ae094dc`)

## 2.6.0 – 10.12.2026 · Neue Funktion
- Pflanzenkarte: großes Feuchte-Diagramm mit genauen Werten (`854c387`)

## 2.5.5 – 09.12.2026 · Korrektur
- Sensoren-Liste: Skala rechts beim aktuellen Wert (`5ff9822`)

## 2.5.4 – 09.12.2026 · Korrektur
- Sensoren-Liste: Skala 0–100 % mit großen und kleinen Strichen (`98084d0`)

## 2.5.3 – 09.12.2026 · Korrektur
- Pflanzen: Akku auch bei Karten mit Zeichnung neben der Feuchte (`3a8e2cd`)

## 2.5.2 – 09.12.2026 · Korrektur
- Startbildschirm: Lichtpunkte fließen ins Zentrum statt nach außen (`4754d82`)

## 2.5.1 – 09.12.2026 · Korrektur
- Sensoren-Übersicht direkt in der Pflanzenansicht statt im Fenster (`06affc8`)

## 2.5.0 – 09.12.2026 · Neue Funktion
- Pflanzen: Sensoren-Übersicht mit Feuchte-Verlauf (nur für den Besitzer) (`72308c8`)

## 2.4.0 – 08.12.2026 · Neue Funktion
- Pflanzen: Akkustand des Sensors neben der Bodenfeuchte (`06d52ea`)

## 2.3.5 – 08.12.2026 · Korrektur
- Besucherzähler: Personen statt Doppelzählung, höchstens 1 Aufruf pro Gerät alle 30 Min. (`7313f49`)

## 2.3.4 – 06.12.2026 · Korrektur
- Abmelden: Anmeldefenster kommt sofort statt nach 6 Sekunden (`b524764`)

## 2.3.3 – 06.12.2026 · Korrektur
- Fix: Ansicht in eigenen Kategorien reagierte nicht auf X/Bearbeiten (`69d3087`)

## 2.3.2 – 06.12.2026 · Korrektur
- Kleine Handys, große Schrift, Tablets: nichts steht mehr über (`ed5ea84`)

## 2.3.1 – 06.12.2026 · Korrektur
- Thema „Beauty“: Hintergrund in Pastellfarben (`75abaff`)

## 2.3.0 – 06.12.2026 · Neue Funktion
- Hintergrund-Thema „Beauty“: Nagellack und Schminke fliegen durchs Bild (`808f56b`)

## 2.2.4 – 06.12.2026 · Korrektur
- „Alle Kategorien“: Knopf für neue Kategorie neben „Sortieren“ (`e8da497`)

## 2.2.3 – 06.12.2026 · Korrektur
- Handy: „Transparenz“ steht wieder am Regler (`0a515ed`)

## 2.2.2 – 06.12.2026 · Korrektur
- Kategorie löschen: kräftig roter Knopf oben rechts (`3347c96`)

## 2.2.1 – 06.12.2026 · Korrektur
- Registrieren für eine Stunde offen (bis 06.12.2026, 16:20 Uhr) (`1eec9c2`)

## 2.2.0 – 06.12.2026 · Neue Funktion
- Passwortfelder: Auge zum Anzeigen des Passworts (`563166a`)

## 2.1.0 – 06.12.2026 · Neue Funktion
- Sensoren: Gießen erkannt → alle Pflanzen außer winterharte gegossen (`61101ac`)

## 2.0.0 – 03.12.2026 · Großer Umbau
- Nexus nur noch für bestehende Konten (`bd73dd4`)

## 1.9.0 – 02.12.2026 · Neue Funktion
- Pflanzen: Sortierung „Sensoren zuerst“ (`8359450`)

## 1.8.0 – 01.12.2026 · Neue Funktion
- Offline-Modus und automatische Aktualisierung (`aa88ebf`)

## 1.7.0 – 30.11.2026 · Neue Funktion
- Werkzeug: Messer erkennen (CutiX 90 10 165 u. a.) (`a387aba`)

## 1.6.2 – 29.11.2026 · Korrektur
- Transparenz-Regler länger (`4a8ae96`)

## 1.6.1 – 29.11.2026 · Korrektur
- Kategorie Pflanzen: Fenster im Hintergrund wieder entfernt (`12d8d3b`)

## 1.6.0 – 29.11.2026 · Neue Funktion
- Kategorie Pflanzen: Fenster mit Garten, Futtersilo und Vögeln im Hintergrund (`e6f36c5`)

## 1.5.0 – 29.11.2026 · Neue Funktion
- Startbildschirm „Pflanzen“: Garten nach Jahreszeit, per Wischen wählbar (`f630317`)

## 1.4.0 – 29.11.2026 · Neue Funktion
- Startbildschirm „Pflanzen“: Fenster mit Garten, Futtersilo und Vögeln, Raum wird hell (`101453f`)

## 1.3.0 – 29.11.2026 · Neue Funktion
- Neuer Startbildschirm „Pflanzen“: Licht geht an, Pflanzen wachsen zum Licht (`7b34fd8`)

## 1.2.2 – 29.11.2026 · Korrektur
- Pflanzensensoren (Home Assistant) wieder zusammengeführt (`fb67995`)

## 1.2.1 – 29.11.2026 · Korrektur
- Pflanzen: Online-Suche findet deutsche Namen und ignoriert Zählnummern, Formular passt auf 390px (`a49f6ac`)

## 1.2.0 – 28.11.2026 · Neue Funktion
- Pflanzen: Feuchtigkeitssensoren über Home Assistant, Gießen wird automatisch erkannt (`87fde50`)

## 1.1.0 – 23.11.2026 · Neue Funktion
- Lauflicht am Fensterrand: zwei ausfadende Linien mit konstantem Tempo (`73e2700`)

## 1.0.3 – 23.11.2026 · Korrektur
- Fenster in Kategoriefarbe (`0f73a9b`)

## 1.0.2 – 23.11.2026 · Korrektur
- Fenster deckend und lesbar, Kategorie löschen als kleines Symbol (`2334379`)

## 1.0.1 – 23.11.2026 · Korrektur
- Konto löschen versteckt unter Weitere Optionen, Bestätigung per LÖSCHEN (`3c95722`)

## 1.0.0 – 23.11.2026
- Stand beim Start auf GitHub: Sammlung mit Kategorien, Konten (Firebase), Startbildschirm
