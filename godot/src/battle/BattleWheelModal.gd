extends Control
class_name BattleWheelModal

## Card Wars Composition Component: Non-blocking Bottom-Center Battle Wheel.
## Embeds the generic standalone WheelSpinner from res://src/systems/timing_wheel/
## and reproduces Unity CWBattleSequenceController + BattleRingAtlas visuals,
## squash drop-in, instant needle stop, 5-revolution timeout, callouts, and SFX.

const WheelConfig = preload("res://src/systems/timing_wheel/WheelConfig.gd")
const WheelSpinner = preload("res://src/systems/timing_wheel/WheelSpinner.gd")

const TEX_NEEDLE_ATK: Texture2D = preload("res://assets/textures/battle/ring/Ring_Bar_ATK.png")
const TEX_NEEDLE_DEF: Texture2D = preload("res://assets/textures/battle/ring/Ring_Bar_DEF.png")

const SFX_RING_DROP_PATH := "res://assets/audio/sfx/FX_BattleRing_Drop.wav"
const SFX_RING_TIMER_PATH := "res://assets/audio/sfx/FX_BattleRing_Timer.wav"
const SFX_RING_HIT_PATH := "res://assets/audio/sfx/FX_BattleRing_Hit.wav"
const SFX_RING_CRIT_PATH := "res://assets/audio/sfx/FX_BattleRing_Crit.wav"
const SFX_RING_MISS_PATH := "res://assets/audio/sfx/FX_BattleRing_Miss.wav"

const REST_OFFSET_TOP := -368.0
const REST_OFFSET_BOTTOM := -56.0
const MAX_REVOLUTIONS := 5

signal clash_resolved(result: Dictionary)

@onready var ring_anchor: Control = $RingAnchor
@onready var wheel_container: CenterContainer = $RingAnchor/WheelContainer
@onready var ring_disc: TextureRect = $RingAnchor/RingDisc
@onready var ring_edges: Control = $RingAnchor/RingEdges
@onready var ring_outline: TextureRect = $RingAnchor/RingOutline
@onready var ring_base_dup_fx: TextureRect = $RingAnchor/RingBaseDupFX
@onready var star_burst_fx: TextureRect = $RingAnchor/StarBurstFX
@onready var needle_pivot: Control = $RingAnchor/NeedlePivot
@onready var needle_tex: TextureRect = $RingAnchor/NeedlePivot/NeedleTex
@onready var undefended_fx: TextureRect = $RingAnchor/UndefendedFX
@onready var result_callout: Label = $ResultCallout
@onready var prompt_lbl: Label = $Prompt

var spinner: WheelSpinner
var debug_skip_drop_delay: bool = false
var _timer_audio: AudioStreamPlayer = null
var _current_base_damage: int = 0
var _defender_atk: int = 0
var _is_defend_mode: bool = false
var _is_quick_mode: bool = false
var _can_tap: bool = false
var _resolved: bool = false
var _clash_seq_id: int = 0
var _prompt_pulse_tween: Tween = null
var _drop_tween: Tween = null

var _hit_start: float = 0.0
var _hit_end: float = 0.85
var _crit_end: float = 0.92
var _base_bg_col: Color = Color(0.678, 0.216, 0.216, 0.678)
var _base_hit_col: Color = Color(0.176, 0.588, 0.255, 0.824)
var _base_crit_col: Color = Color(0.0, 1.0, 0.0, 1.0)
var _edge_fracs: Array[float] = []


func _ready() -> void:
	visible = false

	var spinner_scene := preload("res://src/systems/timing_wheel/WheelSpinner.tscn")
	spinner = spinner_scene.instantiate() as WheelSpinner
	spinner.radius = 148.0
	spinner.custom_rim = true
	spinner.show_labels = false
	spinner.allow_direct_input = false
	spinner.custom_minimum_size = Vector2(306, 312)
	spinner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wheel_container.add_child(spinner)

	spinner.spin_completed.connect(_on_spinner_completed)
	spinner.revolution_completed.connect(_on_spinner_revolution_completed)
	gui_input.connect(_on_gui_input)
	if ring_edges:
		ring_edges.draw.connect(_on_ring_edges_draw)

	if ring_disc and ring_disc.material is ShaderMaterial:
		ring_disc.material = ring_disc.material.duplicate()

	_timer_audio = AudioStreamPlayer.new()
	_timer_audio.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
	if ResourceLoader.exists(SFX_RING_TIMER_PATH):
		_timer_audio.stream = load(SFX_RING_TIMER_PATH)
	add_child(_timer_audio)


func _process(_delta: float) -> void:
	if visible and spinner and needle_pivot:
		needle_pivot.rotation_degrees = spinner.current_angle_deg


static func _parse_leader_rgba(rgba_str: String, fallback: Color) -> Color:
	var parts := rgba_str.split(":")
	if parts.size() >= 3:
		var r := clampf(float(parts[0]) / 255.0, 0.0, 1.0)
		var g := clampf(float(parts[1]) / 255.0, 0.0, 1.0)
		var b := clampf(float(parts[2]) / 255.0, 0.0, 1.0)
		var a := clampf(float(parts[3]) / 255.0, 0.0, 1.0) if parts.size() >= 4 else 1.0
		return Color(r, g, b, a)
	return fallback


func _get_leader_and_quest_params() -> Dictionary:
	var leader: Dictionary = {}
	var quest: Dictionary = {}
	if GameManager and Database:
		leader = Database.get_leader(GameManager.player_hero_name)
		if GameManager.active_quest_id != "":
			quest = Database.get_quest(GameManager.active_quest_id)
	var spin_min := float(leader.get("time_for_1_spin_min", 0.18))
	var spin_max := float(leader.get("time_for_1_spin_max", 0.23))
	var spin_factor := maxf(0.5, float(quest.get("spin_factor", 2.0)))
	var rev_time := clampf(randf_range(spin_min, spin_max) * spin_factor, 0.22, 0.90)
	var speed_deg_sec := 360.0 / rev_time
	return {
		"leader": leader,
		"quest": quest,
		"speed_deg_sec": speed_deg_sec,
		"crit_mod": float(leader.get("crit_damage_mod", 2.0)),
	}


func _play_sfx_path(path: String, volume_db: float = 0.0) -> void:
	if Audio and ResourceLoader.exists(path):
		Audio.play_sfx(load(path), volume_db)


func _start_timer_audio() -> void:
	if _timer_audio and _timer_audio.stream:
		_timer_audio.stop()
		_timer_audio.play()


func _stop_timer_audio_delayed(seq_id: int, delay_sec: float = 0.30) -> void:
	if not _timer_audio or not _timer_audio.playing:
		return
	if delay_sec <= 0.0:
		_timer_audio.stop()
		return
	var timer := get_tree().create_timer(delay_sec)
	timer.timeout.connect(func():
		if is_instance_valid(_timer_audio) and _clash_seq_id == seq_id:
			_timer_audio.stop()
	)


func _reset_ring_visual_state(is_defend: bool) -> void:
	visible = true
	modulate = Color.WHITE
	if ring_anchor:
		if _drop_tween and _drop_tween.is_valid():
			_drop_tween.kill()
		ring_anchor.offset_left = -153.0
		ring_anchor.offset_right = 153.0
		ring_anchor.offset_top = REST_OFFSET_TOP
		ring_anchor.offset_bottom = REST_OFFSET_BOTTOM
		ring_anchor.scale = Vector2.ONE
		ring_anchor.pivot_offset = Vector2(153.0, 156.0)
	if ring_outline:
		ring_outline.modulate = Color.WHITE
	if ring_base_dup_fx:
		ring_base_dup_fx.visible = false
		ring_base_dup_fx.scale = Vector2.ONE
		ring_base_dup_fx.modulate = Color.WHITE
	if star_burst_fx:
		star_burst_fx.visible = false
	if undefended_fx:
		undefended_fx.visible = false
	if result_callout:
		result_callout.visible = false
		result_callout.scale = Vector2.ONE

	if is_defend:
		needle_tex.texture = TEX_NEEDLE_DEF
		needle_tex.offset_left = -27.5
		needle_tex.offset_top = -177.0
		needle_tex.offset_right = 27.5
		needle_tex.offset_bottom = 11.0
	else:
		needle_tex.texture = TEX_NEEDLE_ATK
		needle_tex.offset_left = -29.0
		needle_tex.offset_top = -173.0
		needle_tex.offset_right = 29.0
		needle_tex.offset_bottom = 11.0
	needle_pivot.rotation_degrees = 0.0


func _configure_sectors_visual_and_logic(
	hit_start: float,
	hit_ratio: float,
	crit_ratio: float,
	bg_col: Color,
	hit_col: Color,
	crit_col: Color,
	hit_mult: float,
	crit_mult: float,
	miss_mult: float
) -> Array:
	_hit_start = clampf(hit_start, 0.0, 1.0)
	_hit_end = clampf(_hit_start + hit_ratio, _hit_start, 1.0)
	_crit_end = clampf(_hit_end + crit_ratio, _hit_end, 1.0)
	_base_bg_col = bg_col
	_base_hit_col = hit_col
	_base_crit_col = crit_col

	_apply_disc_shader_uniforms(_hit_start, _hit_end, _crit_end, _base_bg_col, _base_hit_col, _base_crit_col)
	_rebuild_edge_fracs()

	var sectors: Array = []
	if _hit_start > 0.001:
		sectors.append({"id": "miss", "name": "MISSED", "ratio": _hit_start, "color": bg_col, "multiplier": miss_mult, "is_success": false})
	if hit_ratio > 0.001:
		sectors.append({"id": "hit", "name": "BLOCK!" if _is_defend_mode else "HIT", "ratio": hit_ratio, "color": hit_col, "multiplier": hit_mult, "is_success": true})
	if crit_ratio > 0.001:
		sectors.append({"id": "crit", "name": "COUNTER!" if _is_defend_mode else "CRIT", "ratio": crit_ratio, "color": crit_col, "multiplier": crit_mult, "is_success": true})
	var tail := maxf(0.0, 1.0 - _crit_end)
	if tail > 0.001:
		sectors.append({"id": "miss", "name": "MISSED", "ratio": tail, "color": bg_col, "multiplier": miss_mult, "is_success": false})
	return sectors


func _apply_disc_shader_uniforms(hs: float, he: float, ce: float, bg: Color, hit: Color, crit: Color) -> void:
	if ring_disc and ring_disc.material is ShaderMaterial:
		var mat := ring_disc.material as ShaderMaterial
		mat.set_shader_parameter("hit_start", hs)
		mat.set_shader_parameter("hit_end", he)
		mat.set_shader_parameter("crit_end", ce)
		mat.set_shader_parameter("bg_color", bg)
		mat.set_shader_parameter("hit_color", hit)
		mat.set_shader_parameter("crit_color", crit)


func _rebuild_edge_fracs() -> void:
	_edge_fracs.clear()
	if _hit_start <= 0.001 and _crit_end >= 0.999:
		# 100% Hit + Crit wheel: Crit wraps right up to 12 o'clock (0.0) and starts at _hit_end
		_edge_fracs.append(0.0)
		if _hit_end > 0.001 and _hit_end < 0.999:
			_edge_fracs.append(_hit_end)
	else:
		var candidates := [_hit_start, _hit_end, _crit_end]
		for f in candidates:
			var w := fposmod(float(f), 1.0)
			var dup := false
			for existing in _edge_fracs:
				var diff := absf(existing - w)
				if diff < 0.002 or absf(diff - 1.0) < 0.002:
					dup = true
					break
			if not dup:
				_edge_fracs.append(w)
	if ring_edges:
		ring_edges.queue_redraw()


func _on_ring_edges_draw() -> void:
	if not ring_edges or _edge_fracs.is_empty():
		return
	var sz := ring_edges.size
	var center := Vector2(sz.x * 0.5, sz.y * 0.506)
	var inner_r := sz.x * 0.115
	var outer_rx := sz.x * 0.487
	var outer_ry := sz.y * 0.487
	for f in _edge_fracs:
		var theta := float(f) * TAU - PI * 0.5
		var dir := Vector2(cos(theta), sin(theta))
		var p_in := center + dir * inner_r
		var p_out := center + Vector2(dir.x * outer_rx, dir.y * outer_ry)
		ring_edges.draw_line(p_in, p_out, Color.BLACK, 3.8, true)


func _apply_missed_dim() -> void:
	## Unity CWBattleRingMissed: critArea*0.3, hitArea*0.3, baseSprite = black*0.5
	var dimmed_crit := Color(_base_crit_col.r * 0.3, _base_crit_col.g * 0.3, _base_crit_col.b * 0.3, _base_crit_col.a)
	var dimmed_hit := Color(_base_hit_col.r * 0.3, _base_hit_col.g * 0.3, _base_hit_col.b * 0.3, _base_hit_col.a)
	var dimmed_bg := Color(0.0, 0.0, 0.0, 0.5)
	_apply_disc_shader_uniforms(_hit_start, _hit_end, _crit_end, dimmed_bg, dimmed_hit, dimmed_crit)


func start_attack_clash(
	attacker_name: String,
	target_name: String,
	base_damage: int,
	is_player: bool = true,
	hit_ratio_override: float = -1.0,
	crit_ratio_override: float = -1.0,
	force_quick: bool = false,
	opposing_has_creature: bool = true,
	hit_start_override: float = -1.0
) -> void:
	_clash_seq_id += 1
	var seq_id := _clash_seq_id
	_resolved = false
	_can_tap = false
	_is_defend_mode = false
	_current_base_damage = base_damage
	_defender_atk = 0

	_reset_ring_visual_and_prompt(false, "Tap to Attack!" if (is_player and base_damage > 0) else ("" if base_damage <= 0 else "%s vs %s" % [attacker_name, target_name]))

	var p := _get_leader_and_quest_params()
	var leader: Dictionary = p["leader"]
	var quest: Dictionary = p["quest"]

	var crit_ratio: float = crit_ratio_override if crit_ratio_override >= 0.0 else clampf(
		float(leader.get("ring_p1_crit_range", 0.07)) + float(quest.get("p1_crit_mod", 0.0)),
		0.03, 0.45
	)
	var hit_ratio: float
	var hit_start: float
	if not opposing_has_creature and is_player:
		hit_ratio = maxf(0.0, 1.0 - crit_ratio)
		hit_start = 0.0
	elif hit_ratio_override >= 0.0:
		hit_ratio = clampf(hit_ratio_override, 0.04, 1.0 - crit_ratio)
		var rem_override := maxf(0.0, 1.0 - (hit_ratio + crit_ratio))
		hit_start = clampf(hit_start_override, 0.0, rem_override) if hit_start_override >= 0.0 else randf_range(0.0, rem_override)
	else:
		hit_ratio = clampf(
			float(leader.get("ring_p1_hit_range", 0.80)) + float(quest.get("p1_hit_mod", 0.0)),
			0.08, 1.0 - crit_ratio
		)
		var rem := maxf(0.0, 1.0 - (hit_ratio + crit_ratio))
		hit_start = clampf(hit_start_override, 0.0, rem) if hit_start_override >= 0.0 else randf_range(0.0, rem)

	var bg_col := _parse_leader_rgba(str(leader.get("ring_p1_bg_color", "173:55:55:173")), Color(0.678, 0.216, 0.216, 0.678))
	var hit_col := _parse_leader_rgba(str(leader.get("ring_p1_hit_color", "45:150:65:210")), Color(0.176, 0.588, 0.255, 0.824))
	var crit_col := _parse_leader_rgba(str(leader.get("ring_p1_crit_color", "0:255:0:255")), Color(0.0, 1.0, 0.0, 1.0))

	var sectors := _configure_sectors_visual_and_logic(
		hit_start, hit_ratio, crit_ratio,
		bg_col, hit_col, crit_col,
		1.0, float(p["crit_mod"]), 0.0
	)

	if base_damage <= 0:
		_run_zero_attack_sequence(seq_id, sectors)
		return

	_launch_wheel(seq_id, sectors, float(p["speed_deg_sec"]), force_quick or not is_player)


func start_defend_clash(
	_attacker_name: String,
	_defender_name: String,
	incoming_damage: int,
	defender_atk: int = 0,
	force_quick: bool = false,
	hit_start_override: float = -1.0
) -> void:
	_clash_seq_id += 1
	var seq_id := _clash_seq_id
	_resolved = false
	_can_tap = false
	_is_defend_mode = true
	_current_base_damage = incoming_damage
	_defender_atk = defender_atk

	_reset_ring_visual_and_prompt(true, "Tap to Defend!")

	var p := _get_leader_and_quest_params()
	var leader: Dictionary = p["leader"]
	var quest: Dictionary = p["quest"]

	var block_ratio := clampf(
		float(leader.get("ring_p2_hit_range", 0.15)) + float(quest.get("p2_hit_mod", 0.0)),
		0.05, 0.65
	)
	var counter_ratio := clampf(
		float(leader.get("ring_p2_crit_range", 0.05)) + float(quest.get("p2_crit_mod", 0.0)),
		0.03, 0.35
	)
	var rem := maxf(0.0, 1.0 - (block_ratio + counter_ratio))
	var hit_start := clampf(hit_start_override, 0.0, rem) if hit_start_override >= 0.0 else randf_range(0.0, rem)

	var bg_col := _parse_leader_rgba(str(leader.get("ring_p2_bg_color", "173:55:55:173")), Color(0.678, 0.216, 0.216, 0.678))
	var block_col := _parse_leader_rgba(str(leader.get("ring_p2_hit_color", "45:150:65:210")), Color(0.176, 0.588, 0.255, 0.824))
	var counter_col := _parse_leader_rgba(str(leader.get("ring_p2_crit_color", "0:255:0:255")), Color(0.0, 1.0, 0.0, 1.0))

	var sectors := _configure_sectors_visual_and_logic(
		hit_start, block_ratio, counter_ratio,
		bg_col, block_col, counter_col,
		0.0, 0.0, 1.0
	)
	_launch_wheel(seq_id, sectors, float(p["speed_deg_sec"]), force_quick)


func start_undefended_clash(
	_attacker_name: String,
	_defender_name: String,
	incoming_damage: int
) -> void:
	_clash_seq_id += 1
	var seq_id := _clash_seq_id
	_resolved = true
	_can_tap = false
	_is_defend_mode = true
	_current_base_damage = incoming_damage
	_defender_atk = 0
	_stop_prompt_pulse()

	_reset_ring_visual_and_prompt(true, "")

	var p := _get_leader_and_quest_params()
	var leader: Dictionary = p["leader"]
	var quest: Dictionary = p["quest"]
	var block_ratio := clampf(
		float(leader.get("ring_p2_hit_range", 0.15)) + float(quest.get("p2_hit_mod", 0.0)),
		0.05, 0.65
	)
	var counter_ratio := clampf(
		float(leader.get("ring_p2_crit_range", 0.05)) + float(quest.get("p2_crit_mod", 0.0)),
		0.03, 0.35
	)
	var rem := maxf(0.0, 1.0 - (block_ratio + counter_ratio))
	var hit_start := randf_range(0.0, rem)

	var bg_col := _parse_leader_rgba(str(leader.get("ring_p2_bg_color", "173:55:55:173")), Color(0.678, 0.216, 0.216, 0.678))
	var block_col := _parse_leader_rgba(str(leader.get("ring_p2_hit_color", "45:150:65:210")), Color(0.176, 0.588, 0.255, 0.824))
	var counter_col := _parse_leader_rgba(str(leader.get("ring_p2_crit_color", "0:255:0:255")), Color(0.0, 1.0, 0.0, 1.0))

	var sectors := _configure_sectors_visual_and_logic(
		hit_start, block_ratio, counter_ratio,
		bg_col, block_col, counter_col,
		0.0, 0.0, 1.0
	)
	var cfg := WheelConfig.create_custom(sectors, 0.0)
	spinner.setup(cfg)
	needle_pivot.rotation_degrees = 0.0

	_play_sfx_path(SFX_RING_DROP_PATH, -2.0)
	_play_drop_in_anim(false)
	_apply_missed_dim()

	if undefended_fx:
		undefended_fx.visible = true
		undefended_fx.scale = Vector2(0.65, 0.65)
		create_tween().tween_property(undefended_fx, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_play_sfx_path(SFX_RING_MISS_PATH)

	var clash_res := {
		"id": "miss",
		"name": "UNDEFENDED!",
		"mode": "defend",
		"multiplier": 1.0,
		"base_damage": incoming_damage,
		"final_damage": incoming_damage,
		"counter_damage": 0,
		"is_blocked": false,
		"is_counter": false,
		"angle_deg": 0.0,
	}
	await get_tree().create_timer(0.80).timeout
	if _clash_seq_id != seq_id:
		return
	await _play_exit_tween(seq_id)
	if _clash_seq_id != seq_id:
		return
	visible = false
	clash_resolved.emit(clash_res)


func _reset_ring_visual_and_prompt(is_defend: bool, prompt_text: String) -> void:
	_reset_ring_visual_state(is_defend)
	if prompt_lbl:
		prompt_lbl.text = prompt_text


func _play_drop_in_anim(quick: bool) -> void:
	if not ring_anchor:
		return
	if _drop_tween and _drop_tween.is_valid():
		_drop_tween.kill()
	if quick or debug_skip_drop_delay:
		ring_anchor.offset_top = REST_OFFSET_TOP
		ring_anchor.offset_bottom = REST_OFFSET_BOTTOM
		ring_anchor.scale = Vector2.ONE
		return

	# Match Unity BattleRingSquash.anim drop-in + squash/rebound/settle
	ring_anchor.offset_top = REST_OFFSET_TOP - 280.0
	ring_anchor.offset_bottom = REST_OFFSET_BOTTOM - 280.0
	ring_anchor.scale = Vector2(0.76, 1.24)
	_drop_tween = create_tween()
	_drop_tween.set_parallel(true)
	_drop_tween.tween_property(ring_anchor, "offset_top", REST_OFFSET_TOP, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_drop_tween.tween_property(ring_anchor, "offset_bottom", REST_OFFSET_BOTTOM, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_drop_tween.tween_property(ring_anchor, "scale", Vector2(1.0, 1.0), 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_drop_tween.set_parallel(false)
	_drop_tween.tween_property(ring_anchor, "scale", Vector2(1.24, 0.78), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_drop_tween.tween_property(ring_anchor, "scale", Vector2(0.92, 1.12), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_drop_tween.tween_property(ring_anchor, "scale", Vector2.ONE, 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _run_zero_attack_sequence(seq_id: int, sectors: Array) -> void:
	_resolved = true
	_stop_prompt_pulse()
	var cfg := WheelConfig.create_custom(sectors, 0.0)
	spinner.setup(cfg)
	needle_pivot.rotation_degrees = 0.0

	_play_sfx_path(SFX_RING_DROP_PATH, -2.0)
	_play_drop_in_anim(debug_skip_drop_delay)
	if not debug_skip_drop_delay:
		await get_tree().create_timer(0.55).timeout
		if _clash_seq_id != seq_id:
			return

	_apply_missed_dim()
	_play_sfx_path(SFX_RING_MISS_PATH)
	_set_callout_style("Zero Attack :(", Color.WHITE, Color(0.05, 0.05, 0.05, 1.0))

	var clash_res := {
		"id": "miss",
		"name": "Zero Attack :(",
		"mode": "attack",
		"multiplier": 0.0,
		"base_damage": 0,
		"final_damage": 0,
		"counter_damage": 0,
		"is_blocked": false,
		"is_counter": false,
		"no_attack": true,
		"angle_deg": 0.0,
	}
	await get_tree().create_timer(0.45).timeout
	if _clash_seq_id != seq_id:
		return
	await _play_exit_tween(seq_id)
	if _clash_seq_id != seq_id:
		return
	visible = false
	clash_resolved.emit(clash_res)


func _launch_wheel(seq_id: int, sectors: Array, speed_deg_sec: float, force_quick: bool) -> void:
	var cfg := WheelConfig.create_custom(sectors, speed_deg_sec)
	cfg.instant_stop = true
	cfg.min_spin_time = 0.0
	spinner.setup(cfg)
	needle_pivot.rotation_degrees = 0.0

	var is_gm_quick: bool = (GameManager.get("wheel_mode") == "QUICK") if GameManager else false
	_is_quick_mode = force_quick or is_gm_quick
	_start_prompt_pulse()

	_play_sfx_path(SFX_RING_DROP_PATH, -2.0)
	_play_drop_in_anim(_is_quick_mode)

	var pre_spin_delay := 0.0 if debug_skip_drop_delay else (0.18 if _is_quick_mode else 0.72)
	if pre_spin_delay > 0.0:
		await get_tree().create_timer(pre_spin_delay).timeout
		if _clash_seq_id != seq_id or _resolved:
			return

	_can_tap = true
	spinner.start_spin()
	_start_timer_audio()

	if _is_quick_mode:
		var t := get_tree().create_timer(0.28)
		t.timeout.connect(func():
			if _clash_seq_id == seq_id and visible and not _resolved and spinner and spinner.state == WheelSpinner.State.SPINNING:
				spinner.stop_spin()
		)


func _input(event: InputEvent) -> void:
	if not visible or _resolved or not _can_tap or _is_quick_mode:
		return
	if event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and event.keycode == KEY_SPACE):
		_stop_wheel()


func _on_gui_input(event: InputEvent) -> void:
	if not visible or _resolved or not _can_tap or _is_quick_mode:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_stop_wheel()
		accept_event()


func _stop_wheel() -> void:
	if spinner and spinner.state == WheelSpinner.State.SPINNING:
		spinner.stop_spin()


func _on_spinner_revolution_completed(rev_count: int) -> void:
	if not visible or _resolved or _is_quick_mode:
		return
	if rev_count >= MAX_REVOLUTIONS:
		if spinner:
			spinner.state = WheelSpinner.State.RESOLVED
		_resolve_outcome({
			"id": "miss",
			"name": "MISSED",
			"multiplier": 1.0 if _is_defend_mode else 0.0,
			"angle_deg": spinner.current_angle_deg if spinner else 0.0,
		})


func _on_spinner_completed(result: Dictionary) -> void:
	_resolve_outcome(result)


func _resolve_outcome(result: Dictionary) -> void:
	if _resolved:
		return
	var seq_id := _clash_seq_id
	_resolved = true
	_can_tap = false
	_stop_prompt_pulse()
	if prompt_lbl:
		prompt_lbl.visible = true
		prompt_lbl.modulate.a = 0.0
	_stop_timer_audio_delayed(seq_id, 0.30)

	var s_id := str(result.get("id", "hit"))
	var mult := float(result.get("multiplier", 1.0))
	var final_damage: int = 0
	var counter_damage: int = 0
	var is_blocked := false
	var is_counter := false

	if _is_defend_mode:
		if s_id == "crit":
			is_counter = true
			final_damage = 0
			counter_damage = _defender_atk
		elif s_id == "hit":
			is_blocked = true
			final_damage = 0
		else:
			final_damage = _current_base_damage
	else:
		final_damage = int(round(_current_base_damage * mult))

	if s_id == "crit":
		_play_sfx_path(SFX_RING_HIT_PATH)
		_play_sfx_path(SFX_RING_CRIT_PATH)
	elif s_id == "hit":
		_play_sfx_path(SFX_RING_HIT_PATH)
	else:
		_play_sfx_path(SFX_RING_MISS_PATH)
		_apply_missed_dim()

	_show_wheel_outcome_fx(s_id, seq_id)

	var clash_res := {
		"id": s_id,
		"name": str(result.get("name", "HIT")),
		"mode": "defend" if _is_defend_mode else "attack",
		"multiplier": mult,
		"base_damage": _current_base_damage,
		"final_damage": final_damage,
		"counter_damage": counter_damage,
		"is_blocked": is_blocked,
		"is_counter": is_counter,
		"angle_deg": float(result.get("angle_deg", 0.0)),
	}

	await get_tree().create_timer(0.32).timeout
	if _clash_seq_id != seq_id:
		return
	await _play_exit_tween(seq_id)
	if _clash_seq_id != seq_id:
		return

	if _timer_audio:
		_timer_audio.stop()
	visible = false
	modulate = Color.WHITE
	if prompt_lbl:
		prompt_lbl.modulate.a = 1.0
	_stop_prompt_pulse()
	if star_burst_fx:
		star_burst_fx.visible = false
	if ring_base_dup_fx:
		ring_base_dup_fx.visible = false
	if undefended_fx:
		undefended_fx.visible = false
	if result_callout:
		result_callout.visible = false
	clash_resolved.emit(clash_res)


func _play_exit_tween(seq_id: int) -> void:
	if not ring_anchor:
		return
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring_anchor, "offset_top", REST_OFFSET_TOP + 220.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(ring_anchor, "offset_bottom", REST_OFFSET_BOTTOM + 220.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "modulate:a", 0.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	if _clash_seq_id != seq_id:
		return
	modulate.a = 1.0
	if prompt_lbl:
		prompt_lbl.modulate.a = 1.0


## Unity BattleScene.unity &5118 TapToAttack: TweenAlpha EaseInOut PingPong 1.0 <-> 0.3 over 0.5s.
func _start_prompt_pulse() -> void:
	_stop_prompt_pulse()
	if not prompt_lbl or _is_quick_mode or prompt_lbl.text == "":
		return
	prompt_lbl.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_prompt_pulse_tween = create_tween().set_loops()
	_prompt_pulse_tween.tween_property(prompt_lbl, "modulate:a", 0.3, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_prompt_pulse_tween.tween_property(prompt_lbl, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _stop_prompt_pulse() -> void:
	if _prompt_pulse_tween and _prompt_pulse_tween.is_valid():
		_prompt_pulse_tween.kill()
	_prompt_pulse_tween = null
	if prompt_lbl:
		prompt_lbl.modulate.a = 1.0


func _set_callout_style(txt: String, col: Color, out_col: Color) -> void:
	if not result_callout:
		return
	result_callout.text = txt
	if result_callout.label_settings:
		result_callout.label_settings.font_color = col
		result_callout.label_settings.outline_color = out_col
	result_callout.visible = true
	result_callout.scale = Vector2(0.55, 0.55)
	create_tween().tween_property(result_callout, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _show_wheel_outcome_fx(s_id: String, seq_id: int) -> void:
	# Subtle hit/miss impact jolt on RingAnchor
	if ring_anchor:
		var shake_tw := create_tween()
		shake_tw.tween_property(ring_anchor, "offset_left", -158.0, 0.03)
		shake_tw.tween_property(ring_anchor, "offset_left", -148.0, 0.03)
		shake_tw.tween_property(ring_anchor, "offset_left", -153.0, 0.04)

	# Expanding Ring_Base_DupFX flash on Hit / Crit
	if ring_base_dup_fx and (s_id == "hit" or s_id == "crit"):
		ring_base_dup_fx.visible = true
		ring_base_dup_fx.scale = Vector2.ONE
		ring_base_dup_fx.modulate = Color(0.55, 1.0, 0.65, 0.90) if s_id == "crit" else Color(0.25, 0.90, 0.35, 0.78)
		var dup_tw := create_tween()
		dup_tw.set_parallel(true)
		var target_s := 1.55 if s_id == "crit" else 1.38
		dup_tw.tween_property(ring_base_dup_fx, "scale", Vector2(target_s, target_s), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		dup_tw.tween_property(ring_base_dup_fx, "modulate:a", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if star_burst_fx:
		star_burst_fx.visible = (s_id == "crit" or s_id == "hit")
		if star_burst_fx.visible:
			star_burst_fx.scale = Vector2(0.55, 0.55)
			star_burst_fx.modulate = Color(1.0, 1.0, 1.0, 0.95 if s_id == "crit" else 0.72)
			var tw_fx := create_tween()
			tw_fx.set_parallel(true)
			tw_fx.tween_property(star_burst_fx, "scale", Vector2(1.22, 1.22), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw_fx.tween_property(star_burst_fx, "modulate:a", 0.0, 0.30)

	# Exact Unity callouts from EN_Scenes.bytes + CWBattleSequenceController:
	# Crit/Counter -> "Perfect!" (White + Cyan)
	# Hit/Block    -> "Good!" (Yellow + Orange)
	# Miss/Timeout -> "Missed!" (White + Black)
	if _clash_seq_id != seq_id:
		return
	if s_id == "crit":
		_set_callout_style("Perfect!", Color.WHITE, Color(0.0, 0.86, 1.0, 1.0))
	elif s_id == "hit":
		_set_callout_style("Good!", Color(1.0, 0.92, 0.14, 1.0), Color(0.88, 0.34, 0.04, 1.0))
	else:
		_set_callout_style("Missed!", Color.WHITE, Color(0.05, 0.05, 0.05, 1.0))
