
## Audio (music, sound effects, ambience)

All files in `audio/` are our own work. The music was composed for this game and every sound is synthesised from scratch in Python (numpy/scipy); no recordings, samples, soundfonts or third-party loops were used. Files were encoded to Ogg Vorbis with ffmpeg. Source scripts: `scripts/audio/` in the studio work folder (`synth.py` instruments, `music.py` scores and mix, `sfx.py` effects and ambience).

## Персонажи и лошадь (art/models)

Все исходники CC0 1.0 (Quaternius, https://quaternius.com), лицензия проверена по файлам LICENSES.md и LICENSE.md в репозиториях, откуда взяты копии.

| Файл | Что взято за основу | Пак и источник |
|---|---|---|
| horse.glb | Horse.glb: сетка тела, веса, часть клипов (idle, idle2, eat, корпус в gallop и jump) | Ultimate Animated Animal Pack, https://quaternius.com/packs/ultimateanimatedanimals.html, копия: github.com/trebeljahr/quaternius-showcase (коммит e47a86c) |
| dog.glb | ShibaInu.glb: сетка, веса, корпус в idle и run | тот же пак |
| heroine.glb, maya.glb | Casual.glb (торс, штаны), Adventurer.glb (сапоги) | Ultimate Modular Women Pack, тот же репозиторий |
| vera.glb | Casual.glb (торс), Formal.glb (юбка, ноги), Worker.glb (обувь) | Ultimate Modular Women Pack |
| arkhip.glb, leva.glb | Worker.glb; Farmer.glb | Ultimate Modular Men Pack, https://quaternius.com/packs/ultimatemodularcharacters.html |
| клипы людей walk, plant, pickup, руки и корпус в run | UAL1_Standard.fbx, UAL2_Standard.fbx | Universal Animation Library 1 и 2 (Standard), CC0, копия: github.com/IAFahim/humanoid-clips (коммит c7623d3) |

Своё, сделано кодом для этой игры: гривы, хвост, чёлка, всё снаряжение и цветы, головы и лица людей, причёски, коса, борода, шляпы, кепка, платки, фартук, ошейник; клипы лошади walk, trot, nuzzle, sleep_stand и ноги во всех клипах; клипы людей idle, run (ноги), wave, pet, feed, water, hoe, sit, ride_*; клипы собаки walk, sit, happy; шейдеры coat.gdshader и paint.gdshader. Скрипты сборки: ~/work/scripts.

## Предметы, постройки, природа, животные (art/models/env)

| Файл | Что взято за основу | Пак и источник |
|---|---|---|
| cow.glb | Cow.glb: сетка, веса, клипы idle, walk, eat, run | Ultimate Animated Animal Pack (Quaternius, CC0 1.0), https://quaternius.com/packs/ultimateanimatedanimals.html, копия: github.com/trebeljahr/quaternius-showcase (коммит e47a86c) |
| goat.glb | Deer.glb: сетка, веса, клипы; рога и борода свои | тот же пак |

Всё остальное в art/models/env (постройки, заборы, сено, деревья, скалы, посадки, инструменты, куры, утки, овцы, вороны, бабочки), текстуры art/tex/leaf.png и leaf_strokes.png, шейдеры prop.gdshader и foliage.gdshader своё, сделано кодом для этой игры. Скрипты сборки: ~/work/props_src.

## Герой, гривы и праздничное снаряжение (hero_girl.glb, hero_boy.glb, horse.glb)

Кисти рук героя: Casual.glb из Ultimate Modular Women Pack (Quaternius, CC0 1.0), та же копия репозитория, что в таблице выше. Клипы героя те же, что у heroine.glb (часть из Universal Animation Library 1 и 2, CC0). Тело лошади и её клипы прежние (Ultimate Animated Animal Pack, CC0).

Своё, сделано кодом для этой игры: головы и формы лица, тело, все причёски, наряды и шляпы героя; четыре гривы с хвостами, цветы, оленьи рожки, подковы, праздничная попона; шейдеры outline, eye, festive, правки coat и paint. Скрипты сборки: ~/work/hero.

## Интерфейс: шрифты и рисунки (art/fonts, art/ui)

| Файл | Шрифт, автор | Лицензия и источник |
|---|---|---|
| Podkova-Bold.ttf, Podkova-ExtraBold.ttf | Podkova, Cyreal | SIL OFL 1.1, текст в OFL-podkova.txt, npm-пакет @fontsource/podkova |
| Alegreya-Medium.ttf, Alegreya-Bold.ttf, Alegreya-Italic.ttf | Alegreya, Huerta Tipografica | SIL OFL 1.1, текст в OFL-alegreya.txt, npm-пакет @fontsource/alegreya |
| Neucha.ttf | Neucha, Jovanny Lemonad | SIL OFL 1.1, текст в OFL-neucha.txt, npm-пакет @fontsource/neucha |

Латинская и кириллическая части каждого шрифта соединены в один файл, начертания не менялись. Все картинки в art/ui и art/ui/icons, логотип и карта долины своё, нарисованы кодом для этой игры. Скрипты: ~/work/uiart.

## Мир: уголки, праздник и облегчение моделей

Своё, сделано кодом для этой игры, без чужих заготовок: firewood, old_wheel, baskets, hay_fork, picnic, milk_cans, crowd_a, crowd_b, tent, turn_sign, finish_line (art/models/env). Остальные модели env те же, что описаны выше: их поверхности слиты в общие материалы, лишние листья прорежены, источники не изменились.

Файлы audio/mus_*.ogg и amb_*.ogg заново сжаты из собственных исходных записей (32 кГц), состав звука прежний.
