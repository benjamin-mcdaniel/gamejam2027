class_name Counter
extends Label
## Numbers for testing, top right (D-103). F3 hides them.

var crowd: Crowd
var _times := PackedFloat32Array()
var _wait := 0.0
var _last := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); grow_horizontal = Control.GROW_DIRECTION_BEGIN; offset_right = -18; offset_top = 12; horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; add_theme_font_size_override("font_size", 15); add_theme_constant_override("outline_size", 5); add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8)); mouse_filter = Control.MOUSE_FILTER_IGNORE; _last = Time.get_ticks_usec()

func _process(dt: float) -> void:
	var now := Time.get_ticks_usec(); _times.append((now - _last) / 1000.0); _last = now; _wait -= dt
	if _wait > 0.0 or not visible: return
	_wait = 0.5; var sorted := _times.duplicate(); sorted.sort(); var mid := 0.0; for t in _times: mid += t / _times.size()
	var info := RenderingServer.get_rendering_info
	text = "%d frames a second\n%.1f ms a frame, slowest %.0f ms\n%.1f ms of that is the processor\n%d draw calls, %.1f million triangles\n%d MB memory, %d MB on the graphics card\n%d enemies\n%s" % [roundi(1000.0 / maxf(mid, 0.1)), mid, sorted[-1], Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, info.call(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), info.call(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, OS.get_static_memory_usage() / 1048576, info.call(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, crowd.count if crowd else 0, RenderingServer.get_video_adapter_name()]
	if _times.size() > 600 or sorted[-1] > 60.0 and _times.size() > 120: _times.clear()
