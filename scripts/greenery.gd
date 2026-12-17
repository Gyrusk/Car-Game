extends RefCounted
## Foliage is grouped into small world-space cells to cull whole groves.
var rng := RandomNumberGenerator.new()
var crowns := {}
var grass := {}

func _init() -> void:
	rng.seed = 37219

func _add(cells: Dictionary, origin: Vector3, size: Vector3, tint: Color) -> void:
	var key := Vector2i(floori(origin.x/54),floori(origin.z/54))
	if not cells.has(key):
		cells[key] = [[],[]]
	var basis := Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(size)
	cells[key][0].append(Transform3D(basis,origin))
	cells[key][1].append(tint)

func crown(pose: Transform3D, scale: float) -> void:
	var hue := Color("719632").lerp(Color("346736"),rng.randf())
	_add(crowns,pose.origin+Vector3.UP*scale*5.92,Vector3.ONE*scale,hue)

func roadside(w: GameWorld) -> void:
	for line in w.polylines:
		if line.w>=12:
			continue
		var pts: PackedVector2Array = line.pts
		for i in range(1,pts.size()):
			var tangent := (pts[i]-pts[i-1]).normalized()
			for side in [-1,1]:
				var normal: Vector2 = tangent.orthogonal()*side
				var base: Vector2 = pts[i]+normal*line.w*0.5
				if maxf(absf(base.x),absf(base.y))<274:
					continue
				for k in 7:
					var p := base+normal*rng.randf_range(0.35,4.5)-tangent*rng.randf_range(0,3.7)
					var h := rng.randf_range(0.12,0.47)
					_add(grass,Vector3(p.x,w.height(p.x,p.y)-0.02,p.y),Vector3(1.45,h,1.45),Color("828141").lerp(Color("518336"),rng.randf()))
				if rng.randf()<0.22:
					var p := base+normal*rng.randf_range(4.0,14.0)
					if w.road_dist(p.x,p.y)>3 and w.water_depth(p.x,p.y)==0:
						w._add_tree_at(p.x,p.y)

func build(w: GameWorld) -> void:
	roadside(w)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	var foliage := mat.duplicate() as StandardMaterial3D
	foliage.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	foliage.alpha_scissor_threshold = 0.46
	foliage.albedo_texture = _spray()
	var canopy := SurfaceTool.new()
	canopy.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Overlapping sprays with darker undersides, individual leaves at the rim.
	for k in 21:
		var angle := k*2.4
		var radius := sqrt(k/21.0)*2.48
		var branch := Vector3(radius*cos(angle),1.1-radius*0.6+rng.randf_range(-0.48,0.48),radius*sin(angle))
		var tint := rng.randf_range(0.74,1.15)
		for i in 26:
			var n := Vector3(rng.randf_range(-1,1),rng.randf_range(-1,1),rng.randf_range(-1,1)).normalized()
			var p := branch+n*Vector3(1.26,0.85,1.26)*rng.randf_range(0.3,1.0)
			var span := rng.randf_range(0.38,0.84)
			var right := n.cross(Vector3.UP).normalized()*span
			var up := right.cross(n)
			var intensity := clampf(tint*(0.82+p.y*0.14+n.y*0.24),0.27,1.35)
			canopy.set_normal((n+Vector3.UP*1.65).normalized())
			for corner in [Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN]:
				var v: Vector3 = p + right*corner.x + up*corner.y
				canopy.set_uv(Vector2(corner.x+corner.y,corner.x-corner.y)*0.5+Vector2.ONE*0.5)
				canopy.set_color(Color(intensity,intensity,intensity*0.85))
				canopy.add_vertex(v)
	var mesh := canopy.commit()
	for batch in crowns.values():
		var node: MultiMeshInstance3D = w._multimesh(mesh,batch[0],batch[1],foliage)
		node.visibility_range_end = 275
	var tuft := SurfaceTool.new()
	tuft.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 62:
		var p := Vector3(rng.randf_range(-0.48,0.48),0,rng.randf_range(-0.48,0.48))
		var right := Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*0.011
		tuft.set_normal(Vector3.UP)
		tuft.set_color(Color("858566"))
		tuft.add_vertex(p-right)
		tuft.add_vertex(p+right)
		tuft.set_color(Color("b6c481"))
		tuft.add_vertex(p+Vector3(p.x*0.15,rng.randf_range(0.36,1.0),p.z*0.15))
	var blades := tuft.commit()
	for batch in grass.values():
		var node: MultiMeshInstance3D = w._multimesh(blades,batch[0],batch[1],mat)
		node.visibility_range_end = 96
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grass.clear()
	crowns.clear()


# A mipmapped leaf cluster provides broken silhouettes with few triangles.
func _spray() -> ImageTexture:
	var img := Image.create(128,128,false,Image.FORMAT_RGBA8)
	img.fill(Color(0.34,0.43,0.24,0))
	for i in 185:
		var a := rng.randf()*TAU
		var center := Vector2(64,64)+Vector2.from_angle(a)*rng.randf_range(3,59)
		var shade := rng.randf_range(0.5,1)
		var color := Color(shade,shade,shade*0.85,1)
		var dir := Vector2.from_angle(a+rng.randf_range(-0.8,0.8))
		for y in range(-10,11):
			for x in range(-10,11):
				var v := Vector2(x,y)
				var uv := Vector2i(center+v)
				if uv.x<0 or uv.x>=128 or uv.y<0 or uv.y>=128:
					continue
				if absf(v.dot(dir.orthogonal()))<4.8-absf(v.dot(dir))*0.48:
					img.set_pixelv(uv,color)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
