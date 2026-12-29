extends SceneTree
func shot(sh, size, out):
	var v := SubViewport.new(); v.size = size; v.transparent_bg = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(v)
	var r := ColorRect.new(); r.size = size; var m := ShaderMaterial.new(); m.shader = load(sh); r.material = m; v.add_child(r)
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var im := v.get_texture().get_image()
	if out.ends_with(".jpg"): im.convert(Image.FORMAT_RGB8); im.save_jpg(out, 0.92)
	else: im.resize(256, 256, Image.INTERPOLATE_LANCZOS); im.save_png(out)
	print(out, " ", im.get_size())
func _initialize():
	await process_frame
	await shot("res://storm.gdshader", Vector2i(1520, 840), "res://back.jpg")
	await shot("res://icon.gdshader", Vector2i(1024, 1024), "res://icon_new.png")
	quit()
