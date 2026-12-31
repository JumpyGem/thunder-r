extends SceneTree
## Join codes without a second player: wrong codes, no service, other versions. Run online/local.mjs first and set THUNDER_CODES to it.
var bad := 0
func ok(c: bool, t: String) -> void: print("ok   " if c else "FAIL ", t); if not c: bad += 1
func _init() -> void:
	await process_frame
	ok(Codes.read(" k7f-2qx ") == "K7F2QX" and Codes.read("K7F 2QX") == "K7F2QX", "reads a code however it is typed")
	ok(Codes.read("100.64.0.2") == "" and Codes.read("K7F2Q") == "" and Codes.read("K7F2Q0") == "" and Codes.read("") == "", "an address is not a code")
	ok(Codes.ready_to_use() and Codes.SERVICE.begins_with("https://"), "the add-on and the service address are there")
	var a := Codes.new(); var b := Codes.new(); root.add_child(a); root.add_child(b)
	var e: String = await b.find("222222"); ok(e.begins_with("No game has the code 222-222"), e); ok(b.state == "off" and b.links.is_empty(), "and it tidies up")
	a.host(24999); for i in 200: await create_timer(0.05).timeout; if a.state == "on": break
	ok(a.state == "on" and Codes.read(a.code) == a.code, "a host gets a code"); var c := a.code
	# a pretend game on the host's port, that answers every packet
	var srv := PacketPeerUDP.new(); srv.bind(24999, "127.0.0.1"); e = await b.find(c); ok(e == "", "a friend gets through: " + e)
	var me := PacketPeerUDP.new(); me.connect_to_host("127.0.0.1", b.port); var back := 0; var wrong := 0; var ms := 0
	for i in 200:
		var p := PackedByteArray(); p.resize(1392); p.fill(i % 251); var t0 := Time.get_ticks_usec(); me.put_packet(p)
		while Time.get_ticks_usec() - t0 < 60000:
			if srv.get_available_packet_count() > 0: var q := srv.get_packet(); srv.set_dest_address(srv.get_packet_ip(), srv.get_packet_port()); srv.put_packet(q)
			if me.get_available_packet_count() > 0: var q := me.get_packet(); back += 1; ms += Time.get_ticks_usec() - t0; if q != p: wrong += 1; break
			OS.delay_usec(200)
		if i % 20 == 0: await process_frame
	ok(back > 190 and wrong == 0, "%d of 200 full-size packets there and back unharmed, %.1f ms each" % [back, ms / 1000.0 / maxi(back, 1)])
	a.stop(); for i in 100: await create_timer(0.05).timeout
	e = await b.find(c); ok(e.begins_with("No game has"), "once the host stops, the code is dead")
	OS.set_environment("THUNDER_CODES", "http://127.0.0.1:9"); e = await b.find(c); ok(e.begins_with("Could not reach"), e)
	a.host(24999); await create_timer(4.0).timeout; ok(a.state in ["down", "asking"], "a host without the service just carries on"); a.stop()
	print("FAILS: ", bad); quit()
