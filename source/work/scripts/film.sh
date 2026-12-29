#!/bin/bash
# film.sh <сцены через запятую> [шаг кадров] [папка]   PART=a-b секунды, RES=1280x720
G=/root/src/godot/bin/godot.linuxbsd.editor.x86_64
export SHOT=$1 STEP=${2:-1} OUT=${3:-/tmp/f}; H=/tmp/fh_${1//,/_}; mkdir -p $H; HOME=$H XDG_DATA_HOME=$H xvfb-run -a -s "-screen 0 1280x720x24" $G --audio-driver Dummy --rendering-driver opengl3 --resolution ${RES:-1280x720} --fixed-fps 24 --path /root/film res://film/film.tscn 2>&1 | grep -vE "leaked|Leaked|^$|^OpenGL|^Godot|WARNING: Could not set V" | cut -c1-300 | tail -${N:-40}
