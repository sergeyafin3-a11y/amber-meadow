#!/bin/bash
# обновить чужие файлы в копии мира
cd ~/game; rsync -a --exclude scripts/world.gd --exclude scripts/world/ --exclude art/tex/world --exclude data/world.json --exclude .godot --exclude chk.gd ./ ~/work/world/ 2>/dev/null || (for d in art/tex art/models art/ui art/fonts audio scripts shaders docs; do cp -ru $d ~/work/world/$(dirname $d)/; done; echo cp)
cd ~/work/world && timeout 100 ~/src/godot/bin/godot.linuxbsd.editor.x86_64 --headless --path . --import 2>&1 | grep -E "ERROR|Parse" | head
