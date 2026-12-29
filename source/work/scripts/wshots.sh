#!/bin/bash
# wshots.sh "eval;eval" имя:x:z[:солнце] ... быстрая серия снимков 960x540
S=/tmp/ws_$$.txt; printf 'wait .5\nui 0\nwait 2.2\nui 0\nui 0\neval main.ui.set("visible",false)\neval main.world.set_sun(0.3)\n' > $S
IFS=';' read -ra E <<< "$1"; for e in "${E[@]}"; do echo "eval $e" >> $S; done; shift; N=""
for a in "$@"; do IFS=: read n x z t <<< "$a"; [ -n "$t" ] && echo "eval main.world.set_sun($t)" >> $S; printf "goto $x $z\nwait .7\nshot /root/work/wshot/$n.png\n" >> $S; N="$N $n"; done
~/work/scripts/wplay.sh $S 105 | grep "shot\|ERR\|мир"; python3 ~/work/scripts/grid.py /tmp/o.png $N
