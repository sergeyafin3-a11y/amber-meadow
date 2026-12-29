#!/bin/bash
# gal.sh сцена.jsonl [WxH]
G=/root/src/godot/bin/godot.linuxbsd.editor.x86_64; P=/root/work/chars; R=${2:-1280x720}
timeout 60 $G --headless --path $P --import > /tmp/imp.log 2>&1; grep -E "ERROR|SCRIPT" /tmp/imp.log | head -5
timeout 95 xvfb-run -a -s "-screen 0 1920x1080x24" $G --audio-driver Dummy --rendering-driver opengl3 --path $P --resolution $R res://gal/gal.tscn -- --gal $1 2>&1 | grep -E "##|ERROR|Error|error|bad" | head -${N:-30}
