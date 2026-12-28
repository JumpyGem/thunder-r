extends SceneTree
## Flies each aeroplane on numbers alone: stall speed, take-off run, climb, top speed, roll rate and turning.
func _init() -> void:
	await process_frame
	for nm in Flight.T:
		var d := Flight.spec(nm); var dt := 1.0 / 60
		print("== ", nm, " stall clean ", snappedf(Flight.stall(d, 0), 0.1), " full flap ", snappedf(Flight.stall(d, 2), 0.1), " rotate ", snappedf(Flight.rotate_speed(d), 0.1))
		var run := func(st: Dictionary, b: Basis, sec: float, ctl: Callable) -> Array:
			var h := 500.0; var mn := 500.0
			for i in int(sec / dt):
				var c: Array = ctl.call(st, b, i * dt)
				b = Flight.step(d, st, b, c[0], 0.0, false, Vector3.ZERO, h, dt); h += st.v.y * dt; mn = minf(mn, h)
			return [b, h, mn]
		var mk := func(v: float, thr: float) -> Dictionary: return {"v": Vector3(0, 0, -v), "w": Vector3.ZERO, "thr": thr, "flap": 0, "gear": false, "n": 1.0, "aoa": 0.0, "stalled": false}
		var st: Dictionary = mk.call(110.0, 0.45)
		var r: Array = run.call(st, Basis.IDENTITY, 20.0, func(_s, _b, _t): return [Vector2.ZERO])
		print("hands off 20 s: height change ", int(r[1] - 500), " speed ", int(st.v.length()), " pitch ", snappedf(rad_to_deg(r[0].get_euler().x), 0.1))
		st = mk.call(120.0, 1.0); r = run.call(st, Basis.IDENTITY, 90.0, func(_s, _b, _t): return [Vector2.ZERO]); print("full power: ", int(st.v.length()), " m/s, height ", int(r[1] - 500))
		st = mk.call(110.0, 0.6); r = run.call(st, Basis.IDENTITY, 1.0, func(_s, _b, _t): return [Vector2(1, 0)]); print("roll in 1 s: ", int(rad_to_deg(absf(atan2(r[0].x.y, r[0].y.y)))), " deg, right wing ", "down" if r[0].x.y < 0 else "UP?")
		st = mk.call(120.0, 0.9); var bk := Basis(Vector3.FORWARD, deg_to_rad(45)); r = run.call(st, bk, 10.0, func(_s, _b, _t): return [Vector2.ZERO]); print("45 deg bank 10 s: heading ", int(rad_to_deg(r[0].get_euler().y)), " height ", int(r[1] - 500), " bank ", int(rad_to_deg(asin(-r[0].x.y))))
		st = mk.call(120.0, 0.9); r = run.call(st, Basis.IDENTITY, 2.0, func(_s, _b, _t): return [Vector2(0, 1)]); print("full pull 2 s: pitch ", int(rad_to_deg(asin(-r[0].z.y))), " g ", snappedf(st.n, 0.1), " speed ", int(st.v.length()))
		st = mk.call(90.0, 0.0); var seen := [0.0]; r = run.call(st, Basis.IDENTITY, 25.0, func(s, _b, _t):
			if s.stalled: seen[0] += dt
			return [Vector2(0, 0.95)]); print("engine off, pulling 25 s: stalled ", snappedf(seen[0], 0.1), " s, height ", int(r[1] - 500), " speed ", int(st.v.length()))
	quit()
