#!/bin/bash
# web.sh: собрать веб-версию. ~/work/web для GitHub Pages, ~/work/web_parts с нарезанными файлами для приватной страницы
G=/root/src/godot/bin/godot.linuxbsd.editor.x86_64; W=/root/work/web; P=/root/work/web_parts
cd /root/game && mkdir -p $W $P && $G --headless --path . --export-release Web $W/index.html 2>&1 | grep -E "ERROR|SCRIPT"
cp web/loader.jpg web/logo.png web/LICENSES.txt $W/; touch $W/.nojekyll; rm -f $W/index.png $W/index.apple-touch-icon.png
cp $W/index.{html,js,pck,icon.png} $W/*.worklet.js $W/loader.jpg $W/logo.png $P/; mv $P/index.pck $P/index.pck.0.bin
split -b 20000000 -d -a 1 --additional-suffix=.bin $W/index.wasm $P/index.wasm.
sed -i 's#<script src="index.js">#<script>window.GAME_PARTS={"index.wasm":2,"index.pck":1}</script>\n<script src="index.js">#' $P/index.html
ls -la $P | awk '{print $5,$9}'
