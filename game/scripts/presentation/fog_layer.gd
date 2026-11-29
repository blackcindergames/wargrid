extends Node2D

const Iso = preload("res://scripts/presentation/isometric.gd")
# P22 Q7: 0.65 is the round 5 value owner colours were checked against; the others are the dev key's.
const BRIGHTNESS: Array[float] = [0.55, 0.65, 0.75]
const DEFAULT_BRIGHTNESS: float = 0.65
# The view's mask is 0/1 bytes, too faint to filter, so the shader blends neighbour cells itself (Q4 soft: Zero Hour's bilinear shroud).
const CODE := """
shader_type canvas_item;
uniform sampler2D fog : filter_nearest;
uniform float shade = 0.35;
uniform bool soft = true;
float lit(ivec2 c, ivec2 size) {
	return texelFetch(fog, clamp(c, ivec2(0), size - 1), 0).r > 0.002 ? 1.0 : 0.0;
}
void fragment() {
	ivec2 size = textureSize(fog, 0);
	vec2 p = UV * vec2(size);
	float l;
	if (soft) {
		vec2 q = p - 0.5;
		ivec2 i = ivec2(floor(q));
		vec2 f = fract(q);
		l = mix(mix(lit(i, size), lit(i + ivec2(1, 0), size), f.x), mix(lit(i + ivec2(0, 1), size), lit(i + ivec2(1, 1), size), f.x), f.y);
	} else {
		l = lit(ivec2(floor(p)), size);
	}
	COLOR = vec4(0.0, 0.0, 0.0, (1.0 - l) * shade);
}
"""

var brightness: float = DEFAULT_BRIGHTNESS
var soft: bool = true
var uploads: int = 0
var _mask := PackedByteArray()
var _size := Vector2i.ZERO
var _image: Image
var _texture: ImageTexture
var _material := ShaderMaterial.new()

func _init() -> void:
	name = "Fog"
	show_behind_parent = true
	_material.shader = Shader.new()
	_material.shader.code = CODE
	material = _material
	set_look(brightness, soft)

func set_look(value: float, edge_soft: bool) -> void:
	brightness = value
	soft = edge_soft
	_material.set_shader_parameter("shade", 1.0 - brightness)
	_material.set_shader_parameter("soft", soft)

# An empty mask (an unfogged view) hides the layer.
func set_mask(mask: PackedByteArray, size: Vector2i) -> void:
	visible = not mask.is_empty()
	if mask.is_empty() or (mask == _mask and size == _size): return
	_mask = mask.duplicate()
	uploads += 1
	if _image == null or size != _size:
		_size = size
		_image = Image.create_from_data(size.x, size.y, false, Image.FORMAT_L8, mask)
		_texture = ImageTexture.create_from_image(_image)
		_material.set_shader_parameter("fog", _texture)
		queue_redraw()
		return
	_image.set_data(size.x, size.y, false, Image.FORMAT_L8, mask)
	_texture.update(_image)

func _draw() -> void:
	if _texture == null: return
	var corners := PackedVector2Array([Vector2.ZERO, Vector2(_size.x, 0), Vector2(_size), Vector2(0, _size.y)])
	var points := PackedVector2Array()
	for corner: Vector2 in corners: points.append(Iso.world_to_plane(corner))
	draw_polygon(points, PackedColorArray([Color.WHITE]), PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]))
