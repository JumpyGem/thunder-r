extends SceneTree
func _init() -> void:
	await process_frame
	var s: Dictionary = root.get_node("W").sites[0]
	for k in ["containers", "court", "tents", "obstacle", "parade", "fuel", "watertower", "supply"]: print(k, " ", s.props.filter(func(x): return x.k == k).slice(0, 4).map(func(x): return [x.lp, int(rad_to_deg(x.rot))]))
	quit()
