---
name: release
description: LifeVault veröffentlichen – Stand holen, Versionsnummer nach Größe des Updates erhöhen, Cache-Version im Service Worker hochzählen, Syntax und Datenformat prüfen, nach Tokens suchen, auf main pushen (GitHub Pages).
disable-model-invocation: true
argument-hint: "[kurz, was sich geändert hat]"
allowed-tools: Bash(git status *) Bash(git fetch *) Bash(git pull *) Bash(git diff *) Bash(git rev-list *) Bash(git log *) Bash(git rev-parse *) Bash(git add *) Bash(git grep *) Bash(git commit *) Bash(git push origin main) Bash(node .claude/hooks/check-syntax.js *)
---

# LifeVault veröffentlichen

Veröffentliche den aktuellen Stand von LifeVault. Beschreibung der Änderung (kann leer sein): $ARGUMENTS

Arbeite die Schritte der Reihe nach ab. Wenn ein Schritt scheitert: **abbrechen**, Benny kurz auf Deutsch sagen, was los ist, und nicht pushen. Niemals `git push --force`, keine Branches wechseln, nichts löschen.

## 1. Stand holen

Benny ändert LifeVault auch im Chat und vom Handy aus. Deshalb zuerst den Stand von GitHub holen:

1. `git status --short` und `git fetch origin main`. Ist der Klon flach (`git rev-parse --is-shallow-repository` gibt `true`), zuerst `git fetch --unshallow origin` – sonst fehlt die ältere Geschichte für die Versionsnummer.
2. `git rev-list --left-right --count HEAD...origin/main` – steht rechts eine Zahl größer 0, gibt es auf GitHub neuere Commits: `git pull --rebase --autostash origin main`. Bei einem Konflikt abbrechen und Benny die betroffenen Stellen zeigen.
3. Was wird veröffentlicht? `git diff --stat origin/main` plus neue Dateien aus `git status --short`. Ist beides leer: „Nichts zu veröffentlichen“ melden und aufhören.

## 2. Nur erlaubte Dateien (das Repo ist öffentlich)

Hochgeladen werden dürfen nur:

- App: `index.html`, `sw.js`, `manifest.webmanifest`, `icon-*.png`, `icon.svg`, `icon-maskable.svg`, `kalender-bild.webp`
- Push-Dienst: `dienst/erinnerungen.mjs` und `.github/workflows/erinnerungen.yml` (läuft hier als GitHub Action, liest das Daten-Repo über die API; enthält keine Daten oder Schlüssel – der Schlüssel liegt als Secret `DATEN_TOKEN` bei GitHub)
- PC-Helfer: `windows/LifeVault-Helfer-einrichten.bat` (von Benny am 12.12.2026 freigegeben; ohne persönliche Pfade, IP oder Passwörter – vor dem Hochladen prüfen)
- Projekt: `CLAUDE.md`, `.gitignore`, `.mcp.json`, alles unter `.claude/` außer `.claude/settings.local.json`

Liegt etwas anderes geändert oder neu im Ordner (z. B. `lifevault-daten-….json`-Sicherungen, Screenshots, `.playwright-mcp/`, Testdaten): **nicht** hinzufügen, Benny fragen. Sicherungen und Testdaten enthalten echte Einträge und gehören nie ins Repo.

## 3. Versionsnummer festlegen

Die Version steht in `index.html` in der Zeile `const APP_VERSION = 'X.Y.Z';` und erscheint unten in den Optionen („LifeVault X.Y.Z“). Alle bisherigen Versionen stehen in der Tabelle unten. (Git-Tags gehen nicht: Das Hochladen von Tags wird in diesen Sitzungen abgelehnt.)

1. **Ausgangspunkt:** letzte Zeile der Tabelle unten und `APP_VERSION` in `index.html` – die **höhere** der beiden Nummern gilt. (Lädt Benny eine `index.html` aus einem anderen Chat hoch, kann dort eine ältere Nummer stehen; die Version darf nie zurückgehen.)
2. **Was ist seit der letzten Version neu?** Den letzten Release-Commit finden: `git log -1 --format=%h --grep='^Release [0-9]'`. Dann `git log --oneline <commit>..HEAD` und `git diff --stat <commit>` plus die Änderungen, die jetzt hochgeladen werden. Alles, was seitdem dazukam (auch Uploads, die Benny selbst gemacht hat), gehört in diese Version.
3. **Stufe selbst entscheiden** – maßgeblich ist, was Benny in der App merkt, nicht wie viel Code sich geändert hat:
   - **Groß** (erste Zahl +1, Rest 0, z. B. 2.4.1 → 3.0.0): Die App sieht grundlegend anders aus oder arbeitet anders – komplette Neugestaltung, neuer großer Bereich, Umbau von Datenformat oder Sync, oder etwas, das eine Neueinrichtung auf den Geräten braucht.
   - **Mittel** (zweite Zahl +1, letzte 0, z. B. 2.4.1 → 2.5.0): neue Funktion, oder eine Ansicht/ein Ablauf wurde spürbar überarbeitet, oder mehrere kleinere Verbesserungen zusammen, die man deutlich merkt.
   - **Klein** (letzte Zahl +1, z. B. 2.4.1 → 2.4.2): Fehler behoben, kleine Anpassung an Text, Farbe, Abstand oder Verhalten, technische Korrektur ohne neue Funktion.
   - **Keine neue Nummer:** Es ändert sich nichts an der App oder am Push-Dienst, nur an Werkzeugen und Notizen (`CLAUDE.md`, `.claude/`, `.gitignore`, `.mcp.json`). Dann `APP_VERSION` und Tabelle nicht anfassen.
   - Mehrere Änderungen in einem Upload: die größte entscheidet. Im Zweifel die kleinere Stufe. Nie Nummern überspringen.
4. **Eintragen:** `APP_VERSION` in `index.html` auf die neue Nummer setzen und eine neue Zeile unten in die Tabelle schreiben (Version, Datum, Stufe, was neu ist). Die Begründung für die Stufe kommt in die Abschlussmeldung.

Bisherige Versionen zur Orientierung:

| Version | Datum | Stufe | Inhalt |
|---|---|---|---|
| 1.0.0 | 23.09.2026 | – | erster Upload: Schule und Alltag, Unterlagen, Aufgaben, Kalender, Sync |
| 1.0.1 | 23.09.2026 | klein | mehr Erinnerungs-Abstände, Lernfeld/Kategorie direkt im Dialog anlegen |
| 2.0.0 | 24.09.2026 | groß | neue Startseite, neuer Bereich Notizen, Inhalte zusammengefasst, Schule/Alltag-Filter, Feiertage nach Bundesland, Turnus-Tage einzeln änderbar |
| 2.1.0 | 24.09.2026 | mittel | Wochenleiste und Aufgaben-Abschnitt auf der Startseite |
| 2.2.0 | 25.09.2026 | mittel | Wischen zwischen Kategorien, zugeordnete Notizen im Lernfeld |
| 2.3.0 | 16.11.2026 | mittel | Noten, Texterkennung (OCR), Übersicht im Lernfeld |
| 2.3.1 | 16.11.2026 | klein | Feiertage: nur echte freie Tage je Bundesland |
| 3.0.0 | 17.11.2026 | groß | neues Layout „Werkstatt“, Rot als Hausfarbe, neuer Hintergrund, „Optionen“, Tresor-Symbol |
| 3.1.0 | 17.11.2026 | mittel | Kalender übersichtlicher, kein Wischen zwischen Kategorien, Plus-Taster am PC, dunkle Android-Leiste |
| 3.1.1 | 17.11.2026 | klein | Symbol-Adressen mit Versionsangabe, damit Android das neue Symbol übernimmt |
| 3.2.0 | 17.11.2026 | mittel | Push-Erinnerungen auch bei geschlossener App, Versionsnummer wird gepflegt |
| 3.3.0 | 17.11.2026 | mittel | Leisten mit Zahlenrad, Leiterbahnen und Lichtspalt, eigener Startbildschirm in der installierten App |
| 3.4.0 | 18.11.2026 | mittel | Bergsee-Bild als Hintergrund der Kalenderfläche (Dunkelmodus) |
| 3.4.1 | 18.11.2026 | klein | Schrift im Kalender mit Bild besser lesbar |
| 3.4.2 | 18.11.2026 | klein | Kalenderbild nur noch hinter dem Kalender, Legende auf normaler Fläche |
| 3.5.0 | 18.11.2026 | mittel | Zeugnisnote je Lernfeld (hervorgehoben), Lernfeld-Durchschnitt nur aus normalen Noten, Schuljahres-Durchschnitt aus Zeugnisnoten (klein unter den Lernfeldern) |
| 3.6.0 | 18.11.2026 | mittel | Teilen in LifeVault (Fotos/Dateien/Text aus anderen Apps), wiederkehrende Aufgaben, Papierkorb (30 Tage, Zurückholen samt Unterelementen), Sicherung mit Fotos als ZIP |
| 3.6.1 | 19.11.2026 | klein | neues Kalender-Hintergrundbild (Gaming-Garage mit Mustang statt Bergsee) |
| 3.6.2 | 21.11.2026 | klein | Kalender passt auch bei großer Systemschrift (Tage nicht mehr über Rand und Legende), Zeugnis-Durchschnitt im Schuljahr-Kasten |
| 3.7.0 | 29.11.2026 | mittel | neuer Bereich Filament (Spulen, Druck eintragen, G-Code lesen, Wiegen, Nachkauf-Aufgabe), Suche als Lupe oben |
| 3.8.0 | 04.12.2026 | mittel | „Werkstatt“ statt „Filament“: Reiter Filament, Bauteile (Regal-Layout mit nummerierten Schubladen, Suche mit Schublade, Bestand für Claude) und 3D-Druck (Stick-Ordner einlesen, Vorschaubilder, Status, Dateien, Fotos) |
| 3.9.0 | 12.12.2026 | mittel | 3D-Druck als Bibliothek am PC: Unterkategorien, Projektordner, gleiche Namen = ein Projekt (3MF + G-Code + Anleitung), „Noch einsortieren“ (_Eingang), Ender-Schild für G-Codes, alte Einträge aufgeräumt; am Windows-PC „Ordner öffnen“, „Im Slicer öffnen“, „Am Ender drucken“ über den PC-Helfer, „Für Claude zum Slicen“ |
| 3.10.0 | 12.12.2026 | mittel | Erinnerungen pünktlich: Dienst läuft im öffentlichen Repo, cron-job.org alle 5 Minuten; Filament: leere Spule je Marke ändern („Leere Spulen“, Haken für alle Spulen der Marke), Warnen ab 100 g |
| 3.11.0 | 12.12.2026 | mittel | Leere Spulen: mehrere Leergewichte je Marke (z. B. Pappe/Plastik) zum Auswählen bei angebrochenen Rollen, nichts wird mehr auf andere Spulen übertragen; neue Rollen werden gewogen |
| 3.12.0 | 12.12.2026 | mittel | Filament: Rollen auf Lager je Spule (−/+, mit Rolle auf Lager nie „fast leer“, Nachkauf erst bei 0, „Neue Rolle“ nimmt eine vom Lager); neue ungewogene Rollen als „Noch wiegen“ markiert, erstes Wiegen rechnet das Leergewicht aus |
| 3.13.0 | 15.12.2026 | mittel | Filament: Ort je Spule (Kubschütz/Dresden) mit Umschalter; Sorte = Name + Material – mit Ersatz am selben Ort kein „fast leer“, eine Nachkauf-Aufgabe je Sorte und Ort; „Am Ender drucken“ öffnet „Druck eintragen“ vorausgefüllt, Hinweis bis eingetragen |

Ohne eigene Nummer: der zweite Upload am 24.09. (dieselben Dateien noch einmal) und die Claude-Code-Einrichtung am 16.11. (an der App hat sich nichts geändert). Neue Versionen hier unten in der Tabelle ergänzen.

## 4. Cache-Version hochzählen

Nur wenn sich App-Dateien geändert haben (`index.html`, `sw.js`, `manifest.webmanifest`, Icons):

- In `sw.js` die Zeile `const CACHE = 'schulvault-vN';` auf N + 1 setzen (z. B. `schulvault-v2` → `schulvault-v3`).
- Der Name `schulvault` bleibt, nur die Zahl ändert sich. Die Cache-Nummer ist unabhängig von der Versionsnummer.
- Kam eine neue App-Datei dazu (z. B. ein Icon), sie auch in `ASSETS` in `sw.js` eintragen.

Warum: Erst eine geänderte `sw.js` bringt Handy und Laptop dazu, den neuen Service Worker zu installieren und den alten Cache zu löschen.

## 5. Syntax prüfen

```
node .claude/hooks/check-syntax.js index.html sw.js manifest.webmanifest dienst/erinnerungen.mjs
```

Alle Zeilen müssen mit ✓ beginnen. Bei ✗: Fehler beheben und diesen Schritt wiederholen.

## 6. Datenformat prüfen

Wenn `git diff origin/main -- index.html` mehr als die Versionszeile ändert: den Subagenten **datenformat-pruefer** starten und ihm sagen, dass die Vergleichsbasis `origin/main` ist.

- Urteil **Blockiert**: abbrechen, Befunde zeigen, Benny fragen.
- Urteil **Hinweise**: Befunde kurz zeigen und weitermachen, außer ein Hinweis betrifft vorhandene Daten auf Handy, Laptop oder im Daten-Repo – dann fragen.
- Urteil **OK**: weiter.

## 7. Nach Tokens suchen

1. Die erlaubten Dateien einzeln mit `git add <datei>` vormerken (nicht `git add -A`).
2. `git diff --cached --name-only` – nur Dateien aus Schritt 2?
3. Suche in allem, was hochgeladen würde:
   ```
   git grep --cached -nE 'github_pat_[A-Za-z0-9_]{40,}|gh[pousr]_[A-Za-z0-9]{30,}'
   ```
   Findet der Befehl nichts (Exit-Code 1), ist alles gut. Findet er etwas: sofort abbrechen, die Fundstelle nennen (den Token selbst nicht ausgeben), `git restore --staged <datei>` und Benny Bescheid geben.

## 8. Commit und Push

1. Commit-Nachricht auf Deutsch, beginnend mit „Release X.Y.Z: “ und dann die Beschreibung von oben, sonst eine kurze Zusammenfassung aus dem Diff. Bei neuer Cache-Version am Ende z. B. „(Cache schulvault-v3)“ anhängen. Ohne neue Versionsnummer (Schritt 3): „Release: …“.
2. `git commit -m "…"`, dann `git push origin main`.
3. Wird der Push abgelehnt, weil inzwischen jemand anderes gepusht hat: `git pull --rebase origin main`, Schritt 5 wiederholen, erneut pushen.

## 9. Abschluss

Kurz melden:

- neue Version (z. B. „Version 2.3.0 – mittleres Update, weil …“) bzw. „keine neue Versionsnummer, nur Werkzeuge“
- Commit (Kurz-Hash) und die neue Cache-Version
- welche Dateien hochgeladen wurden
- „In ca. einer Minute ist die neue Version unter https://benschgo.github.io/LifeVault/ online. Auf dem Handy die App einmal ganz schließen und neu öffnen.“
