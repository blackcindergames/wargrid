extends RefCounted

# One map drawing for the minimap, its fog and the launcher preview (user, 2026-11-15). Minimap lab variants
# (owner, 2026-12-05): A the old 2:1 diamond, B a 1:1 diamond with screen-up up (B dressed is the default), C the cell grid as a square.
enum { A, B, C }
# The owner's pick in the minimap-projection round (user, 2026-12-06).
const DEFAULT: int = B
# Dressed: the map reaches the slot's edge, the corners left over in the battlefield's off-map tone behind a frame line.
const DRESSED: bool = true
const AXES: Array[Transform2D] = [Transform2D(Vector2(1, 0.5), Vector2(-1, 0.5), Vector2.ZERO), Transform2D(Vector2(1, 1), Vector2(-1, 1), Vector2.ZERO), Transform2D.IDENTITY]

# World cells to local points, the whole map as large as fits `area` and centred in it.
static func fit(cells: Vector2, area: Rect2, projection: int) -> Transform2D:
	var axes: Transform2D = AXES[projection]
	var outline: PackedVector2Array = axes * corners(Rect2(Vector2.ZERO, cells))
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for at: Vector2 in outline: bounds = bounds.expand(at)
	var scale_by: float = minf(area.size.x / bounds.size.x, area.size.y / bounds.size.y)
	var origin: Vector2 = area.position + (area.size - bounds.size * scale_by) / 2.0 - bounds.position * scale_by
	return Transform2D(axes.x * scale_by, axes.y * scale_by, origin)

static func corners(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
