#!/bin/bash
# мир -> общая папка
cd ~/work; for d in scripts/world.gd scripts/world shaders/ground.gdshaderinc shaders/terrain.gdshader shaders/grass.gdshader shaders/water.gdshader shaders/sky.gdshader shaders/blob.gdshader shaders/post_paper.gdshader shaders/post_ink.gdshader art/tex/world data/world.json; do cp -r world/$d ~/game/$(dirname $d)/; done
