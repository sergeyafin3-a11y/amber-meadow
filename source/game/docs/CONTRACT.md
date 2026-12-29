# Янтарный луг: договорённости студии
Движок: Godot 4.7.2 (GL Compatibility), собран в ~/src/godot/bin. Проект: ~/game. Весь текст в игре на русском.
Игра: уютное ранчо с лошадьми. Камера сверху под углом (~50°), как Stardew Valley, но мир объёмный, рисованный.
Стиль: ~/work/refs/1_main_style.png главный (тонкий тёмный контур, акварельные мазки, охра, сено, синие тени);
3_barn и 4_dawn про свет; 2_herd про просторы. Сами картинки в игру не кладём.

Единицы: метры, Y вверх. Модели смотрят в +Z (перед), стоят на Y=0. Один .glb на персонажа со скелетом и клипами.
Лошадь ~1.55 м в холке. Героиня 1.68 м. Собака ~0.5 м.
Материалы в glb называем по смыслу, Godot-код подменяет их на шейдеры по имени.
Лицензии: только CC0 или своё. Каждый взятый файл записать в docs/SOURCES.md (что, автор, лицензия, откуда).
Общий свет: shaders/paint.gdshaderinc (paint_light, brush3). В Compatibility вершины в vertex() уже после скелета,
поэтому исходную позицию для мазков храним в UV=(z,y) и UV2.x=x (метры).

## Готово
Персонажи: art/models/{horse,heroine,maya,vera,arkhip,leva,dog}.glb. Шейдеры coat.gdshader, paint.gdshader (для мира use_rest_uv=false).
Глобальные параметры шейдеров: shadow_tint, rim_power, player_pos (vec3), wind (float). brush_tex = res://art/tex/brush.png.
Карта: scripts/layout.gd (class_name Layout). Пример: ~/work/arttest/p/main.gd, снимки ~/work/arttest/shot.

## Кто что пишет (чужие файлы не менять)
- Художник мира: art/models/env/*.glb, shaders/foliage.gdshader, art/tex/leaf*.png
- Техник мира: scripts/world.gd, shaders/{terrain,grass,water,sky,post}.gdshader, art/tex/{ground,grass}*.png
- Интерфейс: scripts/ui.gd (+ scripts/ui/*.gd), art/ui/*, art/fonts/*
- Режиссёр: всё остальное (game.gd, main.gd, horse.gd, player.gd, place.gd, layout.gd, project.godot)

## Запуск
Godot: ~/src/godot/bin/godot.linuxbsd.editor.x86_64. Работать в СВОЕЙ копии проекта (cp -r ~/game ~/work/<имя>), готовое копировать в ~/game.
Снимок без экрана: xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path <копия> ... (пример ~/work/arttest/run.sh). После новых файлов сначала --headless --import.
Рендер программный и медленный: снимков немного, каждый с пользой. CPU общий.
Бюджет для браузера: до ~900 тыс. треугольников и ~700 вызовов отрисовки в кадре; одинаковое через MultiMesh.

# ОБНОВЛЕНИЕ 25.12, 23:20: ядро игры работает, читай живой код
Полный цикл уже запускается с заглушками: scripts/main.gd (сборка, точки действий, камера), game.gd (состояние, каталоги вещей, экономика), horse.gd, player.gd, npc.gd, garden.gd, race.gd, story.gd, sound.gd, look.gd (материалы), env.gd (предметы), obstacles.gd (столкновения), layout.gd (карта).
Начало игры: заставка -> создание себя (девочка или мальчик, лицо, волосы, глаза, веснушки, имя; одежда не выбирается, сразу комбинезон и сапожки) -> создание лошади (масть, отметины, грива, цвет гривы, имя; седла нет) -> ранчо. Цель: отстоять ранчо с долгом, пройти три кубка. Седло, подковы, наряды и украшения зарабатываются.
Проверка: ~/work/scripts/play.sh <копия проекта> <сценарий.txt> [сек]. Команды сценария: scripts/test_driver.gd (wait, key up+run 2, tap act1, ui N, goto x z, shot файл, eval выражение). Рендер ~3 кадра/с, это нормально.
Не держать одну команду дольше ~100 секунд; долгие разбивать.

## Файл -> владелец (менять только свои)
### А. Персонажи: scripts/hero.gd, look.gd, art/models/{hero_*,horse,heroine,maya,vera,arkhip,leva,dog,wear_*}.glb, shaders/{coat,paint}.gdshader + .gdshaderinc
### Б. Предметы мира: art/models/env/*.glb, shaders/foliage.gdshader, scripts/env.gd
### В. Мир: scripts/world.gd (+ scripts/world/*.gd), shaders/{terrain,grass,water,sky,post,...}.gdshader, art/tex/{ground,grass,...}*
### Г. Интерфейс: scripts/ui.gd (+ scripts/ui/*.gd), art/ui/*, art/fonts/*
### Режиссёр: остальное

## Предметы (Б): имена файлов art/models/env/<имя>.glb, перед модели +Z, Y=0 земля, начало в центре основания
Материалы называть по смыслу; листва, трава, хвоя, цветы, колосья: имя начинается с Foliage (им достаётся foliage.gdshader с ветром); светящееся (окна, фонари): имя Glow...
Здания: barn (10x9, большие ворота, красный или охристый, с сеновалом), barn2 (8x7), house (7x6, крыльцо, синеватая крыша), bakery (7x6, вывеска, витрина), stable_yard (8x5, кузница с навесом), cottage_a, cottage_b, cottage_c, windmill, grandstand (трибуна 10x3), race_arch (арка старта, проём 9.5 м), stall (ярмарочная палатка), bridge (вдоль Z, длина 16, ширина 4.4, настил на y=0.5 в середине, перила)
Ранчо: fence_rail (пролёт 2.0 м вдоль X, столб слева), fence_post, fence_broken, gate_arch, hay_round, hay_bale, hay_stack, hay_loose, wagon (зелёная телега как на 1_main_style), trough, bucket, well, board_sign, signpost, scarecrow, doghouse, lantern_post, flower_bed, barrel, crate, plank_pile, wheelbarrow, bench, mailbox, laundry_line, beehive
Природа: tree_a, tree_b, tree_c (округлые лиственные), tree_autumn, birch, pine, apple_tree (с яблоками), bush, bush_flowers, stump, log, rock_a, rock_b, rock_c, cliff_a, cliff_b, cliff_c (красные скалы 8-14 м), reeds, flowers_a, flowers_b, tall_grass, wheat_patch
Огород: soil (1.6x1.5, грядка с бороздами, верх 0.12 м), soil_wet, weed, carrot_1..3, millet_1..3, pumpkin_1..3, sunflower_1..3 (3 = урожай)
Звери: goat, chicken, cow, sheep, crow, butterfly, duck (клипы idle/walk/eat, если есть в исходнике)
Скачки: hurdle (барьер поперёк дорожки: ширина 8.6 вдоль X, высота 0.75, жерди и сено), flags (гирлянда флажков 6 м), barrier (бортик 2 м), cup (кубок)
Инструменты в руку (держать за начало координат, ручка вдоль +Y): hoe, watering_can, brush
Бюджет: здание до 6 тыс. треугольников, дерево до 1.5 тыс., мелочь до 500, 3-6 материалов на модель.

## Мир (В): класс World extends Node3D, интерфейс как в заглушке world.gd
setup(main); height(x,z); kind(x,z) grass|road|wood|water; near_river(p); set_sun(t 0..1: рассвет..ночь); set_built(id,on): fence, scarecrow, flowers, lanterns, doghouse, barn2, yard_fence_0..2, fair; shake(p) качнуть дерево; update(dt, player_pos).
Препятствия через Obstacles: заборы ранчо и барьеры low=true; у скачек бортик с тегами "race_in" (весь овал, кроме входа) и "race_gate" (вход на юге), вне гонки выключены. Дома, деревья, колодец, скалы, река (кроме моста и по краям моста перила) непроходимы. Точки из main._spots(), story.add_spots() и места жителей должны оставаться доступными, пешком и верхом.
### Герой (А): Hero.build(me: Dictionary) -> Node3D по Game.s.me и каталогам Game.WEAR, HERO_HAIRS, SKINS, EYES, FACE; Look.horse(model, look) понимает mane (long, short, braids, waves), head ("", flowers, antlers), shoes (подковы видны), blanket "winter".
### Интерфейс (Г): все методы заглушки ui.gd с теми же именами и смыслом.
