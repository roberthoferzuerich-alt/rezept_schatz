# 📖 Rezeptschatz – Flutter Applikation

Komplette Flutter-Applikation (Tablet, Smartphone, Desktop & PWA) nach den Vorgaben aus [Rezept-Schatz-BENUTZERANLEITUNG.md](Documentation/Rezept-Schatz-BENUTZERANLEITUNG.md).

## Enthaltene Module & Funktionen

1. **Zweizeilige Tablet-Navigation & Benutzerkonto (`Robert Hofer`)**
   - Zeile 1: Grünes Rezeptschatz-Logo, Server-Status (`https://rhz.internet-box.ch:8449` / `http://Rezeptschatz.test:8081`), Schnellzugriff `+ Neues Rezept` und Benutzermenü (`Robert Hofer >`) inkl. PWA-Installationsanleitung, Passwortänderung und Server-Wechsel.
   - Zeile 2: `Rezepte >` | `Neues Rezept suchen >` | `Einkaufsliste` | `Menüplaner` | `Mehr >` (`📷 Rezept scannen`, `🤖 Mit KI & Kühlschrank kochen`, `COOKmate-Import`, `Kategorien & Schlagwörter verwalten`, `Raspberry Pi Administration`).
2. **Rezepte finden, synchronisieren & kochen (`/recipes`)**
   - **Live-Datenbankabgleich:** Synchronisation aller Rezepte und Kategorien direkt aus der MySQL-Datenbank Ihres Raspberry Pi 5 Servers (`https://rhz.internet-box.ch:8449`) oder Laragon (`http://Rezeptschatz.test:8081`).
   - **Pull-to-Refresh:** Auf Android-Handys, Samsung-Tablets und Apple-Geräten einfach die Liste nach unten ziehen zum blitzschnellen Aktualisieren.
   - **Aktualisieren-Buttons:** Direkter Button `🔄 Datenbank aktualisieren` in der Übersicht, `Aus DB aktualisieren` in der Rezeptansicht sowie im Kopfbereich.
   - Echtzeit-Volltextsuche über Titel, Beschreibung, Zutaten und Notizen.
   - Farbige Kategorie-Filter (Hauptzutaten & Mahlzeitenarten), Schlagwörter-Chips (`#Schnell (< 30 Min.)`, `#Schweizer Küche`, `#Gäste & Fest`, etc.), Favoriten-Filter (`⭐`) und Sortierung (`Neueste zuerst`, `Titel (A–Z)`, `Zubereitungszeit`).
   - Detailansicht mit **dynamischem Portionsrechner (`+` / `-`)**, interaktiven Zutaten-Checkboxen beim Kochen, 1-Klick-Übernahme auf die Einkaufsliste, nummerierten Zubereitungsschritten sowie **Druckansicht & PDF-Export (`🖨️ Drucken`)**.
3. **Die 4 Wege für neue Rezepte**
   - **Weg 1 – Manuell erfassen (`/recipes/edit`):** Grunddaten, Zeiten, Nährwerte pro Portion (`kcal`, Kohlenhydrate, Fett, Eiweiss), zeilenweise Zutaten mit Pfeil-Sortierung (`↑`/`↓`), Zubereitungsschritte, automatische Kategorienerkennung und `#Tags`.
   - **Weg 2 – Neues Rezept suchen & Web-Import (`/recipes/search`):** Im COOKmate-Design mit grünem Weltkugel-Symbol, Sprach- und Portal-Auswahl (Eigener Rezeptschatz, Chefkoch.de, Betty Bossi, Swissmilk, Migusto, Fooby, GuteKüche.ch), lachsfarbenem `Suchen`-Button, direktem URL-Import (`Schema.org / JSON-LD`) und Lesezeichen.
   - **Weg 3 – 📷 Kochbuch-Scan (OCR) (`/recipes/scan`):** Kamera-/Bild-Scan & Kochbuch-Vorlagen mit lokalem Tesseract-OCR-Textparser (trennt Titel, Mengen/Einheiten und Zubereitungsschritte automatisch) und editierbarer Vorschau.
   - **Weg 4 – 🤖 Mit KI & Kühlschrank kochen (`/recipes/chatgpt`):** Kühlschrank-Scan mit grünen Zutaten-Chips, Kriterienauswahl (Maximale Zeit, Portionen, Ernährungsweise, Zusatzwünsche) und Zauber-Button `✨ Rezept aus Kühlschrankfoto zaubern` (`gemini-3-flash-preview`).
4. **Einkaufsliste (`/shopping-list`) & Menüplaner (`/meal-planner`)**
   - Schnelleingabe eigener Artikel, Abhaken im Laden (erledigte Einträge werden durchgestrichen und rücken automatisch nach unten), `Erledigte entfernen` & `Liste leeren`.
   - Wochenplaner von Montag bis Sonntag mit Kalenderwochen-Navigation und 1-Klick-Button `Zutaten der Woche auf Einkaufsliste`.
5. **Kategorien (`/categories`), Schlagwörter (`/tags`) & Raspberry Pi Administration**
   - Verwaltung von Hauptzutaten und Mahlzeitenarten mit individuellen Farben und Schlüsselwörtern für die automatische Zutaten-Kategorisierung.
   - Integrierte Raspberry Pi (`pironman`) Administrations-Konsole für Artisan-Wartungsbefehle (`php artisan ai:test`, `php artisan recipe:set-nutrition`, `php artisan recipes:assign-ingredient-categories`, `php artisan optimize:clear`) sowie COOKmate XML/JSON-Backup-Import & -Export.
