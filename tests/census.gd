extends Node
## Dev tool: which objects cost the most triangles in the city, in total and near the first mission's start.


func _ready() -> void:
	var city: Node3D = await Game.attach_city(self)
	var eye := Vector3(-140, 2.5, -112)
	var sum := {}
	for n: Node in city.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		var mesh: Mesh = null
		var k := 1
		if g is MeshInstance3D:
			mesh = (g as MeshInstance3D).mesh
		elif g is MultiMeshInstance3D:
			mesh = (g as MultiMeshInstance3D).multimesh.mesh
			k = (g as MultiMeshInstance3D).multimesh.instance_count
		if mesh == null:
			continue
		for s in mesh.get_surface_count():
			var a := mesh.surface_get_arrays(s)
			var t: int = (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()) / 3 * k
			var m := mesh.surface_get_material(s)
			var mn := m.resource_path.get_file() if m and m.resource_path else (m.resource_name if m else "none")
			if m is ShaderMaterial and mn == "":
				mn = (m as ShaderMaterial).shader.resource_path.get_file()
			var key := "%s | %s" % [String(g.name).rstrip("0123456789_-@"), mn]
			var e: Array = sum.get_or_add(key, [0, 0, 0, 0, 0.0])
			e[0] += t
			e[1] += 1
			var box := g.global_transform * g.get_aabb()
			var d := Vector2(maxf(maxf(box.position.x - eye.x, eye.x - box.end.x), 0), maxf(maxf(box.position.z - eye.z, eye.z - box.end.z), 0)).length()
			if d < 150.0:
				e[2] += t
			if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				e[3] += t
			e[4] = maxf(e[4], g.visibility_range_end)
	var keys := sum.keys()
	keys.sort_custom(func(a, b): return sum[a][0] > sum[b][0])
	for k: String in keys.slice(0, 32):
		print("%-34s tris %8d  objects %4d  within150m %8d  shadow %8d  range %.0f" % [k, sum[k][0], sum[k][1], sum[k][2], sum[k][3], sum[k][4]])
	get_tree().quit()
