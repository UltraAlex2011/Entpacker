# Entpacker

Archive entpacken im Terminal-Stil: zip und tar selbst (Python-Standardbibliothek), rar, 7z, iso,
cab … über `bsdtar`. Pfade, die aus dem Ziel herausführen (`../`, absolut), werden abgelehnt.
Standardprogramm für Archive (`einrichten.sh` trägt `entpacker.desktop` und die Dateitypen ein).

- **Ohne Archiv:** die neuesten Archive aus `~/Downloads` zur Auswahl (j/k/↑↓, Enter) oder eins
  hineinziehen.
- **Mit Archiv:** Inhalt als Baum, Zielordner (editierbar), Enter entpackt mit Fortschritt, `o` öffnet
  den Ordner, `m` legt Musik direkt in Stopify ab (`~/.config/stopify/musik/<name>`), Esc/q schließt.

## Aufbau
- `Inhalt.qml` – Ansicht (Vertrag: [[Vertrag]]), `TermBox.qml` – Rahmen mit Titel in der Kante
- `entpacker.py` – `liste`, `entpacken`, `suchen`; gestartet über `py`
- `start.sh <archiv>` – Doppelklick: in der A-Shell erscheint er in der Notch, sonst eigenes Fenster

## Entscheidungen
- 13.10.2026 aus der A-Shell herausgelöst (vorher `quickshell/entpacker`, eigene Instanz je Archiv).
  Eingebettet gibt es eine Ansicht; ein neues Archiv ersetzt das alte.
- Rahmen mit echter Lücke für Titel und Zusatz statt eines Flickens in Hintergrundfarbe – sonst
  läge auf Glas ein dunkler Kasten in der Kante.
- Fehlerfarbe aus der Palette (`m.error`), keine feste Farbe mehr.

## Prüfen
Wie beim [[Rezeptbuch]]: `Fenster.qml` als Background-Layer auf DP-2 rendern, mit Test-Archiv als
`argument`. Fallstrick: `onArchiveChanged` läuft vor den abgeleiteten Bindungen – `load()` rechnet
den Zielordner deshalb direkt aus dem Pfad (`stamm`, `ordnerVon`).
