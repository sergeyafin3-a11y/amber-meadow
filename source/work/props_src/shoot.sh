#!/bin/bash
G=/root/src/godot/bin/godot.linuxbsd.editor.x86_64
timeout 100 xvfb-run -a -s "-screen 0 1280x720x24" $G --audio-driver Dummy --rendering-driver opengl3 --path /root/work/props res://props_test.tscn -- ${1:-/tmp/sheet.json} 2>&1 | grep -E "SHOT|ERROR|error|rror:|gdshader" | cut -c1-300 | head -30
