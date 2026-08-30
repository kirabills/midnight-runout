class_name PoolTableGeometry
extends RefCounted

const TABLE_SIZE := Vector2(1000.0, 500.0)
const BALL_RADIUS := 12.0
const POCKET_RADIUS := 21.5
const CORNER_POCKET_RADIUS := 22.5
const CUSHION_DEPTH := 17.0
const CORNER_MOUTH_GAP := 34.0
const MIDDLE_MOUTH_GAP := 33.5
const CORNER_JAW_BEVEL := 15.0
const MIDDLE_JAW_BEVEL := 10.0
const JAW_FACE_THICKNESS := 1.8

static func pocket_positions() -> Array[Vector2]:
	return [
		Vector2.ZERO,
		Vector2(TABLE_SIZE.x * 0.5, 0.0),
		Vector2(TABLE_SIZE.x, 0.0),
		Vector2(0.0, TABLE_SIZE.y),
		Vector2(TABLE_SIZE.x * 0.5, TABLE_SIZE.y),
		TABLE_SIZE,
	]

static func pocket_capture_radius(pocket: Vector2) -> float:
	return CORNER_POCKET_RADIUS if absf(pocket.x - TABLE_SIZE.x * 0.5) > 1.0 else POCKET_RADIUS

static func pocket_corner_opening() -> float:
	return CORNER_MOUTH_GAP + CORNER_JAW_BEVEL

static func pocket_jaw_segments() -> Array[PackedVector2Array]:
	var width := TABLE_SIZE.x
	var height := TABLE_SIZE.y
	var center_x := width * 0.5
	return [
		PackedVector2Array([Vector2(CORNER_MOUTH_GAP, 0), Vector2(CORNER_MOUTH_GAP + CORNER_JAW_BEVEL, CUSHION_DEPTH)]),
		PackedVector2Array([Vector2(center_x - MIDDLE_MOUTH_GAP, 0), Vector2(center_x - MIDDLE_MOUTH_GAP - MIDDLE_JAW_BEVEL, CUSHION_DEPTH)]),
		PackedVector2Array([Vector2(center_x + MIDDLE_MOUTH_GAP, 0), Vector2(center_x + MIDDLE_MOUTH_GAP + MIDDLE_JAW_BEVEL, CUSHION_DEPTH)]),
		PackedVector2Array([Vector2(width - CORNER_MOUTH_GAP, 0), Vector2(width - CORNER_MOUTH_GAP - CORNER_JAW_BEVEL, CUSHION_DEPTH)]),
		PackedVector2Array([Vector2(CORNER_MOUTH_GAP, height), Vector2(CORNER_MOUTH_GAP + CORNER_JAW_BEVEL, height - CUSHION_DEPTH)]),
		PackedVector2Array([Vector2(center_x - MIDDLE_MOUTH_GAP, height), Vector2(center_x - MIDDLE_MOUTH_GAP - MIDDLE_JAW_BEVEL, height - CUSHION_DEPTH)]),
		PackedVector2Array([Vector2(center_x + MIDDLE_MOUTH_GAP, height), Vector2(center_x + MIDDLE_MOUTH_GAP + MIDDLE_JAW_BEVEL, height - CUSHION_DEPTH)]),
		PackedVector2Array([Vector2(width - CORNER_MOUTH_GAP, height), Vector2(width - CORNER_MOUTH_GAP - CORNER_JAW_BEVEL, height - CUSHION_DEPTH)]),
		PackedVector2Array([Vector2(0, CORNER_MOUTH_GAP), Vector2(CUSHION_DEPTH, CORNER_MOUTH_GAP + CORNER_JAW_BEVEL)]),
		PackedVector2Array([Vector2(0, height - CORNER_MOUTH_GAP), Vector2(CUSHION_DEPTH, height - CORNER_MOUTH_GAP - CORNER_JAW_BEVEL)]),
		PackedVector2Array([Vector2(width, CORNER_MOUTH_GAP), Vector2(width - CUSHION_DEPTH, CORNER_MOUTH_GAP + CORNER_JAW_BEVEL)]),
		PackedVector2Array([Vector2(width, height - CORNER_MOUTH_GAP), Vector2(width - CUSHION_DEPTH, height - CORNER_MOUTH_GAP - CORNER_JAW_BEVEL)]),
	]

static func cushion_collision_segments() -> Array[PackedVector2Array]:
	var segments := pocket_jaw_segments()
	var width := TABLE_SIZE.x
	var height := TABLE_SIZE.y
	var center_x := width * 0.5
	var corner_inner := CORNER_MOUTH_GAP + CORNER_JAW_BEVEL
	var middle_inner := MIDDLE_MOUTH_GAP + MIDDLE_JAW_BEVEL
	segments.append(PackedVector2Array([Vector2(corner_inner, CUSHION_DEPTH), Vector2(center_x - middle_inner, CUSHION_DEPTH)]))
	segments.append(PackedVector2Array([Vector2(center_x + middle_inner, CUSHION_DEPTH), Vector2(width - corner_inner, CUSHION_DEPTH)]))
	segments.append(PackedVector2Array([Vector2(corner_inner, height - CUSHION_DEPTH), Vector2(center_x - middle_inner, height - CUSHION_DEPTH)]))
	segments.append(PackedVector2Array([Vector2(center_x + middle_inner, height - CUSHION_DEPTH), Vector2(width - corner_inner, height - CUSHION_DEPTH)]))
	segments.append(PackedVector2Array([Vector2(CUSHION_DEPTH, corner_inner), Vector2(CUSHION_DEPTH, height - corner_inner)]))
	segments.append(PackedVector2Array([Vector2(width - CUSHION_DEPTH, corner_inner), Vector2(width - CUSHION_DEPTH, height - corner_inner)]))
	return segments
