extends Node
## Ferramenta de teste: tira fotos de lugares do mapa (pra conferir onde ficam as coisas).
## Uso: godot --path . -- --foto=pasta "--vista=x,y,z,lx,ly,lz" "--vista=..."
## (x,y,z = onde fica o olho; lx,ly,lz = pra onde olha). Não roda as fases.
## --chao=x,z mostra a altura do chão naquele ponto.

func _ready() -> void:
	var main := get_parent()
	var pasta := ""
	var vistas: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--foto="):
			pasta = a.trim_prefix("--foto=")
		elif a.begins_with("--vista="):
			vistas.append(a.trim_prefix("--vista=").split(","))
		elif a.begins_with("--chao="):   # mostra a altura do chão num ponto: --chao=x,z
			var c := a.trim_prefix("--chao=").split(",")
			print("CHAO ", c, " = ", main.mundo.chao(float(c[0]), float(c[1])))
			var topo := 200.0
			for i in 8:
				var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(Vector3(float(c[0]), topo, float(c[1])), Vector3(float(c[0]), -50, float(c[1])), 1)
				var r: Dictionary = main.mundo.get_world_3d().direct_space_state.intersect_ray(q)
				if r.is_empty():
					break
				print("   batida ", r.position.y, " ", r.collider.get_parent().name if r.collider.get_parent() else r.collider.name, " normal ", r.normal)
				topo = r.position.y - 0.05
		elif a.begins_with("--hora="):
			main.hora(a.trim_prefix("--hora="))
	DirAccess.make_dir_recursive_absolute(pasta)
	main.ui.visible = false
	var j: Jogador = main.jogador
	j.pode_mover = false
	j.set_physics_process(false)
	for i in vistas.size():
		var v: PackedStringArray = vistas[i]
		j.global_position = Vector3(float(v[0]), float(v[1]) - j.altura_olhos, float(v[2]))
		j.cam.position = Vector3(0, j.altura_olhos, 0)
		j.olhar_para(Vector3(float(v[3]), float(v[4]), float(v[5])), 0.01)
		for k in 8:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/v%02d.png" % [pasta, i])
		print("FOTO ", i)
	get_tree().quit()
