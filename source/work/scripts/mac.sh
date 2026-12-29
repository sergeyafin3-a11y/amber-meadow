#!/bin/bash
# mac.sh <версия>: собрать приложение для Mac из копии проекта -> /root/mac/out/AmberMeadow-Mac.zip
G=/root/src/godot/bin/godot.linuxbsd.editor.x86_64; rm -rf /root/gm; cp -r /root/game /root/gm; rm -rf /root/gm/.git; cd /root/gm
sed -i "s/import_etc2_astc=false/import_etc2_astc=true/; s/^config\/name=.*/config\/name=\"Amber Meadow\"/; s/^config\/version=.*/config\/version=\"$1\"/" project.godot
sed -i "s/^application\/\(short_version\|version\)=.*/application\/\1=\"$1\"/" export_presets.cfg
mkdir -p /root/mac/out; rm -f /root/mac/out/*; $G --headless --path . --export-release macOS /root/mac/out/AmberMeadow-Mac.zip 2>&1 | grep -iE "error"; ls -la /root/mac/out
