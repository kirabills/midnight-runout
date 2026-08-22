class_name BallSpriteSheet
extends RefCounted

const FRAME_COUNT := 64
const FRAME_COLUMNS := 8
const FRAME_ROWS := 8
const FRAME_SIZE := 64
const BALL_COLUMNS := 4
const BALL_ROWS := 4
const BALL_SHEET_SIZE := FRAME_SIZE * FRAME_COLUMNS
const ATLAS_SIZE := BALL_SHEET_SIZE * BALL_COLUMNS

static func frame_for_angle(angle_radians: float) -> int:
	var normalized_angle := fposmod(angle_radians, TAU)
	return clampi(floori(normalized_angle * float(FRAME_COUNT) / TAU), 0, FRAME_COUNT - 1)

static func frame_region(ball_number: int, frame: int) -> Rect2:
	var safe_ball := clampi(ball_number, 0, BALL_COLUMNS * BALL_ROWS - 1)
	var safe_frame := posmod(frame, FRAME_COUNT)
	var ball_origin := Vector2(
		float(safe_ball % BALL_COLUMNS) * BALL_SHEET_SIZE,
		floorf(float(safe_ball) / float(BALL_COLUMNS)) * BALL_SHEET_SIZE
	)
	var frame_origin := Vector2(
		float(safe_frame % FRAME_COLUMNS) * FRAME_SIZE,
		floorf(float(safe_frame) / float(FRAME_COLUMNS)) * FRAME_SIZE
	)
	return Rect2(ball_origin + frame_origin, Vector2.ONE * FRAME_SIZE)
