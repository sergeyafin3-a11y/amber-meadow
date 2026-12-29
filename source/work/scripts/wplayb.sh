#!/bin/bash
# wplay.sh <сценарий> [сек] [размер]
G=/root/src/godot/bin/godot.linuxbsd.editor.x86_64
xvfb-run -a -s "-screen 0 1280x720x24" timeout -k 3 ${2:-100} $G --audio-driver Dummy --rendering-driver opengl3 --resolution ${3:-1280x720} --path /root/work/world -- --test $1 $4 2>&1 | grep -E "##|ERROR|WARN|Error|rror:" | grep -v "still in use\|V-Sync" | cut -c1-300 | tail -40
