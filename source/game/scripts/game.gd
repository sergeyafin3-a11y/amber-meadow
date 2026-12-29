extends Node
# Состояние игры, экономика, ход дня по событиям, сохранение. Автозагрузка Game.
signal changed                     # что угодно поменялось (монеты, вещи)
signal horse_changed(id)           # внешность, снаряжение, доверие
signal horses_changed              # состав табуна
signal plot_changed(i)
signal built_changed(id)
signal quest_changed(id)
signal sun_moved(t)                # 0 рассвет .. 1 ночь
signal day_started(n)
signal evening                     # дел хватило на целый день
signal hero_changed               # внешность или одежда героя
signal level_up(id, level)        # лошадь выросла
signal toast(text, icon)           # короткая подсказка сверху

const ITEMS := { # имя, цена покупки, цена продажи, описание
	"hay": {"name": "Сено", "buy": 3, "sell": 1, "about": "Сытный обед для любой лошади"},
	"millet": {"name": "Пшено", "buy": 0, "sell": 8, "about": "Лошади его обожают: доверие растёт быстрее"},
	"carrot": {"name": "Морковь", "buy": 0, "sell": 9, "about": "Хрустящее угощение"},
	"apple": {"name": "Яблоко", "buy": 4, "sell": 3, "about": "Угощение, на которое идут даже дикие лошади"},
	"pumpkin": {"name": "Тыква", "buy": 0, "sell": 26, "about": "Гордость любого огорода"},
	"sunflower": {"name": "Подсолнух", "buy": 0, "sell": 15, "about": "Маленькое солнце на стебле"},
	"boards": {"name": "Доски", "buy": 6, "sell": 2, "about": "Для заборов, сараев и лавочек. Река выносит их каждое утро в новом месте"},
	"bone": {"name": "Косточка", "buy": 5, "sell": 1, "about": "Собачья радость"},
	"seed_carrot": {"name": "Семена моркови", "buy": 4, "sell": 1, "about": "Растёт 2 дня"},
	"seed_millet": {"name": "Семена пшена", "buy": 3, "sell": 1, "about": "Растёт 2 дня"},
	"seed_pumpkin": {"name": "Семена тыквы", "buy": 9, "sell": 2, "about": "Растёт 3 дня"},
	"seed_sunflower": {"name": "Семена подсолнуха", "buy": 5, "sell": 1, "about": "Растёт 2 дня"},
	"egg": {"name": "Яйцо", "buy": 6, "sell": 4, "about": "Ещё тёплое. Для пирога в самый раз"},
	"flour": {"name": "Мука", "buy": 8, "sell": 3, "about": "Белая, как первый туман. Ветряк мелет её из пшена"},
	"honey": {"name": "Баночка мёда", "buy": 0, "sell": 45, "about": "Пахнет всем лугом сразу"},
	"pie_apple": {"name": "Яблочный пирог", "buy": 0, "sell": 30, "about": "Можно угостить соседа или выложить на прилавок"},
	"pie_pumpkin": {"name": "Тыквенный пирог", "buy": 0, "sell": 54, "about": "Рыжий и душистый, как осенний вечер"},
	"honey_cake": {"name": "Медовик", "buy": 0, "sell": 82, "about": "Его режут по праздникам. Или когда очень хочется"},
	"carp": {"name": "Карась", "buy": 0, "sell": 14, "about": "Золотистый и важный. Из тихого озера"},
	"perch": {"name": "Окунёк", "buy": 0, "sell": 8, "about": "Полосатый, как Тихонова тельняшка"},
	"mint": {"name": "Мята", "buy": 0, "sell": 5, "about": "Пахнет озером и вечерним чаем. Растёт у дома Марты"},
	"wool": {"name": "Шерсть", "buy": 0, "sell": 11, "about": "Тёплая и немного смешная. Асины овечки делятся сами"},
	"berry": {"name": "Брусника", "buy": 0, "sell": 5, "about": "Растёт в лесу у Гордея. Птицы её очень уважают"},
	"cookie": {"name": "Лошадиное печенье", "buy": 0, "sell": 7, "about": "Морковь, пшено и немного нежности"},
}
const CROPS := {"carrot": 2, "millet": 2, "pumpkin": 3, "sunflower": 2}
const TREATS := {"hay": 4, "carrot": 8, "apple": 8, "millet": 12, "cookie": 15}
const TREAT_XP := {"hay": 4, "apple": 6, "carrot": 8, "millet": 10, "cookie": 14} # свой урожай растит лошадь быстрее
const BUILDS := { # что можно построить на ранчо
	"fence": {"name": "Починить загон", "boards": 4, "coins": 0, "about": "Лошади смогут пастись на воле, не убегая"},
	"scarecrow": {"name": "Пугало", "boards": 2, "coins": 10, "about": "Вороны перестанут клевать всходы"},
	"flowers": {"name": "Цветники у дома", "boards": 2, "coins": 30, "about": "Чтобы утром выходить на крыльцо и улыбаться"},
	"lanterns": {"name": "Фонарики", "boards": 4, "coins": 50, "about": "Тёплый свет по вечерам"},
	"doghouse": {"name": "Будка", "boards": 5, "coins": 20, "about": "Собственный дом для собаки"},
	"barn2": {"name": "Второй сарай", "boards": 14, "coins": 140, "about": "Место ещё для трёх лошадей"},
	# второй лист: хозяйство, которое помогает каждый день
	"compost": {"name": "Тёплый компост", "boards": 5, "coins": 80, "about": "С каждой грядки урожая на один больше"},
	"hens": {"name": "Курятник", "boards": 8, "coins": 110, "about": "Каждое утро три тёплых яйца в траве. Что не найдёшь, купит Вера"},
	"feeder": {"name": "Кормушка в загоне", "boards": 8, "coins": 130, "about": "Табун сыт с утра и доверяет чуть больше"},
	"hives": {"name": "Пасека", "boards": 6, "coins": 150, "about": "Раз в три дня баночка мёда. В пирог или Вере, как захочется"},
	"mill": {"name": "Ветряк с насосом", "boards": 12, "coins": 200, "about": "Утром сам поливает двенадцать грядок и мелет муку из пшена"},
	"nook": {"name": "Лавочка под клёном", "boards": 4, "coins": 60, "about": "Просто тёплый уголок с фонариком у дома"},
	# третий лист: занятия, ранчо оживает
	"oven": {"name": "Летняя печь", "boards": 6, "coins": 90, "about": "Пироги из своего урожая и печенье для лошадей"},
	"stall_gate": {"name": "Прилавок у ворот", "boards": 8, "coins": 70, "about": "Прохожие берут дороже, а монетки оставляют в жестянке"},
	"wash": {"name": "Мойка для лошадей", "boards": 6, "coins": 80, "about": "Раз в день весь табун в пене и брызгах"},
	"jumps": {"name": "Учебные барьеры", "boards": 10, "coins": 90, "about": "Дорожка для прыжков со своим лучшим временем"},
	"pond": {"name": "Прудик с утками", "boards": 5, "coins": 120, "about": "Днём кормить уток, вечером ловить светлячков в баночки"},
	"swing": {"name": "Качели под деревом", "boards": 6, "coins": 60, "about": "Просто качаться. Чем выше, тем больше неба"},
}
# цвета и наряды: ключ -> список вариантов {id, name, value, price}
const COATS := [
	{"id": "bay", "name": "Гнедая", "v": {"coat_color": "8c4221", "points_color": "211717", "points_amount": 1.0, "dapple_amount": 0.0, "patch_amount": 0.0}},
	{"id": "chestnut", "name": "Рыжая", "v": {"coat_color": "a85426", "points_color": "8a421f", "points_amount": 0.3, "dapple_amount": 0.0, "patch_amount": 0.0}},
	{"id": "black", "name": "Вороная", "v": {"coat_color": "2c2629", "points_color": "151316", "points_amount": 0.6, "dapple_amount": 0.0, "patch_amount": 0.0}},
	{"id": "grey", "name": "Серая в яблоках", "v": {"coat_color": "b8b8bd", "points_color": "4d4d57", "points_amount": 0.8, "dapple_amount": 0.8, "patch_amount": 0.0}},
	{"id": "white", "name": "Белая", "v": {"coat_color": "eee6d8", "points_color": "c9b9a6", "points_amount": 0.3, "dapple_amount": 0.0, "patch_amount": 0.0}},
	{"id": "palomino", "name": "Соловая", "v": {"coat_color": "d9a04e", "points_color": "b87d3a", "points_amount": 0.3, "dapple_amount": 0.15, "patch_amount": 0.0}},
	{"id": "buckskin", "name": "Буланая", "v": {"coat_color": "cfa468", "points_color": "2a1f1b", "points_amount": 1.0, "dapple_amount": 0.0, "patch_amount": 0.0}},
	{"id": "pinto", "name": "Пегая", "v": {"coat_color": "9e572b", "points_color": "6b3719", "points_amount": 0.2, "dapple_amount": 0.0, "patch_amount": 0.5}},
	{"id": "dalmatian", "name": "Далматинец", "v": {"coat_color": "e6e0d6", "points_color": "a39a98", "points_amount": 0.45, "dapple_amount": 0.0, "patch_amount": 0.0}},
	{"id": "blue", "name": "Мышастая", "v": {"coat_color": "7e8796", "points_color": "2b2e38", "points_amount": 1.0, "dapple_amount": 0.2, "patch_amount": 0.0}},
	{"id": "rose", "name": "Розовое утро", "v": {"coat_color": "d99a92", "points_color": "a5605e", "points_amount": 0.6, "dapple_amount": 0.5, "patch_amount": 0.0}},
]
const HAIRS := [["Чёрная", "2a262b"], ["Каштановая", "5b3320"], ["Рыжая", "b2602c"], ["Золотая", "e2b765"], ["Льняная", "efe0bf"], ["Серебряная", "c9cdd6"], ["Синяя ночь", "3f5578"], ["Вишнёвая", "8f3446"]]
# Внешность героя: v хранится в s.me
const SKINS := ["f6d7c0", "eebf9d", "dca27a", "b97d55", "8d5a3a", "5f3b28"]
const EYES := [["Карие", "5a3820"], ["Зелёные", "4f7a43"], ["Голубые", "4a83a8"], ["Серые", "6f7a83"], ["Янтарные", "b0782a"], ["Синие", "3a559c"]]
const HERO_HAIRS := {"girl": [["long", "Длинные"], ["braid", "Коса"], ["bob", "Каре"], ["ponytail", "Хвост"], ["bun", "Пучок"], ["curly", "Кудри"]],
	"boy": [["short", "Короткие"], ["messy", "Вихры"], ["curly_b", "Кудри"], ["side", "Пробор"], ["tail_b", "Хвостик"], ["buzz", "Ёжик"]]}
const HERO_HAIR_COLORS := ["2a211f", "4b2e1e", "7a4526", "b5642c", "d9a24f", "ecd49a", "a5342c", "8a8f9c", "d98aa0"]
const FACE := [["face", "Лицо: узкое или круглое"], ["jaw", "Подбородок"], ["cheeks", "Щёки"], ["nose", "Нос: размер"], ["nose_up", "Нос: курносый"], ["eyes", "Глаза: размер"], ["eyes_tilt", "Глаза: разрез"], ["mouth", "Губы"], ["brows", "Брови"]] # каждый -1..1
# Одежда героя: slot body или hat
const WEAR := {
	"overalls": {"slot": "body", "name": "Комбинезон и сапожки", "price": 0, "about": "В карманы влезает шесть яблок, проверено"},
	"plaid": {"slot": "body", "name": "Клетчатая рубашка", "price": 60, "about": "Пахнет сеном и яблоками"},
	"dress": {"slot": "body", "name": "Летнее платье", "price": 90, "about": "Жёлтое, в ромашках"},
	"rider": {"slot": "body", "name": "Костюм наездника", "price": 180, "about": "Редингот, белые бриджи, высокие сапоги"},
	"knit": {"slot": "body", "name": "Вязаный свитер", "price": 70, "about": "Петелька к петельке, на груди сердечко"},
	"skirt": {"slot": "body", "name": "Блузка и юбка", "price": 80, "about": "Юбка кружится, если быстро повернуться"},
	"jacket": {"slot": "body", "name": "Джинсовая куртка", "price": 110, "about": "На ней уже кто-то нарисовал ромашку"},
	"vest": {"slot": "body", "name": "Кожаный жилет", "price": 120, "about": "В кармашке хватит места для сахара"},
	"raincoat": {"slot": "body", "name": "Плащ и резиновые сапоги", "price": 130, "about": "Лужи теперь только в радость"},
	"folk": {"slot": "body", "name": "Вышитый сарафан", "price": 150, "about": "Ромашки по подолу вышиты вручную"},
	"poncho": {"slot": "body", "name": "Пончо с бахромой", "price": 160, "about": "Тёплое, как плед у печки"},
	"hat_none": {"slot": "hat", "name": "Без шляпы", "price": 0, "about": ""},
	"hat_straw": {"slot": "hat", "name": "Соломенная шляпа", "price": 35, "about": "Прячет веснушки от солнца"},
	"hat_kerchief": {"slot": "hat", "name": "Косынка", "price": 25, "about": "Узелок сзади, чтобы ветер не унёс"},
	"hat_wreath": {"slot": "hat", "name": "Венок из ромашек", "price": 30, "about": "Лошади поглядывают на него с интересом"},
	"hat_newsboy": {"slot": "hat", "name": "Кепка", "price": 50, "about": "С пуговкой на макушке"},
	"hat_beret": {"slot": "hat", "name": "Берет", "price": 55, "about": "Немного набок, так и задумано"},
	"hat_sun": {"slot": "hat", "name": "Шляпа с цветами", "price": 65, "about": "Широкие поля, лента и три цветка"},
	"hat_cowboy": {"slot": "hat", "name": "Ковбойская шляпа", "price": 70, "about": "Для тех, кто смотрит на горизонт"},
	"hat_helmet": {"slot": "hat", "name": "Жокейский шлем", "price": 80, "about": "Бархатный, с козырьком"},
}
# Расцветки одежды: название кружка и цвета материалов. [цвет, рисунок, второй цвет]: 1 полоски, 2 горошек, 3 цветочки, 4 клетка
const WEAR_COLS := {
	"overalls": [["4f7196", {}], ["6b7f4e", {"Denim": "6b7f4e", "DenimLight": "a3b07f", "Shirt": "f4e3c0", "Trim": "d39a34"}], ["b5653f", {"Denim": "b5653f", "DenimLight": "dba079", "Shirt": "f6ecd8", "Trim": "4f7f86"}], ["b88a9c", {"Denim": "b98096", "DenimLight": "e2b9c4", "Shirt": "fbf3e6", "Trim": "8a5a74"}], ["d9a83f", {"Denim": "d6a23c", "DenimLight": "f0cf83", "Shirt": ["f7efdc", 1, "5f86a8"], "Trim": "5f86a8"}], ["5a4c63", {"Denim": "5d5070", "DenimLight": "9488ab", "Shirt": ["f7efdc", 1, "c25a4a"], "Trim": "c25a4a"}]],
	"plaid": [["b8402f", {}], ["3f6c94", {"Plaid": ["3f73a0", 4, "23384f"], "PlaidCuff": "5f92bd", "Scarf2": "f0e2c0"}], ["567a45", {"Plaid": ["5b8450", 4, "2c4029"], "PlaidCuff": "7ba56c", "Scarf2": "d9694f"}], ["d39a34", {"Plaid": ["dba53f", 4, "7a4a24"], "PlaidCuff": "ecc26d", "Scarf2": "4f7f86"}], ["b06f8c", {"Plaid": ["c07f9b", 4, "5c3350"], "PlaidCuff": "dca5bb", "Scarf2": "f6ecd8"}]],
	"dress": [["e2b13c", {}], ["6f9fb8", {"Dress": "7fabc4", "Sash": "f0c257", "Sand": "71604a"}], ["d98292", {"Dress": "dd8d9b", "Sash": "8f4f6b", "Sand": "7a5a5a"}], ["7f9d63", {"Dress": "8bab6c", "Sash": "e8b84f", "Sand": "6b5a3f"}], ["8d7bb0", {"Dress": "9b89bf", "Sash": "f3d27a", "Sand": "5b5470"}], ["c25a4a", {"Dress": "c9604c", "Sash": "4f7f86", "Sand": "5d6b7a"}]],
	"rider": [["7d2f35", {}], ["2f4a6b", {"Coat_": "35527a", "CoatDark": "1f3047"}], ["2f5c3f", {"Coat_": "3c6b4b", "CoatDark": "23402d"}], ["3a3238", {"Coat_": "443a42", "CoatDark": "a9803f"}], ["cbb489", {"Coat_": "cdb68c", "CoatDark": "7a5636"}]],
	"knit": [["c8694f", {}], ["f1e3c6", {"Knit": "f1e3c6", "KnitTrim": "d9c49a", "KnitDot": "c8694f"}], ["5d8a86", {"Knit": "629390", "KnitTrim": "467572", "KnitDot": "f6e6c0"}], ["d9a03f", {"Knit": "dda848", "KnitTrim": "bb862e", "KnitDot": "fbf3e0"}], ["a57fb0", {"Knit": "ab87b6", "KnitTrim": "8a6696", "KnitDot": "f8ecd6"}], ["6b7f4e", {"Knit": "768c57", "KnitTrim": "596d3f", "KnitDot": "f0c257"}], ["d98fa0", {"Knit": "de97a7", "KnitTrim": "c27587", "KnitDot": "fff4e6"}]],
	"skirt": [["5f7d55", {}], ["b5533c", {"Skirt2": "bb5a43", "Skirt2Trim": "f3dfb4", "Sash": "3f7480", "Tee2": ["f6ecd8", 1, "3f7480"]}], ["3f6c94", {"Skirt2": ["4a78a2", 3, "fbf0d8"], "Skirt2Trim": "f6ecd8", "Sash": "e0ad48", "Tee2": "f0c257"}], ["d39a34", {"Skirt2": ["dba53f", 2, "fff3d8"], "Skirt2Trim": "a85a34", "Sash": "a85a34", "Tee2": "f6ecd8"}], ["c98a9c", {"Skirt2": ["d08fa1", 3, "fff6ea"], "Skirt2Trim": "fbefdc", "Sash": "8a5a74", "Tee2": "f3dfe2"}], ["6a4a3a", {"Skirt2": ["75523f", 4, "d9a35a"], "Skirt2Trim": "d9a35a", "Sash": "b8402f", "Tee2": ["f6ecd8", 1, "b8402f"]}]],
	"jacket": [["5d82a8", {}], ["3a4c66", {"Denim2": "41567a", "Denim2L": "6f86a8", "Tee2": ["f6ecd8", 1, "b5533c"]}], ["d8c8a8", {"Denim2": "d9c9a8", "Denim2L": "efe3c8", "Tee2": "7f9d63", "Sand": "4f5f78", "SandL": "8296b0"}], ["c98f9c", {"Denim2": "cf97a4", "Denim2L": "e8c1c8", "Tee2": "fbf3e6", "Sand": "56688a", "SandL": "8fa3c0"}], ["6b7f4e", {"Denim2": "748a55", "Denim2L": "a2b482", "Tee2": "f0c257"}]],
	"vest": [["7a4a2c", {}], ["4f6b45", {"Vest2": "587650", "Vest2Trim": "394f33", "Scarf2": "d9694f"}], ["7d2f35", {"Vest2": "8a3a3f", "Vest2Trim": "5b2429", "Blouse": ["f8f0de", 1, "b9a77f"], "Scarf2": "4f7f86"}], ["3f5a78", {"Vest2": "46668a", "Vest2Trim": "2f4560", "Scarf2": "e0ad48"}], ["c9a66b", {"Vest2": "cda96d", "Vest2Trim": "8f6a3c", "Blouse": "c9dbe3", "Scarf2": "b8402f"}]],
	"raincoat": [["e9b73c", {}], ["cf4f3f", {"Rain": "d1584a", "RainDark": "a33c31", "Rubber": "e9c056"}], ["4f8a94", {"Rain": "58959f", "RainDark": "3d717a", "Rubber": "e08a4a"}], ["8fae62", {"Rain": "96b56a", "RainDark": "728f4a", "Rubber": "7a5a3c"}], ["d995a6", {"Rain": "de9dad", "RainDark": "bd7688", "Rubber": "6f7fa8"}], ["f3ead2", {"Rain": ["f5ecd6", 2, "d9694f"], "RainDark": "d9694f", "Rubber": "d9694f"}]],
	"folk": [["b8453a", {}], ["3f6286", {"Folk": "48709a", "Sash": "d9694f"}], ["567a45", {"Folk": "648a52", "Sash": "e0ad48"}], ["f4e8cc", {"Folk": "f5ead0", "FolkTrim": "c04a3c", "Sash": "c04a3c", "Petal": "e9a13f"}], ["7b5f9a", {"Folk": "8569a6", "Sash": "f0c257"}], ["d9a03f", {"Folk": "dda848", "FolkTrim": "fbf1da", "Sash": "8f3f38"}]],
	"poncho": [["c9553d", {}], ["3f7480", {"Poncho": "477f8b", "PonchoA": "f0d9a0", "PonchoB": "c9653f", "PonchoFringe": "f0d9a0"}], ["8a7a5a", {"Poncho": "94845f", "PonchoA": "f6ead0", "PonchoB": "7a3f38", "PonchoFringe": "f6ead0"}], ["d9a03f", {"Poncho": "dda848", "PonchoA": "fbf1da", "PonchoB": "8a4a6a", "PonchoFringe": "8a4a6a"}], ["a57fb0", {"Poncho": "a884b4", "PonchoA": "f8ecd6", "PonchoB": "5d8a86", "PonchoFringe": "f8ecd6"}], ["f1e3c6", {"Poncho": "f1e3c6", "PonchoA": "8d5c38", "PonchoB": "c98a4a", "PonchoFringe": "8d5c38"}]],
	"hat_straw": [["c9472f", {}], ["4f7f9a", {"HatBand": "4f7f9a"}], ["6f8f45", {"HatBand": "6f8f45"}], ["8d7bb0", {"HatBand": "8d7bb0"}], ["4a332a", {"HatBand": "5a3c2c", "Straw": "d9a95a", "StrawDark": "a87838"}]],
	"hat_kerchief": [["c9472f", {}], ["4a78a2", {"Kerchief": ["4a78a2", 2, "fbf3e0"]}], ["e2b13c", {"Kerchief": ["e2b13c", 3, "fff6e4"], "KerchiefTrim": "a85a34"}], ["6f8f55", {"Kerchief": ["748f58", 2, "f6ecd0"]}], ["d98fa0", {"Kerchief": ["de97a7", 3, "fff6ea"]}], ["f3ead2", {"Kerchief": ["f6eedb", 3, "c9553d"], "KerchiefTrim": "c9553d"}]],
	"hat_wreath": [["fff6e4", {}], ["e0554a", {"Petal": "e0554a", "WreathA": "f0a04a", "WreathB": "fbe3a0"}], ["7d9bd1", {"Petal": "e9eefc", "WreathA": "7d9bd1", "WreathB": "9a86c8"}], ["f0b84a", {"Petal": "f6c654", "WreathA": "e9943c", "WreathB": "fff1cf", "WreathEye": "7a4a24"}], ["e58a9c", {"Petal": "f6c3cc", "WreathA": "e07f94", "WreathB": "c56a9a"}]],
	"hat_newsboy": [["8a7a62", {}], ["5f6b7a", {"NewsCap": ["66758a", 4, "3a4456"], "NewsCapDark": "3f4a5c"}], ["8a4a36", {"NewsCap": ["95523d", 4, "e0b070"], "NewsCapDark": "5f3024"}], ["5b7350", {"NewsCap": "647f58", "NewsCapDark": "435a3a"}], ["d8c49a", {"NewsCap": ["dcc9a0", 4, "a5814f"], "NewsCapDark": "a5814f"}]],
	"hat_beret": [["a8434f", {}], ["3f5a78", {"Beret": "4a6a8c", "BeretDark": "32485f"}], ["d39a34", {"Beret": "dba53f", "BeretDark": "b07a26"}], ["5d7a58", {"Beret": "688a62", "BeretDark": "485f43"}], ["f0e2c8", {"Beret": "f3e6cd", "BeretDark": "cbb48c"}], ["8d7bb0", {"Beret": "9786ba", "BeretDark": "705f94"}]],
	"hat_sun": [["6f9fb0", {}], ["c9553d", {"SunBand": "cf5f47"}], ["6f8f45", {"SunBand": "7a9a4f", "WreathA": "f0a04a", "WreathB": "fbe3a0"}], ["d98fa0", {"Sun": "f6e9d2", "SunBand": "de97a7"}], ["5a4636", {"Sun": "b98f5c", "SunBand": "5a4636", "WreathA": "e0554a", "WreathB": "f6c654"}]],
	"hat_cowboy": [["8d5c38", {}], ["4a3a34", {"Hat": "54423b", "HatBandDark": "b8863f"}], ["d8bf94", {"Hat": "dcc49a", "HatBandDark": "8a4a30"}], ["8a3f38", {"Hat": "94473f", "HatBandDark": "3f2522"}], ["7a8a72", {"Hat": "84957b", "HatBandDark": "45513f"}]],
	"hat_helmet": [["2f2d3a", {}], ["7d2f35", {"Velvet": "85353b", "HelmetTrim": "3f2226"}], ["2f4a6b", {"Velvet": "35527a", "HelmetTrim": "1f2c40"}], ["3f6b4b", {"Velvet": "41704f", "HelmetTrim": "23382a"}], ["d8c7ac", {"Velvet": "dccbb0", "HelmetTrim": "8f6f4c"}]],
}
# Снаряжение и красота лошадей. kind: saddle, blanket, mane, head, coat, hair, shoes
const TACK := {
	"saddle_simple": {"kind": "saddle", "name": "Простое седло", "price": 0, "level": 2, "v": "9a5a2c", "about": "Подарок Архипа. С ним лошадь скачет галопом дольше"},
	"saddle_dark": {"kind": "saddle", "name": "Тёмное седло", "price": 90, "level": 2, "v": "4e3024", "about": ""},
	"saddle_white": {"kind": "saddle", "name": "Светлое седло", "price": 120, "level": 4, "v": "d8b98a", "about": ""},
	"saddle_race": {"kind": "saddle", "name": "Скаковое седло", "price": 240, "level": 7, "v": "2d2829", "about": "Чуть больше скорости"},
	"blanket_none": {"kind": "blanket", "name": "Без попоны", "price": 0, "level": 1, "v": "", "about": ""},
	"blanket_red": {"kind": "blanket", "name": "Попона «Терракота»", "price": 30, "level": 1, "v": "b5533c", "about": ""},
	"blanket_blue": {"kind": "blanket", "name": "Попона «Речная»", "price": 30, "level": 1, "v": "3f6c94", "about": ""},
	"blanket_gold": {"kind": "blanket", "name": "Попона «Горчица»", "price": 30, "level": 1, "v": "d39a34", "about": ""},
	"blanket_green": {"kind": "blanket", "name": "Попона «Лесная»", "price": 30, "level": 1, "v": "567a45", "about": ""},
	"blanket_lilac": {"kind": "blanket", "name": "Попона «Лаванда»", "price": 45, "level": 2, "v": "8d7bb0", "about": ""},
	"blanket_lake": {"kind": "blanket", "name": "Попона «Озеро»", "price": 0, "level": 1, "v": "5f97a0", "about": "Марта соткала её из синей нити, той самой", "gift": true},
	"blanket_birds": {"kind": "blanket", "name": "Попона «Две птицы»", "price": 0, "level": 1, "v": "c98a55", "about": "Одна птица ткалась давно, вторая этой осенью", "gift": true},
	"blanket_star": {"kind": "blanket", "name": "Попона «Звёздная ночь»", "price": 0, "level": 1, "v": "3c4a78", "about": "Синяя, как небо над лесом в ту ночь", "gift": true},
	"mane_long": {"kind": "mane", "name": "Длинная грива", "price": 0, "level": 1, "v": "long", "about": ""},
	"mane_short": {"kind": "mane", "name": "Короткая грива", "price": 40, "level": 1, "v": "short", "about": ""},
	"mane_braids": {"kind": "mane", "name": "Грива в косичках", "price": 70, "level": 2, "v": "braids", "about": ""},
	"mane_waves": {"kind": "mane", "name": "Волнистая грива", "price": 70, "level": 5, "v": "waves", "about": ""},
	"mane_balls": {"kind": "mane", "name": "Грива шариками", "price": 80, "level": 3, "v": "balls", "about": "Пушистые помпоны вдоль всей шеи"},
	"bridle_none": {"kind": "bridle", "name": "Без уздечки", "price": 0, "level": 1, "v": "", "about": "Лошадь и так тебя слушается"},
	"bridle_rope": {"kind": "bridle", "name": "Верёвочный недоуздок", "price": 20, "level": 1, "v": "rope", "about": "Мягкая верёвка с узелками, без повода"},
	"bridle_simple": {"kind": "bridle", "name": "Кожаная уздечка", "price": 0, "level": 2, "v": "simple", "about": "Идёт вместе с бабушкиным седлом"},
	"bridle_field": {"kind": "bridle", "name": "Полевая уздечка", "price": 90, "level": 4, "v": "field", "about": "Плетёный ремешок и ромашки у ушей"},
	"bridle_dress": {"kind": "bridle", "name": "Праздничная уздечка", "price": 180, "level": 6, "v": "dress", "about": "Бусины, звёздочка на лбу и кисточки"},
	"bridle_cap": {"kind": "bridle", "name": "Вышитая шапочка", "price": 320, "level": 8, "v": "cap", "about": "С чехольчиками для ушей. Для лошади, которая тебе верит"},
	"head_none": {"kind": "head", "name": "Без украшений", "price": 0, "level": 1, "v": "", "about": ""},
	"head_flowers": {"kind": "head", "name": "Цветы в гриву", "price": 25, "level": 1, "v": "flowers", "about": ""},
}
const COAT_PRICE := 60
const HAIR_PRICE := 25
const SHOES := {"price": 60, "level": 3}   # подковы: у кузницы Архипа, без них на скачки не пускают
# Долг за ранчо: шесть частей, и каждая что-то открывает
const DEBT := [150, 400, 700, 1000, 1300, 1700]
const NTH := ["первую", "вторую", "третью", "четвёртую", "пятую", "последнюю"]
const OPENS := ["чертежи хозяйства и новости у Архипа", "Речной кубок", "чертежи для занятий: печь, пруд, качели", "Кубок долины", "особенные лошади у Архипа", "земля твоя, и ждёт Большая скачка"]
const SHEET := [0, 1, 3] # с какой части долга открыт лист чертежей
const MARKET := 10 # столько одного товара в день Вера берёт по полной цене, дальше вполцены
# Кубки
const CUPS := [
	{"id": "village", "name": "Деревенский кубок", "level": 3, "debt": 0, "laps": 1, "pace": 8.6, "jumps": 4, "folk": 0, "prizes": [80, 45, 30, 20], "about": "Поворот змейкой по полю. Нужны седло и подковы"},
	{"id": "river", "name": "Речной кубок", "level": 6, "debt": 2, "laps": 1, "pace": 9.6, "jumps": 8, "folk": 0, "prizes": [160, 90, 55, 35], "about": "Лужи, брёвна и крутой разворот. Береги силы"},
	{"id": "valley", "name": "Кубок долины", "level": 9, "debt": 4, "laps": 1, "pace": 9.85, "jumps": 10, "folk": 8, "prizes": [300, 160, 90, 60], "about": "В обратную сторону, по грязи. Долгая, силы береги с начала"},
	{"id": "grand", "name": "Большая скачка", "level": 10, "debt": 6, "laps": 1, "pace": 10.85, "jumps": 20, "folk": 16, "prizes": [400, 220, 130, 80], "about": "Через всю долину: деревня, мост, сад, дикий луг и холм"},
]
const MAX_PLOTS := 24

var s := {}
var sun := 0.0            # видимое положение солнца, догоняет sun_goal
var sun_goal := 0.0
var _dirty := false
var _save_t := 0.0
var ranch := ""             # какое ранчо сейчас открыто
var _n := 0                # номер записи, растёт с каждым сохранением
var _bye: JavaScriptObject # браузер закрывает или прячет вкладку

func _ready() -> void:
	randomize()
	new_game(); Store.adopt()
	if Store.js(): _bye = JavaScriptBridge.create_callback(func(_a): if _dirty and s.get("started", false): save()); Store.js().bye(_bye)

func has_save() -> bool: return not Store.ranches().is_empty()

func new_game() -> void:
	ranch = ""; _n = 0
	s = {"ver": 1, "day": 1, "sun": 0.0, "coins": 30, "items": {"hay": 6, "apple": 2, "seed_carrot": 6, "seed_millet": 4},
		"me": {"name": "", "sex": "girl", "skin": 1, "eyes": 1, "hair": "long", "hair_color": 3, "freckles": true, "face": {}, "body": "overalls", "hat": "hat_none"},
		"wear": ["overalls", "hat_none"], "tack": ["blanket_none", "mane_long", "head_none", "bridle_none"], "debt_paid": 0, "econ": 2, "cups": {}, "fair": {"wait": 0, "day": 0, "paid": 0, "won": false},
		"horses": [], "next_id": 1, "active": 0, "plots": [], "built": {}, "quests": {}, "flags": {"fav2": 1, "lesson_asked": 1}, "dog": {}, "wild": [], "market": [], "started": false}
	for i in MAX_PLOTS: s.plots.append({"st": "weed" if i % 6 < 4 or i < 6 else "grass", "crop": "", "grow": 0, "wet": false})
	add_horse(make_horse("Рябинка", "bay", 0, {"sock_amount": 0.35, "blaze_amount": 0.7, "shape": {}, "eye": ""}))
	s.active = 1
	for w in [["Туман", "blue", 6, "2a262b"], ["Верба", "palomino", 4, "efe0bf"], ["Гроза", "black", 1, "2a262b"]]:
		var h := make_horse(w[0], w[1], 0, {"hair": w[3], "sock_amount": 0.2 * (w[2] % 3), "blaze_amount": 0.0}); h["need"] = 100 if w[0] == "Гроза" else 60; h.talent = WILD_TALENT[w[0]][0]; h.likes = WILD_TALENT[w[0]][1]; s.wild.append(h)
	restock_market()
	sun = 0.0; sun_goal = 0.0
	_dirty = false

func make_horse(n: String, coat: String, trust: int, look := {}) -> Dictionary:
	var l := {"coat": coat, "hair": "2a262b", "sock_amount": 0.0, "blaze_amount": 0.0, "patch_seed": float(randi() % 9), "saddle": "", "bridle": "", "blanket": "", "mane": "long", "head": "", "shoes": false, "shape": Shape.random(.5), "eye": Shape.random_eye()}
	for c in COATS:
		if c.id == coat: l.merge(c.v, true)
	l.merge(look, true)
	return {"id": 0, "name": n, "trust": trust, "level": 1, "xp": 0.0, "look": l, "petted": false, "groomed": false, "fed": false, "treats": 0, "speed": randf_range(0.96, 1.06), "with_me": false}

func add_horse(h: Dictionary) -> Dictionary:
	if not h.has("dirt"): h["dirt"] = .55 # с дороги
	h.id = int(s.next_id); s.next_id += 1
	s.horses.append(h)
	horses_changed.emit(); touch()
	return h

func horse(id: int) -> Dictionary:
	for h in s.horses:
		if int(h.id) == id: return h
	return {}

func capacity() -> int: return (7 if built("barn2") else 4) + (1 if flag("dymka") else 0)
func hearts(h: Dictionary) -> int: return clampi(int(h.trust) / 20, 0, 5)

func restock_market() -> void:
	var pool := [["Клевер", "chestnut", "b2602c", 90], ["Вьюга", "white", "efe0bf", 150], ["Гречка", "buckskin", "2a262b", 120], ["Ирис", "grey", "c9cdd6", 170], ["Пряник", "pinto", "efe0bf", 140], ["Зорька", "rose", "8f3446", 220], ["Домино", "dalmatian", "2a262b", 190]]
	var have := []
	for h in s.horses: have.append(h.name)
	pool = pool.filter(func(p): return not p[0] in have)
	var fresh := pool.filter(func(p): return not p[0] in s.get("sold", []))
	if fresh.size() >= 2: pool = fresh # проданная лошадь не появляется у Архипа снова
	pool.shuffle()
	s.market = []
	for p in pool.slice(0, 3):
		var h := make_horse(p[0], p[1], 20, {"hair": p[2], "blaze_amount": [0.0, 0.5, 0.8].pick_random(), "sock_amount": [0.0, 0.3, 0.7].pick_random()})
		h["price"] = p[3]; s.market.append(h)
	if int(s.debt_paid) >= 5 and s.market.size() > 0: # пятая часть долга: Архипу привозят лошадей с талантами
		for h in s.market.slice(0, 2): h.talent = ["wind", "deep", "frog", "jump", "sun"].pick_random(); h.price = int(h.price) + 110

# --- вещи ---
func prizes(i: int) -> Array: return CUPS[i].prizes if int(s.cups.get(CUPS[i].id, 0)) == 0 else CUPS[i].prizes.map(func(x): return ceili(x * .1) * 5)
func count(item: String) -> int: return int(s["items"].get(item, 0))
func give(item: String, n := 1, quiet := false) -> void:
	s["items"][item] = count(item) + n
	if n > 0 and not quiet: toast.emit("%s +%d" % [ITEMS[item].name, n], item)
	touch()
func take(item: String, n := 1) -> bool:
	if count(item) < n: return false
	s["items"][item] = count(item) - n
	touch(); return true
func earn(n: int) -> void:
	s.coins += n; Sound.play("coin"); toast.emit("+%d %s" % [n, UIKit.plural(n, "монета", "монеты", "монет")], "coin"); touch()
func pay(n: int) -> bool:
	if s.coins < n: return false
	s.coins -= n; Sound.play("coin"); touch(); return true

# --- лошади ---
# Талант бывает у диких лошадей, а у самой первой просыпается от большой дружбы. У Архипа лошади обычные.
const TALENTS := {
	"wind": {"name": "быстрые ноги", "about": "бежит быстрее других"},
	"deep": {"name": "глубокое дыхание", "about": "сил на рывок хватает дольше"},
	"frog": {"name": "любит лужи", "about": "вода и грязь её почти не тормозят"},
	"jump": {"name": "мягкие копыта", "about": "заденет барьер и почти не собьётся"},
	"nose": {"name": "тонкий нюх", "about": "по утрам приносит к крыльцу находку"},
	"sun": {"name": "солнечный нрав", "about": "рядом с ней и остальные доверяют быстрее"},
	"true": {"name": "верное сердце", "about": "ради тебя бежит чуть быстрее и дольше не устаёт"},
}
const WILD_TALENT := {"Туман": ["deep", "carrot"], "Верба": ["sun", "millet"], "Гроза": ["wind", "apple"]}
# кто приходит на дикий луг потом: имя, масть, грива, талант, любимое угощение
const NEWCOMERS := [["Искра", "chestnut", "b2602c", "jump", "carrot"], ["Капель", "grey", "c9cdd6", "frog", "apple"], ["Полынь", "blue", "2a262b", "nose", "millet"], ["Мальва", "rose", "8f3446", "sun", "apple"], ["Кувшинка", "dalmatian", "2a262b", "frog", "millet"], ["Осень", "pinto", "efe0bf", "deep", "carrot"], ["Черника", "black", "2a262b", "nose", "apple"], ["Стрелка", "buckskin", "2a262b", "wind", "millet"], ["Льдинка", "white", "efe0bf", "jump", "carrot"]]
var find_line := ""   # что лошадь с тонким нюхом принесла этим утром
func has_talent(h: Dictionary, t: String) -> bool: return h.get("talent", "") == t
func knack(h: Dictionary) -> String: return "" if h.get("talent", "") == "" else TALENTS[h.talent].name
func wild_left() -> int: return s.wild.filter(func(h): return WILD_TALENT.has(h.name)).size()
func _talents() -> void: # старые сохранения: дать таланты тем, кто пришёл с дикого луга
	for h in s.horses + s.wild:
		if WILD_TALENT.has(h.name) and not h.has("talent"): h.talent = WILD_TALENT[h.name][0]; h.likes = WILD_TALENT[h.name][1]
	for h in s.horses: _true_heart(h, false)
func _true_heart(h: Dictionary, tell := true) -> void:
	if int(h.id) != 1 or h.has("talent") or int(h.trust) < 100: return
	h.talent = "true"
	if tell: toast.emit.call_deferred("У тебя особенная лошадь. %s: верное сердце, ради тебя бежит чуть быстрее" % h.name, "star")
func _newcomer() -> void: # на дикий луг приходят новые лошади, по одной
	var met: Array = s.get("met", [])
	if s.wild.size() >= 2 or int(s.day) < int(s.get("next_wild", 0)): return
	var pool := NEWCOMERS.filter(func(w): return not w[0] in met)
	if pool.is_empty(): return
	var w: Array = pool[0]; met.append(w[0]); s.met = met; s.next_wild = int(s.day) + 3
	var h := make_horse(w[0], w[1], 0, {"hair": w[2], "sock_amount": [0.0, .3, .7].pick_random(), "blaze_amount": [0.0, .5].pick_random()})
	h.need = 130; h.talent = w[3]; h.likes = w[4]; s.wild.append(h); find_line = "На диком лугу появилась незнакомая лошадь"
func _farm() -> void: # что хозяйство сделало за ночь
	if built("mill"):
		var left := 12
		for i in s.plots.size():
			if left > 0 and s.plots[i].st == "plant" and int(s.plots[i].grow) < CROPS[s.plots[i].crop]: s.plots[i].wet = true; left -= 1; plot_changed.emit(i)
	if built("feeder"): for h in s.horses: h.trust = mini(100, int(h.trust) + 2)
	_yard_night()
func yard() -> Dictionary: # печь, прилавок, прудик, мойка: всё, что помнит двор
	if not s.has("yard"): s["yard"] = {}
	return s.yard
func _yard_night() -> void: # вчерашнее несобранное забирает Вера, на прилавке всё раскуплено
	var y := yard(); var n := 0; var who := []
	if built("hens"):
		var left: int = 3 - Array(y.get("eggs", [])).size() if y.get("laid", false) else 0
		if left > 0: n += left * int(ITEMS.egg.sell); who.append("яйца")
		y["laid"] = true; y["eggs"] = []
	if built("hives"):
		if y.get("honey", false): n += int(ITEMS.honey.sell); who.append("мёд")
		y["honey"] = int(s.day) % 3 == 0
	if n > 0: s.coins = int(s.coins) + n; toast.emit.call_deferred("Вера взяла %s: +%d %s" % [" и ".join(who), n, UIKit.plural(n, "монета", "монеты", "монет")], "coin")
	var sold := 0
	for q in y.get("stall", []): sold += ceili(float(ITEMS[q.it].sell) * 1.25) * int(q.n)
	if sold > 0: y["tin"] = int(y.get("tin", 0)) + sold; y["note"] = randi() % 8; toast.emit.call_deferred("Прилавок у ворот опустел. В жестянке что-то звенит", "stall")
	y["stall"] = []
	if not Dictionary(y.get("bake", {})).is_empty(): y.bake.t = 0.0
	for k in ["baked", "washed", "rides", "gifts", "ducks"]: y.erase(k)
func _morning_find() -> void:
	for h in s.horses:
		if has_talent(h, "sun"): for o in s.horses: if o != h: o.trust = mini(100, int(o.trust) + 3)
		if has_talent(h, "nose"):
			var it: Array = [["boards", 2, "две доски"], ["apple", 2, "два яблока"], ["seed_pumpkin", 1, "семена тыквы"], ["seed_sunflower", 1, "семена подсолнуха"], ["bone", 1, "косточку"]].pick_random()
			give(it[0], it[1]); find_line = "У крыльца находка: %s. Это %s постаралась" % [it[2].replace("косточку", "косточка"), h.name]
func add_trust(id: int, n: int) -> void:
	var h := horse(id)
	if h.is_empty(): return
	var was := hearts(h)
	h.trust = clampi(int(h.trust) + n, 0, 100); _true_heart(h)
	horse_changed.emit(id); touch()
	if hearts(h) > was:
		Sound.play("heart")
		toast.emit("%s доверяет тебе больше: %d из 5" % [h.name, hearts(h)], "heart")
func set_look(id: int, look: Dictionary) -> void:
	var h := horse(id)
	if h.is_empty(): return
	h.look.merge(look, true); horse_changed.emit(id); touch()
# лошадь растёт от дел с ней: уровень даёт скорость, силы и доступ к снаряжению
func need_xp(level: int) -> float: return 24.0 + 24.0 * level + 5.0 * level * level
func add_xp(id: int, n: float) -> void:
	var h := horse(id)
	if h.is_empty(): return
	h.xp = float(h.get("xp", 0)) + n; _dirty = true
	if int(h.level) < 10 and h.xp >= need_xp(int(h.level)):
		h.xp -= need_xp(int(h.level)); h.level = int(h.level) + 1
		Sound.play("quest_done"); toast.emit("%s: уровень %d" % [h.name, h.level], "horseshoe")
		level_up.emit(id, int(h.level)); horse_changed.emit(id); touch()
# --- магазин ---
func owns(id: String) -> bool: return id in s.wear or id in s.tack
func buy_wear(id: String) -> bool:
	if owns(id): return true
	if not pay(WEAR[id].price): return false
	s.wear.append(id); return true
func put_on(id: String) -> void:
	s.me[WEAR[id].slot] = id; hero_changed.emit(); touch()
func wear_col(id: String, me: Dictionary = {}) -> int: return clampi(int((me if not me.is_empty() else s.me).get("cols", {}).get(id, 0)), 0, maxi(0, WEAR_COLS.get(id, []).size() - 1))
func dye(id: String, k: int) -> void: # цвет купленной вещи меняется сколько угодно раз
	if not s.me.has("cols"): s.me.cols = {}
	s.me.cols[id] = k; hero_changed.emit(); touch()
func buy_tack(id: String) -> bool:
	if owns(id): return true
	if not pay(TACK[id].price): return false
	s.tack.append(id); return true
func bridle_color(horse_id: int, hex: String) -> void: set_look(horse_id, {"bridle_color": hex})
func tack_on(horse_id: int, id: String) -> String: # "" или причина отказа
	var t: Dictionary = TACK[id]; var h := horse(horse_id)
	if int(h.level) < t.level: return "Нужен %d уровень лошади" % t.level
	var l := {t.kind: t.v}; if t.kind == "bridle" and h.look.get("bridle", "") != t.v: l["bridle_color"] = Look.BRIDLES.get(t.v, "7a4526") # у новой уздечки сначала её родной цвет
	set_look(horse_id, l); return ""
func buy_shoes(horse_id: int) -> String:
	var h := horse(horse_id)
	if h.look.shoes: return "Подковы уже есть"
	if int(h.level) < SHOES.level: return "Нужен %d уровень лошади" % SHOES.level
	if not pay(SHOES.price): return "Пока не хватает монет"
	set_look(horse_id, {"shoes": true}); return ""
func buy_coat(horse_id: int, coat_id: String) -> bool:
	if horse(horse_id).look.coat == coat_id: return true
	if not pay(COAT_PRICE): return false
	for c in COATS:
		if c.id == coat_id: var l: Dictionary = c.v.duplicate(); l.coat = coat_id; set_look(horse_id, l)
	return true
func buy_hair(horse_id: int, hex: String) -> bool:
	if horse(horse_id).look.hair == hex: return true
	if not pay(HAIR_PRICE): return false
	set_look(horse_id, {"hair": hex}); return true
# --- долг и кубки ---
func debt_left() -> int:
	var n := 0
	for i in range(int(s.debt_paid), DEBT.size()): n += DEBT[i]
	return n
func debt_free() -> bool: return int(s.debt_paid) >= DEBT.size() # долга нет
func sheet_open(p: int) -> bool: return int(s.debt_paid) >= SHEET[p] or BUILDS.keys().slice(p * 6, p * 6 + 6).any(built)
func stories() -> int: # сколько историй соседей прожито
	var n := 0
	for k in s.flags: if str(k).begins_with("ch_"): n += int(s.flags[k])
	return n
func folk_ok(i: int) -> bool: return flag("vouched_%d" % i) or stories() >= int(CUPS[i].folk)
# Вера берёт по полной цене десяток одного товара в день: выгоднее растить разное, чем одну морковь
func market_left(k: String) -> int: var f: Dictionary = s.get("sold_day", {}); return MARKET - int(f.get(k, 0)) if int(f.get("day", 0)) == int(s.day) else MARKET
func sell_one(k: String) -> int: return ITEMS[k].sell if market_left(k) > 0 else ceili(ITEMS[k].sell * .5)
func sell_sum(k: String, n: int) -> int: var full := clampi(market_left(k), 0, n); return full * int(ITEMS[k].sell) + (n - full) * ceili(ITEMS[k].sell * .5)
func sell(k: String, n: int) -> void:
	var got := sell_sum(k, n)
	if not take(k, n): return
	var f: Dictionary = s.get("sold_day", {}); if int(f.get("day", 0)) != int(s.day): f = {"day": int(s.day)}
	f[k] = int(f.get(k, 0)) + n; s["sold_day"] = f; s.coins += got; Sound.play("coin"); touch()
func next_debt() -> int: return DEBT[int(s.debt_paid)] if int(s.debt_paid) < DEBT.size() else 0
func pay_debt() -> bool:
	if next_debt() == 0 or not pay(next_debt()): return false
	s.debt_paid = int(s.debt_paid) + 1; Sound.play("quest_done"); touch(); return true
func cup_needs(i: int, horse_id: int) -> Array: # всё, чего не хватает для кубка, коротко
	var c: Dictionary = CUPS[i]; var h := horse(horse_id); var r := []
	if h.is_empty(): return ["приезжай верхом"]
	if h.look.saddle == "": r.append("седло")
	if not h.look.shoes: r.append("подковы")
	if int(h.level) < c.level: r.append("%d уровень лошади" % c.level)
	if int(s.debt_paid) < c.debt: r.append("%s часть долга" % NTH[c.debt - 1])
	if i > 0 and int(s.cups.get(CUPS[i - 1].id, 0)) == 0: r.append("победа: %s" % CUPS[i - 1].name)
	if not saga_ok(i): r.append("глава «%s»" % SagaText.ALL[saga_at(i)].name)
	if not folk_ok(i): r.append("истории соседей: %d из %d" % [stories(), c.folk])
	return r
func saga_at(i: int) -> int: # глава главной истории, в которой едут этот кубок
	for c in SagaText.ALL.size(): if SagaText.ALL[c].steps.any(func(q): return q.k == "cup" and q.i == i): return c
	return -1
func saga_ok(i: int) -> bool: # кубок либо уже взят, либо история до него дошла
	var c := saga_at(i); var g := int(s.flags.get("sg", 0))
	if c < 0 or int(s.cups.get(CUPS[i].id, 0)) > 0 or g > c or i < int(s.flags.get("cup_free", 0)): return true
	return g == c and int(s.flags.get("ss", 0)) > SagaText.ALL[c].steps.map(func(q): return q.k == "cup").find(true)
func cup_blocker(i: int, horse_id: int) -> String: # "" значит можно
	var r := cup_needs(i, horse_id)
	if r.is_empty(): return ""
	return "Приезжай верхом" if r[0] == "приезжай верхом" else "Нужно: " + ", ".join(r)
func cup_short(i: int, horse_id: int, n := 2) -> String: # на афишу: ближайшее, что можно сделать
	var r := cup_needs(i, horse_id); if r.is_empty() or r[0] == "приезжай верхом": return cup_blocker(i, horse_id)
	r = r.map(func(x): return "прошлый кубок" if str(x).begins_with("победа: ") else x); n = mini(n, r.size())
	while n > 1 and ", ".join(r.slice(0, n)).length() > 30: n -= 1
	return "Нужно: " + ", ".join(r.slice(0, n)) + (" и ещё %d" % (r.size() - n) if r.size() > n else "")
# --- день скачек ---
# Скачки раз в три дня и ждут, пока в них не поучаствуешь: пропустить нельзя. В сам день можно пробовать до победы,
# платят один раз за лучший результат. Между скачками та же трасса для тренировки.
const FAIR_GAP := 3
const LIVED := .3 # проспанное утро скачки не приближает
func fair_open() -> bool: return int(s.fair.wait) == 0 or (int(s.fair.day) == int(s.day) and not s.fair.won)
func fair_when() -> String:
	if fair_open(): return "сегодня"
	var n := int(s.fair.wait); return "завтра" if n == 1 else "через %d дня" % n
func fair_pay(i: int, place: int) -> int: # сколько монет за этот заезд
	var f: Dictionary = s.fair; var p: int = prizes(i)[place - 1]
	if int(f.day) != int(s.day): f.day = int(s.day); f.paid = 0; f.won = false
	var n := maxi(0, p - int(f.paid)); f.paid = maxi(p, int(f.paid)); f.wait = FAIR_GAP; f.won = place == 1
	return n
func can_train(horse_id: int) -> String:
	var h := horse(horse_id)
	if h.is_empty(): return "Приезжай верхом"
	if h.look.saddle == "": return "Нужно седло"
	return "" if h.look.shoes else "Нужны подковы"
func rename(id: int, n: String) -> void:
	var h := horse(id)
	if h.is_empty() or n.strip_edges() == "": return
	h.name = n.strip_edges().left(16); horse_changed.emit(id); touch()
func buy_horse(i: int) -> String: # "" если всё хорошо, иначе причина
	if i >= s.market.size(): return "Её уже забрали"
	if s.horses.size() >= capacity(): return "Нужно ещё место в сарае"
	if not pay(int(s.market[i].price)): return "Пока не хватает монет"
	var h: Dictionary = s.market[i]; s.market.remove_at(i)
	h.with_me = false # дорогу к ранчо найдёт сама
	add_horse(h); deed(0.08); return ""

# цена растёт с уровнем и доверием; купить и сразу продать всегда в убыток
func sell_price(h: Dictionary) -> int: return int(float(h.get("price", 80)) * .6) + (int(h.level) - 1) * 24 + hearts(h) * 4 + (30 if h.get("talent", "") != "" else 0) + (int(SHOES.price * .5) if h.look.shoes else 0)
func can_sell(h: Dictionary) -> bool: return int(h.id) != int(s.active) and not Tales.is_foal(h)
func sell_horse(id: int) -> int: # сколько заплатили, 0: нельзя
	var h := horse(id)
	if h.is_empty() or not can_sell(h): return 0
	var c := sell_price(h); s.horses.erase(h); s["sold"] = s.get("sold", []) + [h.name]; s.coins += c
	Sound.play("coin"); horses_changed.emit(); touch(); return c

# --- стройка ---
func built(id: String) -> bool: return bool(s.built.get(id, false))
func can_build(id: String) -> bool: return not built(id) and sheet_open(BUILDS.keys().find(id) / 6) and count("boards") >= BUILDS[id].boards and s.coins >= BUILDS[id].coins
func build(id: String) -> bool:
	if not can_build(id): return false
	take("boards", BUILDS[id].boards)
	if BUILDS[id].coins > 0: pay(BUILDS[id].coins)
	s.built[id] = true
	add_xp(int(s.active), 15); built_changed.emit(id); deed(0.10); return true

# --- задания: 0 нет, 1 взято, 2 выполнено ---
func quest(id: String) -> int: return int(s.quests.get(id, 0))
func set_quest(id: String, v: int) -> void:
	if quest(id) == v: return
	s.quests[id] = v
	if v == 2: Sound.play("quest_done"); deed(0.09)
	elif v == 1: Sound.play("page_turn")
	quest_changed.emit(id); touch()
func flag(k: String) -> bool: return bool(s.flags.get(k, false))
func set_flag(k: String, v := true) -> void: s.flags[k] = v; touch()

# --- день: солнце двигают дела, а не часы ---
func deed(w: float) -> void:
	var was := is_evening(); sun_goal = minf(1.0, sun_goal + w); s.sun = sun_goal; touch()
	if is_evening() and not was: evening.emit()
func is_evening() -> bool: return sun_goal >= 0.72
func lived() -> bool: return sun_goal - float(s.flags.get("rested", 0.0)) >= LIVED
func rested(from: float, to: float) -> void: # отдых подвигает солнце, но не считается прожитым днём для скачек
	var was := from >= .72; sun = to; sun_goal = to; s.sun = to; s.flags["rested"] = float(s.flags.get("rested", 0.0)) + to - from; touch()
	if is_evening() and not was: evening.emit()
func next_day() -> void:
	if int(s.fair.wait) > 0 and (sun_goal - float(s.flags.get("rested", 0.0)) >= LIVED or flag("raced")): s.fair.wait = int(s.fair.wait) - 1
	s.day += 1; sun = 0.0; sun_goal = 0.0; s.sun = 0.0
	for i in s.plots.size():
		var p: Dictionary = s.plots[i]
		if p.st == "plant" and p.wet: p.grow = int(p.grow) + 1
		p.wet = false
		if p.st == "grass" and randf() < 0.06: p.st = "weed"
		plot_changed.emit(i)
	s.flags.erase("crows")
	# вороны шалят, пока нет пугала: одна грядка может отстать, но не пропасть
	if not built("scarecrow"):
		var c := []
		for i in s.plots.size():
			if s.plots[i].st == "plant" and int(s.plots[i].grow) > 0 and int(s.plots[i].grow) < CROPS[s.plots[i].crop]: c.append(i)
		if c.size() > 2:
			var i: int = c.pick_random(); s.plots[i].grow -= 1; plot_changed.emit(i); set_flag("crows")
	for h in s.horses: soil(h, randf_range(.02, .05)) # ночь на сене
	for h in s.horses: h.petted = false; h.groomed = false; h.fed = false; h.treats = 0; h.with_me = false
	for h in s.wild: h.treats = 0; h.petted = false
	_farm(); find_line = ""; _morning_find(); _newcomer()
	if not s.dog.is_empty(): s.dog.petted = false; s.dog.fed = false
	for k in ["rested", "apples_picked", "raced", "trained", "boards_found"]: s.flags.erase(k)
	if int(s.day) % 2 == 1: restock_market()
	horses_changed.emit(); changed.emit(); sun_moved.emit(0.0); day_started.emit(s.day)
	save(); Store.backup(ranch, record(), "day") # копия каждое утро

# --- грязь: пыль дорог, ночь на сене, лужи на скачках. Щётка всё убирает
const DIRTY := .3
func dirt(h: Dictionary) -> float: return float(h.get("dirt", 0.0))
func soil(h: Dictionary, d: float) -> void:
	var was := dirt(h); h["dirt"] = clampf(was + d, 0, 1)
	if was < .5 and dirt(h) >= .5: toast.emit("%s в пыли по самые бока. Пора почистить" % h.name, "brush")
func touch() -> void:
	_dirty = true; changed.emit()

func _process(dt: float) -> void:
	if absf(sun - sun_goal) > 0.0005:
		sun = move_toward(sun, sun_goal, dt * maxf(0.012, absf(sun - sun_goal) * 0.35))
		sun_moved.emit(sun)
	_save_t += dt
	if _dirty and _save_t > 5.0 and s.started: save()

func version() -> String: return str(ProjectSettings.get_setting("application/config/version", ""))
func save() -> void:
	_save_t = 0.0; _dirty = false
	if ranch == "": ranch = Store.fresh(); _n = 0
	else:
		var was := Store.read(ranch) # это же ранчо сохранили из другого окна: ту запись уберём в копии
		if not was.is_empty() and int(was.n) != _n: Store.backup(ranch, was, "window"); _n = maxi(_n, int(was.n))
	_n += 1; Store.put(ranch, JSON.stringify({"n": _n, "at": Store.now(), "ver": version(), "s": s}))
func record() -> Dictionary: return {"n": _n, "at": Store.now(), "ver": version(), "s": s}
func load_game(id := "", copy := "") -> bool: # без номера: последнее ранчо; copy: вернуться к копии
	if id == "":
		var all := Store.ranches()
		if all.is_empty(): return false
		id = all[0].id
	var cur := Store.read(id); var d := Store.read(copy) if copy != "" else cur
	if d.is_empty(): # запись испорчена: берём последнюю целую копию
		var c := Store.copies(id)
		if c.is_empty(): return false
		d = c[0]; toast.emit.call_deferred("Запись не открылась, взята резервная копия: день %d" % int(d.s.day), "book")
	elif copy != "" and not cur.is_empty(): Store.backup(id, cur, "back")
	elif d.ver != version(): Store.backup(id, d, "update") # игра обновилась: прежнее состояние остаётся в копиях
	var n := maxi(int(d.n), int(cur.get("n", 0)))
	new_game(); ranch = id; _n = n; s.merge(d.s, true); _econ(d.s); _retire(); _talents(); _favourite()
	for h in s.horses: if not h.has("dirt"): h["dirt"] = .48
	if s.plots.size() < MAX_PLOTS: for i in MAX_PLOTS - s.plots.size(): s.plots.append({"st": "grass", "crop": "", "grow": 0, "wet": false})
	sun = float(s.sun); sun_goal = sun
	horses_changed.emit(); changed.emit(); sun_moved.emit(sun)
	for i in s.plots.size(): plot_changed.emit(i)
	for b in s.built: built_changed.emit(b)
	return true
func _econ(old: Dictionary) -> void: # раньше долг был из трёх частей: внесённое не пропадает, открытое остаётся открытым
	if old.has("econ"): return
	s["econ"] = 2; s.debt_paid = [0, 2, 4, 6][clampi(int(old.get("debt_paid", 0)), 0, 3)]
	if int(old.get("debt_paid", 0)) >= 2: s.flags["vouched_2"] = true
	if flag("grand_ask") or int(s.cups.get("grand", 0)) > 0: s.flags["vouched_3"] = true
func _favourite() -> void: # раньше любимицей становилась любая лошадь, на которую сели: вернуть ту, что под седлом и с подковами
	if s.flags.has("fav2"): return
	s.flags["fav2"] = 1; var a := horse(int(s.active)); var ready := func(h): return h.look.get("saddle", "") != "" and h.look.get("shoes", false)
	if a.is_empty() or ready.call(a): return
	var best := {}
	for h in s.horses: if ready.call(h) and (best.is_empty() or int(h.level) > int(best.level)): best = h
	if best.is_empty(): return
	s.active = int(best.id); toast.emit.call_deferred("%s снова твоя любимица. Выбрать другую можно в блокноте, раздел «Табун»" % best.name, "star")
const RETIRED := {"tree": 200, "winter": 160, "hat_star": 60, "hat_santa": 50, "blanket_winter": 90, "head_antlers": 80}
func _retire() -> void: # снятые с продажи вещи из старых сохранений: снять, убрать, вернуть монеты
	var back := 0
	for list in [s.wear, s.tack]:
		for k in list.duplicate(): if RETIRED.has(k): list.erase(k); back += RETIRED[k]
	if not s.flags.has("hair2"): # коса с красной резинкой больше не причёска по умолчанию
		if s.me.get("sex", "girl") == "girl" and s.me.get("hair", "") == "braid": s.me.hair = "long"
		s.flags["hair2"] = 1
	if not WEAR.has(s.me.get("body", "")): s.me.body = "overalls"
	if not WEAR.has(s.me.get("hat", "")): s.me.hat = "hat_none"
	for h in s.horses + s.wild + s.market:
		if h.look.get("blanket", "") == "winter": h.look.blanket = ""
		if h.look.get("head", "") == "antlers": h.look.head = ""
	# уздечка раньше шла вместе с седлом, теперь это своя вещь: у кого было седло, у того простая уздечка в цвет
	if not "bridle_none" in s.tack: s.tack.append("bridle_none")
	if "saddle_simple" in s.tack and not "bridle_simple" in s.tack: s.tack.append("bridle_simple")
	for h in s.horses + s.wild + s.market:
		if not h.look.has("bridle"):
			var sd: String = h.look.get("saddle", ""); h.look.bridle = "simple" if sd != "" else ""
			if sd != "": h.look.bridle_color = sd
	if back > 0: s.coins = int(s.coins) + back; (func(): toast.emit("Зимняя коллекция ушла из лавки. Монеты вернулись: %d" % back, "star")).call_deferred()
func wear_info(k: String) -> Dictionary: # у мальчика летний наряд другой: рубашка со штанами
	var d: Dictionary = WEAR[k].merged({"icon": k if k != "hat_none" else "none"})
	if k == "dress" and s.me.get("sex", "girl") == "boy": d.merge({"name": "Льняная рубашка", "about": "Лёгкая, со шнуровкой. К ней светлые штаны", "icon": "shirt"}, true)
	if k == "skirt" and s.me.get("sex", "girl") == "boy": d.merge({"name": "Шорты с подтяжками", "about": "Коленкам свободно, подтяжкам виднее", "icon": "skirt_b"}, true)
	if k == "folk" and s.me.get("sex", "girl") == "boy": d.merge({"name": "Вышитая рубаха", "about": "Ромашки по подолу вышиты вручную", "icon": "folk_b"}, true)
	return d
func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST or w == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if _dirty and s.get("started", false): save()
