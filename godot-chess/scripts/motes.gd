extends MultiMeshInstance3D
## Instanced, world-space dust, snow, sparks or streaks of rain.
const SHADER = preload("res://shaders/drift.gdshader")
var drift := ShaderMaterial.new()
var rate := 0.


func setup(
	rng: RandomNumberGenerator,
	count: int,
	radius: Vector2,
	height: float,
	color: Color,
	speed: float,
	scale_px: float,
	stretch := 1.,
	sway := .34
):
	rate = speed
	drift.shader = SHADER
	drift.render_priority = 2
	drift.set_shader_parameter("color", color)
	drift.set_shader_parameter("speed", speed)
	drift.set_shader_parameter("spread", scale_px)
	drift.set_shader_parameter("stretch", stretch)
	drift.set_shader_parameter("sway", sway)
	drift.set_shader_parameter("height", height)
	var chip := QuadMesh.new()
	chip.size = Vector2.ONE * .072
	chip.material = drift
	var mm := MultiMesh.new()
	mm.mesh = chip
	mm.use_custom_data = true
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = count
	for i in count:
		var yaw := rng.randf() * TAU
		var r := rng.randf_range(radius.x, radius.y)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(r * cos(yaw), 0, r * sin(yaw))))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), 1.))
	multimesh = mm
	extra_cull_margin = height * 1.5
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func animate(enabled: bool):
	drift.set_shader_parameter("speed", rate if enabled else 0.)
