extends SceneTree
## How people stand, walk and run, one frame of the step at a time, in the real world's light: godot -s tests/moves.gd -- outfolder [row...]   Rows: stand walk run face aim
const ROWS := ["stand", "walk", "run", "face", "aim", "kit"]
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); var out: String = a[0]; var want := a.slice(1) if a.size() > 1 else PackedStringArray(ROWS); var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://mv%d.save" % OS.get_process_id(); root.size = Vector2i(1920, 900); change_scene_to_file("res://main.tscn"); for i in 5: await process_frame
	var M = current_scene; root.disable_3d = true; G.host_world(false); G.s.hour = 9.5; G.s.weather = 0; var P = M.player
	for i in 1500: await physics_frame; if P.placed: break
	P.teleport(Vector3(-900, 0, 860)); for i in 1500: await physics_frame; if P.placed: break
	root.disable_3d = false; Engine.max_fps = 60; M.hud.visible = false; load("res://scripts/look.gd").quality = 2; load("res://scripts/look.gd").apply(root, M.scenery); P.set_process(false); P.set_physics_process(false)
	var PP = load("res://scripts/person.gd"); var sun: Vector3 = M.scenery.sun.global_basis.z; var fw := Vector3(sun.x, 0, sun.z).normalized().rotated(Vector3.UP, 0.6); var side := fw.cross(Vector3.UP); var at: Vector3 = P.global_position - fw * 8.0
	var cam := Camera3D.new(); M.add_child(cam); cam.near = 0.05
	var looks := [{"body": "man", "style": "fade", "hat": "none", "gear": [], "skin": "a9714b", "wear": "civ"}, {"body": "woman", "style": "ponytail", "hat": "none", "gear": [], "skin": "e0b08c", "wear": "civ"}, {"body": "man", "style": "short", "hat": "none", "gear": ["vest", "belt", "gloves"], "build": "athletic", "skin": "d9a684"}, {"body": "woman", "style": "longcurly", "hat": "none", "gear": ["belt"], "build": "slim", "skin": "7a4b32"}, {"body": "man", "style": "crop", "gear": ["helmet", "vest", "belt", "gloves", "boots"], "skin": "c08a68"}, {"body": "man", "style": "short", "beard": "full", "hat": "none", "gear": [], "build": "heavy", "skin": "e3b593", "wear": "civ"}]
	for row in want:
		var ps := []; var n := 6 if not row in ["face", "kit"] else 4
		for i in n:
			var p = PP.new(); M.add_child(p); var l: Dictionary = looks[i if row in ["stand", "face"] else (0 if row == "walk" else 2 if row == "run" else i)].duplicate(); p.setup("mv%s%d" % [row, i], 0 if row != "kit" else i, 0, 0, "", l if row != "kit" else {"body": "man", "build": "average", "tall": 1.0, "style": "crop", "skin": "c98f6b", "hat": "helmet", "gear": ["vest", "belt", "knees", "gloves", "scarf", "headset", "holster", "pack"] + [["goggles", "mask"], ["nvg", "mask"], ["goggles"], []][i]})
			var gap := 0.62 if row == "face" else (0.95 if row == "kit" else 1.15); var q := at + side * (i - (n - 1) / 2.0) * gap; q.y = W.height(Vector2(q.x, q.z)); var yaw := atan2(-fw.x, -fw.z)
			if row in ["walk", "run"]: yaw += PI / 2
			elif row == "face": yaw += [0.0, 0.45, -0.3, 0.9][i]
			elif row == "stand": yaw += [0.0, 0.5, -0.4, 1.57, 0.3, -0.7][i]
			p.place(q, yaw); p.anim = {"stand": 0, "face": 0, "walk": PP.WALK, "run": PP.RUN, "aim": PP.AIM, "kit": 0}[row]; p.set_process(false); ps.append(p)
			var armed: bool = row in ["aim", "run", "kit"]; if p.parts.has("gun") and not armed: p.parts.gun.queue_free(); p.parts.erase("gun")
			var speed: float = {"walk": 1.5, "run": 5.0}.get(row, 0.0); for f in 120: p.pose(1 / 60.0, speed / 60.0)
			if speed > 0: # one sixth of a stride further on than the last
				var goal := i * TAU / 6.0; for f in 400: p.pose(1 / 240.0, speed / 240.0); if absf(angle_difference(p.phase, goal)) < 0.06: break
		var mid := at; mid.y = W.height(Vector2(at.x, at.z)); cam.fov = 24.0 if row == "face" else 30.0; var d := 2.6 if row == "face" else (4.0 if row == "kit" else 7.0)
		cam.global_position = mid + fw * d + Vector3(0, 1.62 if row == "face" else 1.35, 0); cam.look_at(mid + Vector3(0, 1.58 if row == "face" else 0.92, 0))
		for i in 60: await process_frame; cam.make_current()
		root.get_texture().get_image().save_jpg("%s/mv_%s.jpg" % [out, row], 0.94); print("shot ", row); for p in ps: p.queue_free()
	DirAccess.remove_absolute(G.save_path); quit()
