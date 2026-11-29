extends RefCounted
## The last step of a level's loading: everything a first fight draws, drawn for a few frames with nothing to see of it, so its pipelines, glyphs and buffers exist before play.
## Each kind built in play costs its own frame: in the warehouse the first shot took 58 ms, the first rocket 28, drawing the LAST WORD 22 + 20, the first blood on the floor 20 (2026-11-24).
## Per level, not once a session: what a pipeline is depends on the level's render settings too. The second time round it is a few quick frames.
## No class_name: Game preloads it by path.

const FRAMES := 4          # the first frame builds, the rest let the background compiles land while the screen is still covered
const TINY := 1e-4         # a gun at this scale is a tenth of a millimetre long, 2 m in front of the camera: inside the view, and far too small to light a pixel


## The 2D strokes the HUD draws for the first time in a fight (hit marker, reticle, hit direction, hurt): one of each, in a viewport of its own that nothing shows.
class Ink extends Control:
	func _draw() -> void:
		draw_line(Vector2(1, 1), Vector2(6, 6), Color.WHITE, 3.0, true)
		draw_line(Vector2(1, 1), Vector2(6, 6), Color.WHITE, 2.0)
		draw_polyline(PackedVector2Array([Vector2(1, 1), Vector2(3, 6), Vector2(6, 2)]), Color.WHITE, 2.0, true)
		draw_polygon(PackedVector2Array([Vector2(1, 1), Vector2(6, 1), Vector2(3, 6)]), PackedColorArray([Color.WHITE, Color.TRANSPARENT, Color.TRANSPARENT]))
		draw_circle(Vector2(4, 4), 2.0, Color.WHITE)
		draw_rect(Rect2(1, 1, 5, 5), Color.WHITE)
		draw_rect(Rect2(1, 1, 5, 5), Color.WHITE, false, 1.0)


## A scrap of the ribbon behind the sword or the flail's head: an ImmediateMesh strip has no surface, so no pipeline, until it is first drawn.
static func _ribbon(shader: Shader) -> MeshInstance3D:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 4:
		im.surface_set_color(Color.WHITE)
		im.surface_set_uv(Vector2(0.0, i % 2))
		im.surface_add_vertex(Vector3(i / 2, i % 2, 0.0))
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func run() -> void:
	if DisplayServer.get_name() == "headless" or Game.camera == null or Game.fx == null or Game.animator == null:
		return
	var tree := Game.get_tree()
	var cam: Camera3D = Game.camera
	var fx: FX = Game.fx
	var host := Node3D.new()
	host.name = "FightWarm"
	Game.root3d.add_child(host)
	host.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * TINY), cam.global_position - cam.global_basis.z * 2.0)
	Game.animator.wv.warm_copies(host)
	host.add_child(_ribbon(WeaponView.BLADE_TRAIL))
	host.add_child(_ribbon(FlailView.TRAIL))
	var ink := SubViewport.new()
	ink.size = Vector2i(8, 8)
	ink.disable_3d = true
	ink.transparent_bg = true
	ink.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var c := Ink.new()
	c.size = Vector2(8, 8)
	ink.add_child(c)
	host.add_child(ink)
	fx.warm(true, host.global_transform, cam.global_position + cam.global_basis.z * 30.0)
	Game.enemy_views.warm_draw(true)
	for i in FRAMES:
		await tree.process_frame
	if is_instance_valid(host):
		host.queue_free()
	if is_instance_valid(fx):
		fx.warm(false)
	Game.enemy_views.warm_draw(false)
