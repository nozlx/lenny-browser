# Lenny-Browser

Ein iPhone-Browser, in dem überall Lenny ist. Eine richtige App mit eigenem Icon auf dem Homescreen.

**[ZIP herunterladen](https://github.com/nozlx/lenny-browser/releases/latest/download/Lenny-Browser-iPhone.zip)**

## Das kann er

- 8 Lenny-Styles mit eigenem Hintergrund, eigener Farbe und eigenem Spruch
- 4 App-Icons zum Umschalten
- Tabs, private Tabs, Lesezeichen und Verlauf
- Google, Brave Search, DuckDuckGo oder Ecosia als Suchmaschine
- Sperrt 20 bekannte Werbe- und Tracking-Server
- Lenny schwebt über Webseiten: antippen oder wegziehen
- Lenny-Regen im Menü

## Installieren

Die App ist nicht im App Store. Du installierst sie einmal über einen Windows-PC.

**Du brauchst:** ein iPhone mit iOS 16 oder neuer, ein Ladekabel, einen Windows-PC und einen Apple Account (kostenlos reicht).

### 1. PC vorbereiten

1. Lade das ZIP oben herunter. Rechtsklick darauf, dann **Alle extrahieren**.
2. Installiere [Sideloadly](https://sideloadly.io). Das Programm bringt die App aufs iPhone.
3. Sideloadly braucht iTunes und iCloud **direkt von Apple**, nicht aus dem Microsoft Store. Die Links stehen auf der Sideloadly-Seite.

### 2. App aufs iPhone laden

1. Verbinde das iPhone per Kabel und tippe auf **Vertrauen**.
2. Öffne Sideloadly und zieh die Datei `LennyBrowser.ipa` hinein.
3. Gib deinen Apple Account ein und klick auf **Start**.
4. Warte, bis unten **Done** steht.

Sideloadly ist ein fremdes Programm und braucht deinen Apple Account zum Signieren. Wenn du dein Hauptkonto nicht nutzen willst, leg dir dafür ein zweites an.

### 3. Auf dem iPhone freischalten

1. **Einstellungen > Allgemein > VPN & Geräteverwaltung**: deinen Apple Account antippen und **Vertrauen** wählen.
2. **Einstellungen > Datenschutz & Sicherheit > Entwicklermodus**: einschalten. Das iPhone startet neu.
3. Lenny-Browser öffnen. Fertig.

## Wenn etwas nicht klappt

| Problem | Lösung |
| --- | --- |
| Die App geht nach 7 Tagen nicht mehr auf | Normal bei einem kostenlosen Apple Account. Schritt 2 wiederholen, deine Daten bleiben. |
| „Nicht vertrauenswürdiger Entwickler“ | Schritt 3, Punkt 1 machen. |
| Der Entwicklermodus fehlt in den Einstellungen | Erst Schritt 2 machen, danach taucht er auf. |
| Sideloadly findet das iPhone nicht | iPhone entsperren, Kabel neu einstecken, iTunes von Apple installieren. |
| Installieren geht nicht, weil es zu viele Apps sind | Mit einem kostenlosen Konto gehen nur 3 solche Apps gleichzeitig. Lösch eine davon. |

## Bedienen

- **Suchen:** unten in die Leiste tippen, Wort oder Adresse eingeben
- **Style oder Icon ändern:** Menü (drei Punkte), dann **Styles & Einstellungen**
- **Neu laden:** Seite nach unten ziehen
- **Lenny ausblenden:** in den Einstellungen **Lenny schwebt über Webseiten** ausschalten

## Gut zu wissen

- Als Standardbrowser lässt sich die App nicht einstellen. Dafür verlangt Apple eine Sondergenehmigung.
- Verlauf und Lesezeichen bleiben auf deinem iPhone.
- Die Webseiten laufen über WebKit, die Technik hinter Safari.

## Selbst bauen

Auf einem Mac mit Xcode: `brew install xcodegen`, dann `xcodegen generate` und `LennyBrowser.xcodeproj` öffnen. Ohne Mac baut GitHub die App bei jeder Änderung automatisch (Reiter **Actions**).
