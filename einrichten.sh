#!/bin/sh
# Register the Entpacker as the default program for archives (double click in
# the file manager -> start.sh -> in the shell or in its own window).
# Run by "werkstatt.py einrichten", safe to run any number of times.
HIER="$(dirname "$(realpath "$0")")"
APPS="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
mkdir -p "$APPS"
ln -sf "$HIER/entpacker.desktop" "$APPS/entpacker.desktop"
for typ in $(sed -n 's/^MimeType=//p' "$HIER/entpacker.desktop" | tr ';' ' '); do
    xdg-mime default entpacker.desktop "$typ" 2>/dev/null
done
command -v update-desktop-database >/dev/null && update-desktop-database "$APPS" 2>/dev/null
exit 0
