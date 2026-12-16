# Entpacker

Extracts archives in terminal style: zip and tar on its own (Python standard library), rar, 7z, iso,
cab … via `bsdtar`. Paths that lead out of the target (`../`, absolute) are rejected.
Default program for archives (`einrichten.sh` registers `entpacker.desktop` and the file types).

- **Without an archive:** the newest archives from `~/Downloads` to pick from (j/k/↑↓, Enter), or drag
  one in.
- **With an archive:** contents as a tree, target folder (editable), Enter extracts with progress, `o` opens
  the folder, `m` puts music straight into Stopify (`~/.config/stopify/musik/<name>`), Esc/q closes.

## Structure
- `Inhalt.qml` – the view (contract: [[Vertrag]]), `TermBox.qml` – frame with the title in its edge
- `entpacker.py` – `liste`, `entpacken`, `suchen`; started via `py`
- `start.sh <archive>` – double click: in the A-Shell it appears in the notch, otherwise in its own window

## Decisions
- 13.10.2026 split out of the A-Shell (previously `quickshell/entpacker`, one instance per archive).
  Embedded there is one view; a new archive replaces the old one.
- Frame with a real gap for title and extra text instead of a patch in the background color – otherwise
  a dark box would sit in the edge on glass.
- Error color from the palette (`m.error`), no fixed color anymore.

## Testing
Like the [[Rezeptbuch]]: render `Fenster.qml` as a background layer on DP-2, with a test archive as
`argument`. Pitfall: `onArchiveChanged` runs before the derived bindings – so `load()` computes
the target folder directly from the path (`stamm`, `ordnerVon`).
