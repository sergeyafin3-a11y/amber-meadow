class_name RaceStart
# Начало перед первыми скачками: третий день, дружба с лошадью, седло и подковы. Взято из честного прохождения.
static func apply() -> void: # поверх Game.new_game()
	var s: Dictionary = Game.s; s.day = 3; s.coins = 90
	s.items = {"hay": 9, "apple": 6, "carrot": 2, "seed_carrot": 3, "seed_millet": 2, "seed_sunflower": 3, "boards": 1}
	s.quests = {"apples": 2, "goat": 2}; s.tack = ["blanket_none", "mane_long", "head_none", "saddle_simple", "bridle_none", "bridle_simple"]
	s.flags = {"fav2": 1, "lesson_asked": 1, "lesson": 0, "race_start": true}
	for k in ["m_pet", "m_feed", "m_ride", "m_vera", "m_plant", "h_move", "h_run", "h_whistle", "h_gallop", "tip_bare", "seen_crows"]: s.flags[k] = true
	var h: Dictionary = Game.horse(1); h.level = 3; h.xp = 22.0; h.trust = 78; h.look.saddle = Game.TACK.saddle_simple.v; h.look.shoes = true; h.look.bridle = "simple"
	for i in 10: s.plots[i] = {"st": "plant", "crop": "carrot" if i < 6 else "millet", "grow": 1 if i < 6 else 0, "wet": false}
	Game.restock_market()
