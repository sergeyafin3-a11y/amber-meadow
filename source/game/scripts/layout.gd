class_name Layout
# Карта мира. Метры, вид камеры в сторону -Z (север вверху экрана). Меняет только режиссёр.
const MIN := Vector2(-160, -140)
const MAX := Vector2(160, 120)

# --- ранчо (ровная площадка вокруг начала координат) ---
const START := Vector2(-11, -4)
const HOUSE := Vector2(-15, -13)      # дверь на +Z
const BARN := Vector2(9, -16)         # ворота на +Z
const BARN2 := Vector2(27, -19)       # место второго сарая (строится)
const PADDOCK := Rect2(15, -7, 26, 20) # загон, калитка на западной стороне
const PADDOCK_GATE := Vector2(15, 3)
const GARDEN := Rect2(-15, 8, 10.8, 6.8) # 6x4 грядок по 1.8x1.7 м
const WELL := Vector2(-2, -5)
const SCARECROW := Vector2(-9.6, 16.0)
const BOARD := Vector2(3.5, 18)
const GATE := Vector2(0, 23)
const DOGHOUSE := Vector2(-22, -8)
const MILL := Vector2(-19.2, .2)
const COMPOST := Vector2(-13.6, 4.9)
const HENS := Vector2(7.8, 7.6)
const HIVES := Vector2(-23.6, 15.6)
const FEEDER := Vector2(29, -4.6)
const NOOK := Vector2(-7.4, -7.6)
const OVEN := Vector2(-14.2, 1.0)
const STALL := Vector2(-6.6, 24.6)
const SWING := Vector2(8, -3)
const WASH := Vector2(22.6, -12)
const POND := Vector2(38, -16)
const JUMPS := [Vector2(13.5, 17), Vector2(22.5, 18.4), Vector2(31.5, 17), Vector2(40.5, 18.4)] # барьеры поперёк дорожки вдоль X

# --- деревня ---
const SQUARE := Vector2(100, 12)
const BAKERY := Vector2(90, 0)        # Вера, лавка
const HORSE_YARD := Vector2(116, 2)   # Архип, конный двор
const HOUSES := [Vector2(82, 27), Vector2(104, 31), Vector2(124, 24)]

# --- другие места ---
const ORCHARD := Rect2(-84, 4, 34, 30)  # яблони рядами, Лёва
const LEVA := Vector2(-52, 20)
const MEADOW := Vector2(-85, -70)     # луг, дикий табун (радиус ~32)
const FAIR := Vector2(105, -70)       # ипподром: дорожка-овал
const TRACK_R := Vector2(40, 24)      # полуоси середины дорожки, ширина 9 м
const CANYON := Vector2(-5, -104)     # проход к красным скалам
const LOOKOUT := Vector2(34, 100)     # южный берег, поле подсолнухов

const ROADS := [ # грунтовые дороги, ширина ~3.4 м, извилистые края
	[Vector2(0, -2), Vector2(0, 23), Vector2(8, 30), Vector2(28, 33), Vector2(55, 27), Vector2(82, 14), Vector2(100, 12), Vector2(116, 9)],
	[Vector2(0, 23), Vector2(-14, 31), Vector2(-36, 28), Vector2(-52, 24), Vector2(-68, 38), Vector2(-92, 34), Vector2(-98, 0), Vector2(-88, -40), Vector2(-85, -58)],
	[Vector2(100, 12), Vector2(104, -14), Vector2(100, -36), Vector2(105, -46)],
	[Vector2(28, 33), Vector2(29, 60), Vector2(30, 74), Vector2(31, 90), Vector2(34, 100)],
	[Vector2(-3, -20), Vector2(-3, -48), Vector2(-12, -72), Vector2(-5, -104)],
]
const RIVER := [Vector2(-170, 62), Vector2(-120, 58), Vector2(-90, 66), Vector2(-40, 80), Vector2(0, 78), Vector2(30, 74), Vector2(75, 64), Vector2(120, 72), Vector2(170, 66)]
const RIVER_W := 9.0
const BRIDGE := Vector2(30, 74)       # мост вдоль Z, длина 16, ширина 4.4
# северный край z < -112: стена красных скал; юг за рекой: холмы; запад/восток: лесистые холмы. Дальше края не пройти.

# --- западная долина: озеро и хутор (рисует scripts/world/bake_west.py) ---
const LAKE := Vector2(-300, 52)       # озеро, полуоси LAKE_R
const LAKE_R := Vector2(34, 27)
const ISLET := Vector2(-309, 51)      # островок, на него возит лодочник
const PIER := Vector2(-291, 24)       # начало причала на северном берегу, тянется на +Z
const BRIDGE2 := Vector2(-240, 60)    # второй мост вдоль Z
const SCREE := Vector2(-160, 48)      # завал на дороге в долину
const MARTA := Vector2(-262, -26)     # у каждого соседа своё место, двери на +Z: Марта у грядок с травами
const TIHON := Vector2(-304, 15)      # рыбацкая хижина у самой воды
const ASYA := Vector2(-322, -31)      # дворик рядом с загоном
const GORDEY := Vector2(-369, 30)
const FOLD := Rect2(-352, -34, 20, 15) # загон с козами и овечками
const GLADE := Vector2(-322, -62)     # дальний луг
const HERBS := Rect2(-259, -13, 9, 7) # грядки с травами
const RIVER2 := [Vector2(-170, 62), Vector2(-196, 65), Vector2(-222, 62), Vector2(-240, 60), Vector2(-258, 57), Vector2(-272, 54)]
const ROADS2 := [
	[Vector2(-92, 34), Vector2(-112, 41), Vector2(-136, 45), Vector2(-160, 48), Vector2(-188, 49), Vector2(-214, 45), Vector2(-238, 36), Vector2(-258, 18), Vector2(-280, 5), Vector2(-304, 3), Vector2(-332, 6), Vector2(-352, 20), Vector2(-360, 45), Vector2(-352, 76), Vector2(-326, 95), Vector2(-292, 98), Vector2(-260, 92), Vector2(-243, 78), Vector2(-240, 60), Vector2(-239, 36)],
	[Vector2(-304, 3), Vector2(-307, -20), Vector2(-318, -42), Vector2(-322, -56)],
	[Vector2(-291, 4), Vector2(-291, 24)],
]
const WEST := [ # граница долины; вход по северному берегу реки
	Vector2(-150, 36), Vector2(-172, 36), Vector2(-196, 35), Vector2(-216, 28), Vector2(-229, 12), Vector2(-233, -12), Vector2(-240, -36), Vector2(-256, -60), Vector2(-280, -77), Vector2(-308, -86), Vector2(-338, -84), Vector2(-362, -70), Vector2(-377, -46), Vector2(-384, -14), Vector2(-387, 22), Vector2(-384, 58), Vector2(-371, 88), Vector2(-345, 106), Vector2(-310, 112), Vector2(-274, 109), Vector2(-246, 98), Vector2(-228, 82), Vector2(-222, 63), Vector2(-196, 66), Vector2(-172, 63), Vector2(-150, 60)]
