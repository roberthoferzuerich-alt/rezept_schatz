# Release Notes – Rezeptschatz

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
