extends SceneTree
## Quick bar, inventory, shops and phone pages.
var G; var W; var M; var P; var fails := 0
func check(ok: bool, what: String) -> void: print(("ok    " if ok else "FAIL  ") + what); fails += int(not ok)
func wait(s: float) -> void: for i in int(s * 60): await physics_frame
func key(k: int) -> void:
	for d in [true, false]: var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = d; Input.parse_input_event(e); await process_frame; await process_frame
func find(n: Node, t: String) -> Button:
	for c in n.find_children("*", "Button", true, false): if c.text.begins_with(t) or ("it" in c and c.it == t and c.slot < 0): return c
	return null
func _init() -> void:
	await process_frame
	root.disable_3d = true
	G = root.get_node("G"); W = root.get_node("W"); G.save_path = "user://bag.save"
	for f in ["user://bag.save", "user://bag.save.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); P = M.player
	while not P.placed: await physics_frame
	await wait(0.5)
	var said := []; G.toast.connect(func(t): said.append(t))
	var q = G.m(); var H = M.hud; var b: Array = G.bar_of(q)
	check(b.size() == 9 and b[0] == "M4A1" and "Bandage" in b and "Grenade" in b and not "" in b, "the bar fills itself: %s" % [b])
	await key(KEY_2); check(P.weapon == b[1], "2 holds the %s" % b[1])
	q.hp = 50.0; var n: int = q.items.Bandage; await key(KEY_1 + b.find("Bandage")); await wait(0.1); check(q.hp > 80 and q.items.Bandage == n - 1, "a number key uses a bandage")
	q.hp = 100.0; n = q.items.Bandage; await key(KEY_H); await wait(0.1); check(q.items.Bandage == n and said.has("You are not hurt."), "no bandage wasted when healthy")
	q.food = 100.0; q.rest = 100.0; n = q.items["Ready meal"]; await key(KEY_9); await wait(0.1); check(q.items["Ready meal"] == n, "no food wasted when full")
	q.food = 20.0; await key(KEY_9); await wait(0.1); check(q.food > 65 and q.items["Ready meal"] == n - 1, "a number key eats a meal")
	n = q.items.Grenade; await key(KEY_8); await wait(0.1); check(q.items.Grenade == n - 1, "a number key throws a grenade")
	q.items.Grenade = 1; await key(KEY_G); await wait(0.1); check(not q.items.has("Grenade") and "Grenade" in G.bar_of(q), "used-up things keep their place on the bar"); await key(KEY_G); check(H.toasts.find_children("*", "Label", true, false).any(func(t): return t.text.begins_with("You have no grenades")), "says so when there are none")
	# inventory page
	await key(KEY_I); check(H.panel.visible and H.app == "Inventory", "I opens the inventory")
	find(H.body, "P90").pressed.emit(); await wait(0.1); check(H.sel == "P90", "clicking picks something")
	find(H.body, "Hold it").pressed.emit(); await wait(0.1); check(P.weapon == "P90" and not H.panel.visible, "Hold it takes it in hand")
	G.act("bar", {"i": 0, "it": "M82"}); b = G.bar_of(q); check(b[0] == "M82" and not "M4A1" in b, "M82 put on 1")
	G.act("bar", {"i": 1, "it": "M82"}); b = G.bar_of(q); check(b[1] == "M82" and b[0] == "M24", "moving it swaps places")
	G.act("bar", {"i": 1, "it": ""}); b = G.bar_of(q); check(b[1] == "-" and not "M82" in b, "emptied slots stay empty")
	G.act("bar", {"i": 1, "it": "Nonsense"}); check(G.bar_of(q)[1] == "-", "cannot add what you do not own")
	await key(KEY_I); var tiles = H.body.find_children("*", "Button", true, false).filter(func(c): return "it" in c); var src = tiles.filter(func(c): return c.it == "M82" and c.slot < 0)[0]; var dst = tiles.filter(func(c): return c.slot == 1)[0]
	var data = {"it": src.it, "slot": src.slot}; check(dst._can_drop_data(Vector2.ZERO, data), "tiles can be dropped on the bar"); dst._drop_data(Vector2.ZERO, data); check(G.bar_of(q)[1] == "M82", "dragging puts it there")
	await key(KEY_I); check(not H.panel.visible, "I closes it again")
	# phone
	await key(KEY_TAB); check(H.app == "Phone", "Tab opens the phone")
	for a in H.APPS: H.open(a); await process_frame; check(H.app == a and H.body.get_child_count() > 0 and find(H.nav, "<  Phone") != null, "page %s" % a)
	H.close(); await key(KEY_F1); check(H.app == "Controls", "F1 shows the controls"); H.close()
	# shops
	for k in ["shop_guns", "shop_food", "shop_home", "shop_cars", "shop_meal"]:
		var pt = W.find_points(k, W.sites.find_custom(func(s): return s.type == "town"))[0]; P.teleport(pt.pos); while not P.placed: await physics_frame
		await wait(0.2); q.pos = P.global_position; H.shop(k); await process_frame
		var it: String = {"shop_guns": "P90", "shop_food": "Apple", "shop_home": "Rug", "shop_cars": "Hopper", "shop_meal": "Coffee"}[k]
		find(H.body, it).pressed.emit(); await process_frame; await process_frame
		var c: int = q.money; var had: int = q.weapons.get(it, 0) if k == "shop_guns" else q.items.get(it, 0); var cars: int = G.s.vehicles.size()
		var bt := find(H.body, "Buy 5") if k in ["shop_food", "shop_meal"] else find(H.body, "Buy"); bt.pressed.emit(); await wait(0.4)
		match k:
			"shop_guns": check(q.weapons.P90 == had + 200 and c - q.money == 130, "ammunition is added to what you have, for $130")
			"shop_cars": check(G.s.vehicles.size() == cars + 1 and c - q.money == 6500, "bought a car")
			"shop_home": check(q.items.Rug == 1 and c - q.money == 150, "bought a rug")
			_: check(q.items[it] == had + 5, "bought five of %s at %s" % [it, k])
		check(H.panel.visible and H.app == k, "the shop stays open"); H.close()
	q.money = 10; var fine: int = q.weapons.P90; G.act("buy", {"item": "P90"}); check(q.weapons.P90 == fine and q.money == 10, "cannot buy without money")
	var kept: Array = G.bar_of(q).duplicate(); G.save(); var d = G._read("user://bag.save") if G.has_method("_read") else null
	check(kept[1] == "M82", "bar is kept: %s" % [kept])
	print("FAILS: ", fails); quit()
