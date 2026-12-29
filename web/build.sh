#!/bin/bash
# Exports the game and packs it with the page into export/site.
set -e
cd "$(dirname "$0")/.."
rm -rf export/web export/site; mkdir -p export/web export/site
godot --headless --export-release Web export/web/game.html
cp export/web/game.js export/site/engine.js
python3 web/patch_engine.py export/site/engine.js
cp export/web/game.audio*.js export/site/
gzip -9 -n -c export/web/game.wasm > export/site/game.wasm.bin
gzip -9 -n -c export/web/game.pck > export/site/game.pck.bin
sizes="{ 'game.wasm.bin': $(stat -c %s export/site/game.wasm.bin), 'game.pck.bin': $(stat -c %s export/site/game.pck.bin) }"
sed "s/__SIZES__/$sizes/" web/index.html > export/site/index.html
cp web/poster.jpg export/site/
ls -l export/site
