extends SceneTree
func _init() -> void:
	await process_frame
	var w = root.get_node("W"); var B = load("res://scripts/buildings.gd")
	var t := Time.get_ticks_msec(); print("boot total ", t)
	for i in 1: for s in w.sites.slice(0, 1):
		t = Time.get_ticks_msec(); w._site_graph(s); print("graph ", Time.get_ticks_msec() - t)
		t = Time.get_ticks_msec(); w._fill_base({"q": 0, "streets": []}, [], 0); print("fill ", Time.get_ticks_msec() - t)
		t = Time.get_ticks_msec(); w._street_grid(s); print("grid ", Time.get_ticks_msec() - t)
		t = Time.get_ticks_msec(); for b in s.buildings: w._on_street(s, b.front)
		print("onstreet ", Time.get_ticks_msec() - t, " streets ", s.streets.size(), " b ", s.buildings.size())
		t = Time.get_ticks_msec(); w.nav.clear(); w._build_nav(); print("nav ", Time.get_ticks_msec() - t)
	B.cache.clear(); t = Time.get_ticks_msec()
	for f in 5: for ty in ["house", "house_l", "office", "barracks", "storehouse", "classroom", "garage", "rec"]: for v in 5: B.get_kit(ty, f, v)
	print("kits ", Time.get_ticks_msec() - t)
	quit()
