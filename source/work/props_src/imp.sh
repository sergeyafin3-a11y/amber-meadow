#!/bin/bash
# импорт копии проекта; текстуры с мип-картами, модели без LOD
G=/root/src/godot/bin/godot.linuxbsd.editor.x86_64; P=/root/work/props
timeout 100 $G --headless --path $P --import > /tmp/imp.log 2>&1
ch=0
for f in $P/art/tex/leaf*.png.import; do grep -q "mipmaps/generate=false" $f && sed -i 's/mipmaps\/generate=false/mipmaps\/generate=true/; s/detect_3d\/compress_to=1/detect_3d\/compress_to=0/' $f && ch=1; done
for f in $P/art/models/env/*.glb.import; do [ -f $f ] && grep -q "generate_lods=true" $f && sed -i 's/generate_lods=true/generate_lods=false/; s/ensure_tangents=true/ensure_tangents=false/' $f && ch=1; done
[ $ch = 1 ] && timeout 100 $G --headless --path $P --import > /tmp/imp2.log 2>&1
grep -hE "ERROR|Parse|SHADER" /tmp/imp.log /tmp/imp2.log | sort | uniq -c | head -${1:-8}
