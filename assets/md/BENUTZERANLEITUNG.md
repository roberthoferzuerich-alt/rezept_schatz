# 📖 Rezeptschatz – Das umfassende Benutzerhandbuch

Willkommen beim offiziellen Benutzerhandbuch für **Rezeptschatz** *(Stand: Version 1.2.0 – WebApp & Flutter-App)*, Ihrem privaten, selbstgehosteten Rezeptverwaltungs- und Kochsystem für die ganze Familie.

Rezeptschatz wurde für den modernen Kochalltag entwickelt: Ob auf dem Laptop am Schreibtisch, auf dem Tablet in der Küche oder auf dem Smartphone unterwegs – alle Ihre Rezepte, Fotos, Menüpläne und Einkäufe sind jederzeit blitzschnell und auch offline verfügbar.

---

## Inhaltsverzeichnis

1. [Überblick & Architektur](#1-überblick--architektur)
2. [Erste Schritte, Installation & Familienkonten](#2-erste-schritte-installation--familienkonten-pwa--android-app)
3. [Navigation, Benutzeroberfläche & Dunkelmodus](#3-navigation-benutzeroberfläche--dunkelmodus)
4. [Rezepte finden & kochen](#4-rezepte-finden--kochen)
   - [Suche, aufklappbare Filter & „Überrasch mich!“](#suche-aufklappbare-filter--überrasch-mich)
   - [Die Rezeptansicht & Küchen-Helfer](#die-rezeptansicht--küchen-helfer)
   - [Vollbild Koch-Modus & Koch-Timer](#vollbild-koch-modus--integrierter-koch-timer)
   - [Dynamischer Portionsrechner, Bewerten & Teilen](#dynamischer-portionsrechner-bewerten--teilen)
5. [Die Wege für neue Rezepte](#5-die-wege-für-neue-rezepte)
   - [Weg 1: Rezept manuell erfassen & Foto hochladen](#weg-1-rezept-manuell-erfassen--foto-hochladen)
   - [Weg 2: Web-Rezept-Import & Suche (inkl. Leckerschmecker.de)](#weg-2-neues-rezept-suchen--im-rezeptschatz--web-suchen)
   - [Weg 3: 📷 Kochbuch-Scan (OCR & Kamera)](#weg-3--kochbuch-scan-ocr--kamera)
   - [Weg 4: 🤖 Mit KI & Kühlschrank kochen (Foto-Scan)](#weg-4--mit-ki--kühlschrank-kochen-foto-scan)
6. [🥑 Nährwerte ermitteln & Kategorien zuweisen (KI-Rechner)](#6--nährwerte-ermitteln--kategorien-zuweisen-ki-rechner)
   - [Aufruf & Eingabe](#aufruf--eingabe)
   - [Automatische KI-Berechnung & Zutaten-Kategorien](#automatische-ki-berechnung--zutaten-kategorien)
   - [Nährwerte überprüfen, anpassen & Commit](#nährwerte-überprüfen-anpassen--commit)
7. [Einkaufsliste (inkl. Supermarkt-Abteilungen)](#7-einkaufsliste-inkl-supermarkt-abteilungen)
8. [Menüplaner](#8-menüplaner)
9. [Kategorien & Schlagwörter verwalten](#9-kategorien--schlagwörter-verwalten)
10. [📱 Mobile Flutter-App: 2-Wege-Sync, Updates & Offline-Nutzung](#10--mobile-flutter-app-2-wege-sync-updates--offline-nutzung)
    - [App-Icon & feste App-Signatur](#app-icon--feste-app-signatur)
    - [2-Wege-Synchronisation & Auto-Sync](#2-wege-synchronisation--auto-sync-beim-start)
    - [Automatisches Update-Banner](#automatisches-update-banner)
    - [Offline-Bildcache & Offline-Fähigkeit in der Küche](#offline-bildcache--offline-fähigkeit-in-der-küche)
11. [Administration & Server-Befehle (Raspberry Pi)](#11-administration--server-befehle-raspberry-pi)
    - [Software-Aktualisierung (Git Pull)](#software-aktualisierung-git-pull)
    - [Neuer Nährwert-Konsolenbefehl (`get:nutritional-val`)](#neuer-nährwert-konsolenbefehl-getnutritional-val)
    - [Dateirechte & Berechtigungen (`www-data`)](#dateirechte--berechtigungen-www-data)
    - [Caches leeren & Wartung](#caches-leeren--wartung)

---

## 1. Überblick & Architektur

Rezeptschatz kombiniert ein modernes Web-Frontend (Laravel, Livewire, Tailwind CSS) mit einer robusten MySQL/MariaDB-Datenbank und einer nativen **Flutter-App** für Smartphones und Tablets.

- **Entwicklungsumgebung:** Windows-Laptop mit Laragon (`http://Rezeptschatz.test:8081`).
- **Produktionsserver:** Raspberry Pi zu Hause im 24/7-Betrieb (`https://rhz.internet-box.ch:8449`).
- **App-Download:** Direkt über den Raspberry Pi (`https://rhz.internet-box.ch:8449/download`) oder über das Online-Portfolio (`https://roberthoferzuerich-alt.github.io/portfolio/`).
- **Bedienung:** Optimiert für Touchscreens (Samsung Galaxy Tablet), Smartphones (Flutter-App & PWA) und Desktop-Browser – wahlweise im **Hell- oder Dunkelmodus**.
- **Künstliche Intelligenz:** Integrierte multimodale Bild- und Texterkennung sowie Nährwertanalyse über Google Gemini (`gemini-3-flash-preview`).

---

## 2. Erste Schritte, Installation & Familienkonten (PWA & Android-App)

Sie können Rezeptschatz entweder als **native Android-App (APK)** oder als **Progressive Web App (PWA)** im Browser nutzen.

### Installation der Android-App (Empfohlen für Smartphones)
1. Öffnen Sie auf Ihrem Android-Smartphone die Download-Seite:
   - Direkt über den Raspberry Pi: `https://rhz.internet-box.ch:8449/download`
   - Oder über das Portfolio: `https://roberthoferzuerich-alt.github.io/portfolio/`
2. Laden Sie die Datei **`RezeptSchatz.apk`** herunter und tippen Sie darauf.
3. Erlauben Sie beim allerersten Mal in den Android-Einstellungen die Option **„Aus dieser Quelle zulassen“** (unbekannte Apps installieren).
4. Tippen Sie auf **„Installieren“** – fertig!
5. **Nahtlose Updates:** Dank fester App-Signatur (`ch.hofer.rezeptschatz`) lassen sich künftige Versionen einfach über die bestehende App installieren – alle lokalen Daten und Einstellungen bleiben dabei erhalten.

### Installation als PWA auf dem Samsung / Android Tablet
Rezeptschatz lässt sich im Browser wie eine native App ohne Adressleiste installieren:
1. Öffnen Sie Google Chrome auf Ihrem Tablet.
2. Rufen Sie Ihre Adresse auf: `https://rhz.internet-box.ch:8449`.
3. Melden Sie sich mit Ihrem Benutzerkonto an.
4. Tippen Sie oben rechts im Browser auf das **3-Punkte-Menü** (⋮).
5. Wählen Sie **„App installieren“** oder **„Zum Startbildschirm hinzufügen“** und bestätigen Sie mit **„Installieren“**.

### Familienkonten, Anmeldung & Privatsphäre
Rezeptschatz unterstützt mehrere Benutzerkonten (z. B. Robert, Annemarie, Lucienne) mit sauberer Datentrennung:
- **Was sieht welches Familienmitglied?**
  - **Rezepte:** Jedes Mitglied sieht seine eigenen Rezepte sowie die geteilten Familienrezepte.
  - **Persönliche Bereiche:** Favoriten (⭐), Einkaufsliste, Menüplaner, Bewertungen und „Heute gekocht“-Zähler gehören jeweils zum angemeldeten Benutzerkonto.
- **Saubere Token-Trennung:** In der Flutter-App speichert jedes Benutzerkonto sein eigenes Login-Token. Beim Wechseln des Benutzers kommen sich die Konten nicht in die Quere.
- **Erster Datenbank-Sync:** Geben Sie beim ersten Synchronisieren Ihres Kontos einmalig Ihr Passwort ein. Danach synchronisiert die App automatisch.
- **Passwort ändern:** Tippen Sie oben rechts auf Ihren Namen und wählen Sie **„Passwort ändern“**. Nach Eingabe des aktuellen und des neuen Passworts wird Ihr Passwort **direkt auf dem Raspberry Pi Server** aktualisiert.

---

## 3. Navigation, Benutzeroberfläche & Dunkelmodus

Die Navigation ist übersichtlich aufgeteilt und passt sich automatisch an Smartphone, Tablet und Desktop an:

```
┌────────────────────────────────────────────────────────────────────────┐
│ [Logo] Rezeptschatz                           [🔄] [Robert Hofer >]    │
├────────────────────────────────────────────────────────────────────────┤
│ Rezepte >  |  Neues Rezept suchen >  |  Einkaufsliste  |  Menüplaner   │
│            |                         |                 |  Mehr >       │
└────────────────────────────────────────────────────────────────────────┘
```

- **Logo / Titel:** Führt immer zurück zur Rezeptübersicht.
- **Sync-Symbol (🔄):** Öffnet den Datenbank-Abgleich mit dem Raspberry Pi.
- **Benutzerkonto (oben rechts):** Zeigt den angemeldeten Benutzer und bietet:
  - **Benutzer wechseln** (Familienkonten)
  - **Passwort ändern** (live auf dem Server)
  - **🌙 Dunkelmodus (Dark Mode):** Schaltet die gesamte App zwischen hellem Design und augenschonendem dunklem Design um (Einstellung wird dauerhaft gespeichert).
  - **KI-Einstellungen & Abmeldung**
- **Rezepte > (Ausklappmenü):**
  - **Liste der Rezepte:** Ihre gesamte Rezeptsammlung mit Schnellfiltern und Suchfunktion.
  - **Rezepte meiner Freunde:** Geteilte Rezepte anderer Benutzer.
  - **Rezept erstellen:** Ein neues Rezept von Hand erfassen.
  - **🥑 Nährwerte ermitteln (KI):** URL oder ID eingeben, Nährwerte berechnen und Zutatenkategorien automatisch zuweisen.
  - **Importiere Rezepte:** Webseiten-Import oder COOKmate-Backup einlesen.
  - **Kategorien & Schlagwörter:** Verwaltung der Hauptzutaten und Tag-Filter.
- **Neues Rezept suchen >:**
  - **Im Rezeptschatz suchen:** Schnelle Volltextsuche in Ihren eigenen Rezepten, Zutaten und Notizen.
  - **Aus dem Internet (URL) & Webseiten:** Rezepte im Web suchen (z. B. auf Chefkoch, Betty Bossi, Swissmilk, Leckerschmecker) oder eine direkte Internet-Adresse eingeben und mit 1 Klick importieren.
  - **Lesezeichen:** Schneller Zugriff auf Ihre Lieblingsrezepte.
- **Einkaufsliste:** Ihre aktuellen Zutaten und Einkäufe mit Abteilungs-Sortierung und Checkboxen.
- **Menüplaner:** Wochenplaner für Mahlzeiten von Montag bis Sonntag.

---

## 4. Rezepte finden & kochen

### Suche, aufklappbare Filter & „Überrasch mich!“
Auf der Hauptseite (`/recipes`) finden Sie jedes Gericht in Sekundenschnelle:
- **Echtzeit-Suchfeld:** Tippen Sie beliebige Wörter ein (z. B. *„Hackfleisch“*, *„Risotto“*, *„Zitronen“*). Das System durchsucht Titel, Beschreibung und alle Zutaten live beim Tippen.
- **Auf- & zuklappbare Kategorien & Schlagwörter:**
  - Tippen Sie auf **„Kategorien“** oder **„Schlagwörter“**, um die Filterleiste bei Bedarf auf- oder zuzuklappen – so bleibt auf dem Smartphone viel Platz für die Rezeptkarten.
  - **Kompakte Spalten zum Wischen:** Kategorien erscheinen in übersichtlichen 8er-Spalten, Schlagwörter in 5er-Spalten. Sie können bequem nach links und rechts wischen (Touch, Maus oder Trackpad) oder die **`<` / `>`-Pfeiltasten** und den sichtbaren Scrollbalken nutzen.
  - **Rezeptanzahl auf einen Blick:** Neben jeder Kategorie und jedem Schlagwort steht direkt in Klammern, wie viele Rezepte dazugehören.
- **🎲 „Überrasch mich!“ (Zufallsrezept):** Sie wissen nicht, was Sie heute kochen sollen? Ein Tipp auf den **„Überrasch mich!“**-Button schlägt sofort ein zufälliges Rezept aus Ihrer Sammlung (oder der aktuellen Filterauswahl) vor. Mit **„Nächster Vorschlag“** würfeln Sie neu, mit **„Rezept öffnen“** geht es direkt los.
- **Favoriten-Filter (⭐):** Zeigt ausschliesslich Ihre Lieblingsrezepte an.
- **Sortierung:** Wechseln Sie zwischen *„Neueste zuerst“*, *„Titel (A–Z)“* oder *„Zubereitungszeit“*.

### Die Rezeptansicht & Küchen-Helfer
Tippen Sie auf eine Rezeptkarte, um die Kochansicht zu öffnen:
- **Grosses Rezeptbild:** Appetitliche Darstellung des fertigen Gerichts (auch offline dank lokalem Bildcache).
- **Zeiten:** Vorbereitungszeit, Kochzeit und Ruhezeit.
- **Nährwerte-Leiste pro Portion:**
  - Kalorien (kcal), Eiweiss (g), Fett (g) und Kohlenhydrate (g).
  - Über den Button **„Anpassen“** bzw. **„Nährwerte berechnen“** können fehlende Nährwerte per KI kalkuliert oder korrigiert werden.
- **☀️ Display wach halten (Wakelock):** Aktivieren Sie den Schalter **„Display wach halten“**, damit sich der Bildschirm Ihres Smartphones oder Tablets während des Kochens nicht automatisch ausschaltet.
- **Zutatenliste:** Mit interaktiven Checkboxen zum Abhaken während des Kochens.
- **Zubereitungsschritte:** Gut lesbare Nummerierung der Einzelschritte mit anklickbaren Zeitangaben.
- **Druckansicht & PDF-Export (🖨️):** Druckoptimierte Seite ohne störende Menüleisten.

### Vollbild Koch-Modus & integrierter Koch-Timer
Für entspanntes Kochen ohne ständiges Scrollen bietet die App zwei praktische Küchen-Werkzeuge:
- **👨‍🍳 Vollbild Koch-Modus:**
  - Tippen Sie in der Rezeptansicht auf **„Koch-Modus“**.
  - Jeder Zubereitungsschritt wird einzeln in **extra grosser, gut lesbarer Schrift** auf dem gesamten Bildschirm angezeigt.
  - Ein **Fortschrittsbalken** zeigt an, bei welchem Schritt Sie sind; mit **„Zurück“** und **„Weiter“** wechseln Sie mühelos zum nächsten Arbeitsschritt.
- **⏱️ Integrierter Koch-Timer:**
  - Zeitangaben in den Zubereitungsschritten (z. B. *„15 Minuten“*, *„20 Min.“*, *„1 Stunde“*) werden automatisch erkannt und als anklickbare Timer-Buttons angeboten.
  - Ein Tipp startet sofort einen **Live-Countdown**, der als übersichtliches Banner im oberen Bereich mitläuft (mit Pause/Reset).

### Dynamischer Portionsrechner, Bewerten & Teilen
- **Dynamischer Portionsrechner:** Mit `+` und `-` Portionen ändern – alle Mengenangaben rechnen sich in Echtzeit mathematisch exakt um!
- **⭐ Familien-Bewertung (1–5 Sterne):** Vergeben Sie direkt im Rezept 1 bis 5 Sterne, um Lieblingsgerichte zu markieren.
- **🍳 „Heute gekocht“-Zähler:** Ein Tipp auf **„Heute gekocht“** merkt sich das heutige Datum und zählt mit, wie oft Sie das Gericht bereits zubereitet haben.
- **📤 Rezept teilen:** Tippen Sie auf das **Teilen-Symbol**, um das komplette Rezept (Titel, Portionen, Zutaten und Zubereitungsschritte) sauber formatiert per WhatsApp, E-Mail oder SMS an Familie und Freunde zu senden.

---

## 5. Die Wege für neue Rezepte

Rezeptschatz bietet vier flexible Möglichkeiten, um neue Gerichte in Ihre Sammlung aufzunehmen:

---

### Weg 1: Rezept manuell erfassen & Foto hochladen
*Für eigene Familienrezepte und freie Kreationen.*

1. Wählen Sie im Menü **Rezepte > ➔ Rezept erstellen** (`/recipes/create`).
2. Füllen Sie die Grunddaten aus (Titel, Beschreibung, Portionen, Zeiten).
3. **📸 Rezeptbild (Kamera & Galerie):**
   - Tippen Sie im Rezept-Editor auf **„Kamera“**, um Ihr fertiges Gericht direkt abzufotografieren, oder auf **„Galerie“**, um ein bestehendes Foto auszuwählen.
   - Das Foto wird automatisch auf Ihren Raspberry Pi hochgeladen und im Offline-Bildcache gespeichert.
4. **Zutaten erfassen:** Zeilenweise Menge, Einheit und Zutat eingeben.
5. **Zubereitungsschritte:** Text eingeben und beliebig viele Schritte hinzufügen.
6. **Kategorien & Schlagwörter:** Häkchen bei passenden Kategorien setzen.
7. Auf **„Rezept speichern“** tippen – das Rezept wird lokal gespeichert und automatisch mit dem Server synchronisiert.

---

### Weg 2: Neues Rezept suchen / Im Rezeptschatz & Web suchen
*Die universelle Rezeptsuche nach dem bewährten COOKmate-Muster (`/recipes/search` & `/recipes/import-web`).*

Rezeptschatz unterstützt das universelle **Schema.org (JSON-LD)** Format und funktioniert mit hunderten Kochportalen weltweit, darunter:
- **Schweiz:** Betty Bossi, Swissmilk, Migusto, Fooby, GuteKüche.ch
- **Deutschland / International:** Chefkoch.de, **Leckerschmecker.de**, Lecker.de, Essen & Trinken

1. **Option A – Stichwortsuche:**
   - Suchbegriff eingeben (z. B. *„Tomaten-Clafoutis“*, *„Couscous-Pfanne“*).
   - Trefferliste durchsehen und bei einem Rezept auf **„📥 In Rezeptschatz importieren“** tippen.
   - Bild, Zutaten, Schritte und Nährwerte werden automatisch übernommen.

2. **Option B – Direkte Internet-Adresse (URL):**
   - Kopieren Sie einen beliebigen Rezept-Link aus dem Browser (z. B. von Leckerschmecker oder Betty Bossi).
   - Fügen Sie ihn in das URL-Feld ein und klicken Sie auf **„Rezept analysieren“**.
   - Die Daten werden sekundenschnell strukturiert ausgelesen.
   - Klicken Sie auf **„In Rezeptschatz speichern“** – fertig!

---

### Weg 3: 📷 Kochbuch-Scan (OCR & Kamera)
*Für Rezepte aus gedruckten Büchern, Zeitschriften oder handschriftlichen Notizen.*

1. Wählen Sie im Menü **Rezepte > ➔ Scann ein Rezept** (`/recipes/scan`).
2. **Kamera oder Galerie:** Fotografieren Sie die Rezeptseite direkt mit der Smartphone-Kamera (gut ausgeleuchtet) oder wählen Sie ein bestehendes Foto aus Ihrer Galerie aus.
3. Die Texterkennung (**Tesseract OCR** im Web bzw. optionale **Google Gemini Vision**-Analyse in der App) liest den Text ein.
4. Titel, Zutatenmengen und Zubereitungsschritte werden automatisch getrennt und strukturiert.
5. In der Vorschau kurz prüfen und auf **„Rezept speichern“** tippen.

---

### Weg 4: 🤖 Mit KI & Kühlschrank kochen (Foto-Scan)
*Wenn Sie vor dem geöffneten Kühlschrank stehen und Inspiration aus Resten brauchen.*

1. Wählen Sie im Menü **Rezepte > ➔ Mit KI & Kühlschrank kochen** (`/recipes/chatgpt`).
2. **Echte Kamera- & Galerie-Anbindung:** Fotografieren Sie das Innere Ihres Kühlschranks oder Vorratsschranks direkt mit der Kamera oder wählen Sie ein Foto aus der Galerie.
3. Kriterien wählen (Zeitaufwand, Portionen, Ernährungsweise wie Normal, Vegetarisch, Low-Carb).
4. Tippen Sie auf **„✨ Rezept aus Kühlschrankfoto zaubern“**.
5. **Google Gemini** erkennt alle sichtbaren Zutaten, kreiert ein massgeschneidertes Rezept und berechnet automatisch realistische Nährwerte pro Portion.
6. Mit einem Klick auf **„Rezept in Rezeptschatz speichern“** dauerhaft übernehmen.

---

## 6. 🥑 Nährwerte ermitteln & Kategorien zuweisen (KI-Rechner)

*Der intelligente Assistent zum automatischen Kalkulieren von Nährwerten und Ordnen von Rezepten (`/recipes/nutrition-calculator`).*

Haben Sie Rezepte ohne Nährwerte oder möchten Sie ein Gericht auf Kalorien und Makronährstoffe analysieren? Mit dem Nährwert-Rechner erledigen Sie das in wenigen Sekunden:

### Aufruf & Eingabe
1. Wählen Sie im Menü **Rezepte > ➔ Nährwerte ermitteln** (oder klicken Sie in einer Rezeptansicht auf **„Nährwerte berechnen / Anpassen“**).
2. Geben Sie die **Rezept-URL** ein (z. B. `https://rhz.internet-box.ch:8449/recipes/...`), eine UUID, oder wählen Sie einfach ein Rezept aus dem **Dropdown-Menü Ihrer Rezeptsammlung** aus.
3. Auch **externe Rezept-Links** (z. B. von Chefkoch oder Leckerschmecker) können direkt eingegeben werden.

### Automatische KI-Berechnung & Zutaten-Kategorien
1. Klicken Sie auf **„Nährwerte berechnen“**.
2. **Was im Hintergrund geschieht:**
   - **Google Gemini** analysiert alle Zutaten und Mengenangaben des Rezepts.
   - Präzise Nährwerte pro Portion werden berechnet:
     - **Kalorien (Energie in kcal)**
     - **Kohlenhydrate (in g)**
     - **Fett (in g)**
     - **Eiweiss / Protein (in g)**
   - **Automatische Kategoriezuordnung:** Sofern die Checkbox aktiviert ist, weist das System dem Rezept im Hintergrund automatisch passende Hauptkategorien zu (z. B. *Fleisch, Geflügel, Fisch, Teigwaren, Reis, Gemüse, Käse* etc.).

### Nährwerte überprüfen, anpassen & Commit
- Das Ergebnis wird in übersichtlichen Eingabefeldern und einer Live-Gesamttabelle (pro Portion & Gesamtrezept) dargestellt.
- **Freie Anpassung:** Sie können jeden Nährwertwert im Formular manuell überschreiben; die Gesamttabelle rechnet sich sofort in Echtzeit mit.
- **Commit:** Klicken Sie auf **„In Datenbank speichern (Commit)“**:
  - Die Nährwerte werden dauerhaft in der Datenbank beim Rezept gespeichert.
  - Die Synchronisations-Version wird erhöht (sodass auch die Flutter-App die neuen Werte erhält).
  - Sie werden sofort mit grünem Erfolgsbanner auf Ihre **Rezept-Hauptseite** weitergeleitet.
- **Abbrechen:** Ein Klick auf **„Abbrechen“** verwirft die Berechnung und führt Sie direkt zurück zur Hauptseite.

---

## 7. Einkaufsliste (inkl. Supermarkt-Abteilungen)

Die Einkaufsliste (`/shopping-list`) hilft beim organisierten Einkauf:

- **Zutaten übernehmen:** Aus jeder Rezeptansicht mit einem Klick auf *„Zur Einkaufsliste hinzufügen“* (in der gewünschten Portionsmenge!).
- **🛒 Nach Supermarkt-Abteilung gruppieren:** Tippen Sie auf den Filter-Chip **„Nach Abteilung“**, um alle Einkaufsartikel automatisch nach Supermarkt-Bereichen zu sortieren (z. B. *Obst & Gemüse*, *Milchprodukte & Eier*, *Fleisch & Fisch*, *Backwaren & Getreide*, *Vorrat & Gewürze*, *Sonstiges*). So laufen Sie im Laden nicht mehr kreuz und quer!
- **Eigene Artikel hinzufügen:** Schnelleingabe für spontane Einkäufe (z. B. *„Milch“*, *„Mineralwasser“*).
- **Abhaken im Laden:** Tippen Sie auf die Checkbox eines Artikels. Der Eintrag wird durchgestrichen und rückt nach unten.
- **Bereinigen:** *„Erledigte entfernen“* löscht alle abgehakten Artikel mit einem Klick.
- **Liste leeren:** Setzt die gesamte Liste nach dem Grosseinkauf zurück.

---

## 8. Menüplaner

Der Menüplaner (`/meal-planner`) strukturiert Ihre Kochwoche von Montag bis Sonntag – übersichtlich sowohl auf dem Tablet als auch in der kompakten Smartphone-Ansicht:

- **Wochennavigation:** Bequem zwischen der aktuellen, nächsten oder vergangenen Kalenderwoche blättern.
- **Gericht zuweisen:** Wählen Sie bei einem Wochentag einfach das gewünschte Rezept aus Ihrer Sammlung aus.
- **Gesamteinkauf planen:** Über *„Zutaten der Woche auf Einkaufsliste“* landen alle benötigten Lebensmittel der gesamten Woche mit einem Klick auf Ihrer Einkaufsliste.

---

## 9. Kategorien & Schlagwörter verwalten

### Kategorien (`/categories`)
Bringen eine klare Grundstruktur nach Hauptzutaten und Gängen:
- **Hauptzutaten:** Fleisch, Geflügel, Fisch, Teigwaren, Reis, Kartoffel, Gemüse, Pilz, Käse.
- **Mahlzeitenarten:** Suppe, Salat, Dessert, Backen.
- **1:1 Datenbank-Synchronisation:** Alle Kategorien auf dem Raspberry Pi werden exakt mit der Flutter-App synchronisiert, inklusive aktueller Rezeptanzahl pro Kategorie.
- **Individuelle Farben:** Jede Kategorie kann eine eigene Erkennungsfarbe tragen.
- **Automatische Erkennung:** Anhand der Zutaten werden Rezepte automatisch den passenden Kategorien zugewiesen.

### Schlagwörter / Tags (`/tags`)
Ergänzen die Kategorien um Eigenschaften wie Anlässe, Zubereitungsarten oder Saisons:
- **Beispiele:** `#Schnell (< 30 Min.)`, `#Gäste & Fest`, `#Einfach & Alltag`, `#Klassiker`, `#Sommer`, `#Winter & Deftig`, `#Low-Carb`, `#Vegetarisch`, `#Resteverwertung`, `#Apéro`, `#Backofen`, `#Schweizer Küche`.
- **Eigene Schlagwörter anlegen:** In der Tag-Verwaltung (`Rezepte > ➔ Schlagwörter`) oder direkt im Rezept-Editor.
- **Filter-Chips:** In der Rezeptübersicht genügt ein Tipp auf einen Tag-Chip, um z. B. alle `#Schnell`-Gerichte zu filtern.

---

## 10. 📱 Mobile Flutter-App: 2-Wege-Sync, Updates & Offline-Nutzung

Neben der Web-Applikation steht die native mobile **Rezeptschatz Flutter-App** für Android-Smartphones und Tablets bereit.

### App-Icon & feste App-Signatur
- Die App präsentiert sich mit einem modernen, randlosen App-Icon (goldenes Rezeptbuch in einer Holz-Schatztruhe auf harmonischem hellblauem Hintergrund).
- Unterstützt moderne **Android Adaptive Icons** (z. B. auf Samsung One UI), sodass das Symbol randlos und ohne störenden weissen Rahmen dargestellt wird.
- Die App ist mit einer festen Release-Signatur (`ch.hofer.rezeptschatz`) signiert – künftige Updates lassen sich direkt über die bestehende App installieren, ohne dass Ihre Daten verloren gehen.

### 2-Wege-Synchronisation & Auto-Sync beim Start
Rezeptschatz synchronisiert in **beide Richtungen** zwischen Ihrer Smartphone-App und der MariaDB-Datenbank auf Ihrem Raspberry Pi:
- **Automatischer Start-Sync:** Beim Öffnen der App gleicht Rezeptschatz neue und aktualisierte Rezepte im Hintergrund automatisch mit dem Server ab.
- **Manueller Sync:** Tippen Sie oben in der Navigationsleiste auf das **Sync-Symbol (🔄)** und bestätigen Sie **„Rezepte synchronisieren“**.
- **Änderungen in beide Richtungen:** Wenn Sie in der App ein neues Rezept erstellen, ein bestehendes Rezept bearbeiten, ein Foto hochladen oder ein Rezept löschen, wird die Änderung direkt auf den Raspberry Pi übertragen – und steht sofort auch auf dem Tablet und Laptop bereit.

### Automatisches Update-Banner
- Beim App-Start prüft Rezeptschatz automatisch, ob eine neuere App-Version verfügbar ist (`/api/v1/app-version`).
- Sobald ein Update bereitsteht, erscheint ganz oben in der Rezeptübersicht ein gut sichtbares **Update-Banner**. Mit einem Tipp laden Sie die neue `RezeptSchatz.apk` herunter und aktualisieren die App in Sekunden.

### Offline-Bildcache & Offline-Fähigkeit in der Küche
- Einmal synchronisiert, sind alle Rezepte, Zutaten, Zubereitungsschritte und Kategorien lokal auf dem Smartphone gespeichert.
- **Offline-Bildcache:** Auch die Rezeptfotos werden beim ersten Laden automatisch lokal zwischengespeichert.
- Sie können daher auch im Supermarkt ohne Empfang, im Keller oder in der Ferienwohnung **vollständig offline** durch Ihre gesamte Rezeptsammlung inklusive Bildern blättern.

---

## 11. Administration & Server-Befehle (Raspberry Pi)

Für Wartungsarbeiten auf Ihrem Raspberry Pi (`pironman:/var/www/rezeptschatz`) stehen Ihnen folgende Konsolenbefehle zur Verfügung:

### Software-Aktualisierung (Git Pull)
Um die neuesten Funktionen, die aktuelle `RezeptSchatz.apk` (`public/downloads/RezeptSchatz.apk`) und Fehlerbehebungen auf den Server zu laden:
```bash
cd /var/www/rezeptschatz
sudo git reset --hard origin/main
sudo git pull
php artisan optimize:clear
sudo systemctl restart php*-fpm
```

### Wichtige API-Endpunkte für die Flutter-App
- `GET /api/v1/app-version`: Meldet die aktuelle App-Version und den Download-Link für das In-App Update-Banner.
- `POST /api/v1/auth/password`: Ermöglicht angemeldeten Benutzern das Ändern ihres Passworts direkt aus der App.
- `GET / POST / PUT / DELETE /api/v1/recipes`: 2-Wege-Synchronisation aller Rezepte.
- `POST /api/v1/recipes/{id}/image`: Direkter Foto-Upload (Kamera/Galerie) aus dem App-Rezept-Editor.
- `GET /api/v1/categories`: Liefert die Kategorien 1:1 aus der MariaDB-Datenbank.

### Neuer Nährwert-Konsolenbefehl (`get:nutritional-val`)
Ermittelt, berechnet und speichert Nährwerte für jedes Rezept direkt im Terminal:
```bash
# Nährwerte anhand einer URL oder ID analysieren und als formatierte Tabelle anzeigen:
php artisan get:nutritional-val "https://rhz.internet-box.ch:8449/recipes/b7d9e63b-06dd-4855-a981-b8f150220482"

# Nährwerte berechnen und direkt in der Datenbank beim Rezept speichern:
php artisan get:nutritional-val "https://rhz.internet-box.ch:8449/recipes/b7d9e63b-06dd-4855-a981-b8f150220482" --save

# Neuberechnung für ein Rezept nach Titel erzwingen:
php artisan recipe:nutritional-val "Tomaten-Clafoutis" --recalculate --save
```

### Automatische Kategorienerkennung über alle Rezepte laufen lassen
Analysiert alle Zutaten in der Datenbank und ordnet Fleisch, Geflügel, Gemüse, Teigwaren etc. zu:
```bash
php artisan recipes:assign-ingredient-categories
```

### Dateirechte & Berechtigungen (`www-data`)
Sollte das Speichern im Webbrowser hängen bleiben, fehlen dem Webserver oft Schreibrechte auf die Cache- und Logverzeichnisse. Führen Sie in diesem Fall einmal Folgendes aus:
```bash
sudo chown -R www-data:www-data /var/www/rezeptschatz/storage /var/www/rezeptschatz/bootstrap/cache
sudo chmod -R 775 /var/www/rezeptschatz/storage /var/www/rezeptschatz/bootstrap/cache
```

### KI-Verbindung und Modelle testen
Prüft die Erreichbarkeit von Google Gemini und zeigt alle freigeschalteten Modelle:
```bash
php artisan ai:test
```

### Caches leeren & Wartung
```bash
php artisan optimize:clear
```

---

## Zusammenfassung & Tipps für die Küche

1. **Koch-Modus & Display wach halten:** Öffnen Sie in der Küche den **👨‍🍳 Koch-Modus** und aktivieren Sie **☀️ Display wach halten** – so bleibt der Bildschirm an und jeder Schritt ist auch aus einem Meter Entfernung perfekt lesbar.
2. **Integrierte Timer nutzen:** Tippen Sie bei Garzeiten im Text direkt auf die Zeitangabe (z. B. *„20 Min.“*), statt extra eine separate Timer-App zu öffnen.
3. **Keine Idee für heute Abend?** Ein Tipp auf **🎲 „Überrasch mich!“** in der Rezeptübersicht liefert sofort einen spontanen Vorschlag aus der Familiensammlung.
4. **Schneller einkaufen:** Aktivieren Sie auf der Einkaufsliste den Filter **„Nach Abteilung“**, damit Obst, Milchprodukte und Vorräte sauber gruppiert sind.
5. **Portionen umrechnen:** Vor dem Kochen kurz auf `+` oder `-` tippen, um Fleisch- und Flüssigkeitsmengen exakt an die Gästezahl anzupassen.
6. **Eigenes Foto festhalten:** Hat ein Gericht besonders gut ausgesehen? Direkt im Rezept-Editor mit der Kamera fotografieren – das Bild landet automatisch in Ihrer Sammlung und im Offline-Cache.

*Viel Freude beim Kochen und Geniessen mit Ihrem persönlichen Rezeptschatz!* 🍳🥗🥖
