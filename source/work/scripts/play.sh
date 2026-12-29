#!/bin/bash
export MESA_SHADER_CACHE_DISABLE=true
# play.sh <папка проекта> <сценарий> [секунды] [--play]   переменные: RES=960x540 FF=6 (кадров на игровую секунду) N=строк вывода
# LOGIC=1: без картинки, быстро (снимки не работают)
G=/root/src/godot/bin/godot.linuxbsd.editor.x86_64
# PARSE: сломанный сценарий сразу сообщает об этом, а не висит до конца
CHK=$(cd $1 && timeout 60 $G --headless --check-only -s "$2" 2>&1 | grep -m2 'Parse Error'); [ -n "$CHK" ] && { echo "СЦЕНАРИЙ НЕ РАЗБИРАЕТСЯ: $CHK"; exit 1; }
if [ -n "$LOGIC" ]; then timeout ${3:-60} $G --headless --audio-driver Dummy --fixed-fps ${FF:-20} --path $1 -- --test $2 $4 2>&1 | grep -vE "leaked|Leaked|at: |^$|GDScript backtrace" | cut -c1-400 | tail -${N:-60}; exit; fi
timeout ${3:-60} xvfb-run -a -s "-screen 0 1280x720x24" $G --audio-driver Dummy --rendering-driver opengl3 --resolution ${RES:-960x540} --fixed-fps ${FF:-6} --path $1 -- --test $2 $4 2>&1 | grep -vE "leaked|Leaked|at: |^$|GDScript backtrace|WARNING: Could not set V|^OpenGL|^Godot" | cut -c1-400 | tail -${N:-60}
