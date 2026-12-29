class_name LowPoly
extends RefCounted

## Small flat-shaded, vertex-coloured mesh builder used for every cow and farm prop.

var _tool := SurfaceTool.new()

static var _material: StandardMaterial3D

func _init() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 0.85
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _material

func commit() -> ArrayMesh:
	_tool.set_material(material())
	return _tool.commit()

## Winding is corrected so that the face points away from `inside`.
func tri(a: Vector3, b: Vector3, c: Vector3, color: Color, inside: Vector3) -> void:
	var normal := (c - a).cross(b - a)
	if normal.length_squared() < 0.0000000001:
		return
	normal = normal.normalized()
	if normal.dot((a + b + c) / 3.0 - inside) < 0.0:
		var swap := b
		b = c
		c = swap
		normal = -normal
	for point: Vector3 in [a, b, c]:
		_tool.set_color(color)
		_tool.set_normal(normal)
		_tool.add_vertex(point)

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, inside: Vector3) -> void:
	tri(a, b, c, color, inside)
	tri(a, c, d, color, inside)

## Rounded blob. `power` below 1 makes it boxier. `paint` maps a point on the unit
## shape to a colour; a colour with zero alpha leaves that face out.
func blob(
	xform: Transform3D,
	radii: Vector3,
	paint: Variant,
	power: float = 0.8,
	segments: int = 12,
	rings: int = 8
) -> void:
	var center := xform.origin
	for ring in rings:
		for segment in segments:
			var corners: Array[Vector3] = []
			var middle := Vector3.ZERO
			for offset: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var unit := _blob_point(
					float(segment + offset.x) / segments * TAU,
					float(ring + offset.y) / rings * PI,
					power
				)
				middle += unit * 0.25
				corners.append(xform * (unit * radii))
			var color: Color = paint.call(middle) if paint is Callable else paint
			if color.a > 0.0:
				quad(corners[0], corners[1], corners[2], corners[3], color, center)

func _blob_point(around: float, down: float, power: float) -> Vector3:
	return Vector3(
		_soft(sin(down), power) * _soft(cos(around), power),
		_soft(cos(down), power),
		_soft(sin(down), power) * _soft(sin(around), power)
	)

func _soft(value: float, power: float) -> float:
	return signf(value) * pow(absf(value), power)

func box(xform: Transform3D, size: Vector3, color: Color) -> void:
	prism(xform, [
		Vector2(-size.x, -size.y) * 0.5,
		Vector2(size.x, -size.y) * 0.5,
		Vector2(size.x, size.y) * 0.5,
		Vector2(-size.x, size.y) * 0.5,
	], size.z, color, color)

## Extrudes a convex XY outline along Z, centred on the transform.
func prism(xform: Transform3D, outline: Array, depth: float, side: Color, cap: Color) -> void:
	var middle := Vector2.ZERO
	for point: Vector2 in outline:
		middle += point / outline.size()
	var inside := xform * Vector3(middle.x, middle.y, 0.0)
	var half := depth * 0.5
	for index in outline.size():
		var a: Vector2 = outline[index]
		var b: Vector2 = outline[(index + 1) % outline.size()]
		quad(
			xform * Vector3(a.x, a.y, -half), xform * Vector3(b.x, b.y, -half),
			xform * Vector3(b.x, b.y, half), xform * Vector3(a.x, a.y, half), side, inside
		)
		for z: float in [-half, half]:
			tri(
				xform * Vector3(a.x, a.y, z), xform * Vector3(b.x, b.y, z),
				xform * Vector3(middle.x, middle.y, z), cap, inside
			)

## Tapered tube between two points.
func limb(from: Vector3, to: Vector3, start: float, end: float, color: Color, sides: int = 7) -> void:
	var axis := (to - from).normalized()
	var side := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.8 else Vector3.UP).normalized()
	var other := axis.cross(side)
	var inside := (from + to) * 0.5
	for index in sides:
		var a := index * TAU / sides
		var b := (index + 1) * TAU / sides
		var da := side * cos(a) + other * sin(a)
		var db := side * cos(b) + other * sin(b)
		quad(from + da * start, from + db * start, to + db * end, to + da * end, color, inside)
		tri(from + da * start, from + db * start, from, color, inside)
		tri(to + da * end, to + db * end, to, color, inside)

static func at(position: Vector3, degrees: Vector3 = Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(degrees * PI / 180.0), position)
