# Release Notes – Rezeptschatz

## v1.2.4 (2026-12-05) – Heimnetz-Fallback & automatisches Fehler-Reporting

- **Neu:** Automatisches Fehler-Reporting per E-Mail (`ErrorReporterService`) für unbehandelte App-Fehler, Datenbank-Sync- und Druckfehler – mit 30-Minuten-Spam-Schutz und Offline-Warteschlange.
- **Verbessert:** Automatischer Heimnetz-Fallback auf `https://192.168.1.119:8449`, wenn die externe Portweiterleitung `8449` der Internet-Box kurzzeitig fehlt.
- **Behoben:** Rohe HTML-404-Fehlerseiten (z. B. vom NAS auf Port 443) werden durch klare, verständliche Hinweise ersetzt.

## v1.2.3 (2026-12-02) – Echtes natives Drucken & stabile Passwort-/Bilder-Speicherung

- **Neu:** Echtes natives Drucken (A4-Rezeptseite mit skalierten Portionen direkt über den Android-/System-Druckdialog) sowie **„PDF teilen“** in der Rezeptansicht.
- **Behoben:** API-Token wird bei unveränderten Zugangsdaten und kurzen Netzwerkaussetzern nicht mehr verworfen – geschützte Rezeptbilder bleiben stabil sichtbar.
- **Behoben:** Passwörter bleiben pro Familienmitglied gespeichert, werden atomar geschrieben und können beim App-Start nicht mehr überschrieben werden.

## v1.2.2 (2026-12-02) – Erweiterungen & Fehler direkt melden

- **Neu:** Dialog **„Erweiterung / Fehler melden“** im Benutzermenü und unter **„Mehr >“** mit direktem Hintergrund-Versand über den Server (`/api/v1/feedback`) – funktioniert auch ohne installierte E-Mail-App.
- **Neu:** Zusätzliche Aktionen für E-Mail-App, GitHub Issue, Teilen und Kopieren.
- **Behoben:** Rechtsseitiger Overflow im Bereichs-Dropdown behoben sowie Android-11+-`<queries>` für `mailto` und `https` ergänzt.

## v1.2.1 (2026-12-02) – Server-Anmeldung & bereinigter Datenbank-Dialog

- **Neu:** Eigener Material-3-Screen **„Server-Anmeldung“** (`/server-login`) mit **Server-URL**, **Benutzer (E-Mail)**, **Passwort**, Validierung und Sitzungs-Abmeldung.
- **Verbessert:** Dialog **„Rezepte aus Datenbank aktualisieren“** von der Laragon-Lokal-Dev-Auswahl bereinigt.
- **Verbessert:** Benutzermenü aufgeräumt; „Abmelden“ leert die Sitzung und öffnet direkt die Server-Anmeldung.

## v1.2.0 (2026-12-01) – Release-Screen, Release-Prüfung & Datenbank-Sync

- **Neu:** Einheitlicher Material-3-Release-Screen (`Releases & Neuerungen`) im Hauptmenü mit direkter Web-Route (`#/releases` und `?view=releases`).
- **Neu:** Automatische Release-Prüfung (`tool/check_release.dart`) sowie GitHub Actions Workflows für Android-APK-Releases und Web-Deployment.
- **Verbessert:** Einklappbare Kategorien mit Rezeptzählern, Schlagwort-Zähler sowie lokale Persistenz synchronisierter Rezepte.
- **Behoben:** Optimierte Darstellung des Menüplaners auf kompakten Smartphones ohne Überlauf.

## v1.1.0 (2026-11-20) – KI-Kühlschrank, Kochbuch-Scan & Enkel-Modus

- **Neu:** KI-Kühlschrank-Rezeptgenerator (Google Gemini) mit Zutaten-Chips und automatischer Kategorisierung.
- **Neu:** Kochbuch-Scan (OCR) zur Erkennung von Titel, Mengen/Einheiten und Zubereitungsschritten.
- **Neu:** Enkel-Modus (Grossschrift) und umschaltbarer Hell-/Dunkelmodus.
- **Verbessert:** Multi-Token-Suche mit Umlaut-Toleranz und Web-Import.

## v1.0.0 (2026-11-04) – Erste Version von Rezeptschatz

- **Neu:** Rezeptübersicht mit Volltextsuche, Filtern, Favoriten und dynamischem Portionsrechner.
- **Neu:** Einkaufsliste und Wochen-Menüplaner mit 1-Klick-Übernahme.
- **Neu:** Live-Datenbankabgleich (Raspberry Pi 5 / Laragon), COOKmate-Import und integrierte Benutzeranleitung.
