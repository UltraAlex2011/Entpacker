#!/bin/sh
# Entpacker als Standardprogramm fuer Archive eintragen (Doppelklick im
# Dateimanager -> start.sh -> in der Shell oder im eigenen Fenster).
# Laeuft von "werkstatt.py einrichten" aus, darf beliebig oft laufen.
HIER="$(dirname "$(realpath "$0")")"
APPS="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
mkdir -p "$APPS"
ln -sf "$HIER/entpacker.desktop" "$APPS/entpacker.desktop"
for typ in $(sed -n 's/^MimeType=//p' "$HIER/entpacker.desktop" | tr ';' ' '); do
    xdg-mime default entpacker.desktop "$typ" 2>/dev/null
done
command -v update-desktop-database >/dev/null && update-desktop-database "$APPS" 2>/dev/null
exit 0
