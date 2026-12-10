extends Control
class_name BattleModals

## Hosts in-match Card Wars modals & turn banners matching original screenshots:
##   - TurnBanner ("Your Turn" 3D ribbon+burst+cards Take 001_18 & "Opponent's Turn" 3D skull Take 001_19)
##   - CurrentQuestModal (GoldPlaque, "Achievable" status, 3 stars, live counters)
##   - DiscardPileModal ("Player's Discard Pile" card grid)
##   - LeaveBattleModal ("Leave this Battle?" QUIT / DON'T QUIT)
##   - UnusedMagicWarning ("End Turn with unused Magic?" YES / NO)

signal quit_battle_confirmed
signal force_battle_confirmed
signal replace_confirmed
signal replace_cancelled
signal modal_closed
signal ability_confirmed
signal ability_cancelled
signal info_dismissed
signal loot_collect_tapped
signal hand_zoom_closed

const FONT_MAIN: FontFile = preload("res://assets/fonts/KBPlanetEarth.ttf")
const CardViewScene: PackedScene = preload("res://scenes/components/CardView.tscn")
const StarConditionEvaluator = preload("res://src/systems/node_map_system/StarConditionEvaluator.gd")

const CLIP_YOUR_TURN: StringName = &"Take 001_18"
const CLIP_OPP_TURN: StringName = &"Take 001_19"
const CLIP_ATTACK: StringName = &"Battle_Attack"
const CLIP_DEFEND: StringName = &"Battle_Defend"
const CLIP_DAMAGE_BURST: StringName = &"Take 001_16"
const TEX_STAR_FULL: Texture2D = preload("res://assets/textures/battle/FX_QuestStar_PNG.png")
const TEX_QUEST_STAR_FULL: Texture2D = preload("res://assets/textures/battle/hud/UI_Star_Full.png")
const TEX_QUEST_STAR_EMPTY: Texture2D = preload("res://assets/textures/battle/hud/UI_Star_Empty.png")
const TEX_QUEST_COND_BOX: Texture2D = preload("res://assets/textures/battle/hud/QuestCondition_Box.png")
const TEX_GOLD_PLAQUE: Texture2D = preload("res://assets/textures/battle/hud/GoldPlaque.png")
const TEX_EMPTY_CARD_SLOT: Texture2D = preload("res://assets/textures/battle/hud/EmptyCardSlot.png")
const TEX_POPUP_BLUE: Texture2D = preload("res://assets/textures/battle/hud/PopUpSprite_2.png")
const TEX_BTN_GREEN: Texture2D = preload("res://assets/textures/battle/hud/uiButtonGreen.png")
const TEX_BTN_RED: Texture2D = preload("res://assets/textures/battle/hud/uiButtonRed.png")
const TEX_FLOOP_BG: Texture2D = preload("res://assets/textures/battle/hud/FloopPanel_BG.png")
const TEX_FLOOP_INFO: Texture2D = preload("res://assets/textures/battle/hud/FloopInfo.png")
const TEX_QUEST_FRAME: Texture2D = preload("res://assets/textures/battle/hud/QuestInfo_BG.png")
const TEX_QUEST_SMALL_FRAME: Texture2D = preload("res://assets/textures/battle/hud/QuestInfo_BG2_Small.png")
const TEX_FLOOP_COST: Texture2D = preload("res://assets/textures/battle/hud/FloopCostBadge.png")
const TEX_SUMMON_CORN: Texture2D = preload("res://assets/textures/battle/hud/SummonPanelCorn.png")
const TEX_SUMMON_COTTON: Texture2D = preload("res://assets/textures/battle/hud/SummonPanelCotton.png")
const TEX_SUMMON_PLAINS: Texture2D = preload("res://assets/textures/battle/hud/SummonPanelPlains.png")
const TEX_SUMMON_SAND: Texture2D = preload("res://assets/textures/battle/hud/SummonPanelSand.png")
const TEX_SUMMON_SWAMP: Texture2D = preload("res://assets/textures/battle/hud/SummonPanelSwamp.png")
const TEX_SUMMON_COLORLESS: Texture2D = preload("res://assets/textures/battle/hud/SummonPanelColorless.png")
const TEX_TYPE_CREATURE: Texture2D = preload("res://assets/textures/battle/hud/IconCreatures.png")
const TEX_TYPE_BUILDING: Texture2D = preload("res://assets/textures/battle/hud/IconBuildings.png")
const TEX_TYPE_SPELL: Texture2D = preload("res://assets/textures/battle/hud/IconSpells.png")
const TEX_BOOK: Texture2D = preload("res://assets/textures/battle/hud/Book.png")
const TEX_TEXTBOX_BLUE: Texture2D = preload("res://assets/textures/battle/hud/TextBoxBlue.png")

@onready var dimmer: ColorRect = $Dimmer

@onready var turn_banner_viewport: SubViewportContainer = $TurnBannerViewportContainer
@onready var your_turn_banner: Node3D = $TurnBannerViewportContainer/SubViewport/Battle_YourTurn
@onready var opp_turn_banner: Node3D = $TurnBannerViewportContainer/SubViewport/Battle_OpponentsTurn
@onready var attack_banner: Node3D = $TurnBannerViewportContainer/SubViewport/Battle_Attack
@onready var defend_banner: Node3D = $TurnBannerViewportContainer/SubViewport/Battle_Defend
@onready var fx_damage_p1: Node3D = get_node_or_null("TurnBannerViewportContainer/SubViewport/FxDamageBattle_P1")
@onready var fx_damage_p2: Node3D = get_node_or_null("TurnBannerViewportContainer/SubViewport/FxDamageBattle_P2")

@onready var quest_modal: Control = $CurrentQuestModal
@onready var quest_frame: Panel = $CurrentQuestModal/Frame
@onready var quest_plaque: TextureRect = $CurrentQuestModal/Frame/Plaque
@onready var quest_cond_lbl: Label = $CurrentQuestModal/Frame/ConditionLabel
@onready var quest_status_lbl: Label = $CurrentQuestModal/Frame/StatusLabel
@onready var quest_pass_pill: NinePatchRect = $CurrentQuestModal/Frame/PassFailPill
@onready var quest_pass_lbl: Label = $CurrentQuestModal/Frame/PassFailPill/PassFailLabel
@onready var quest_stars_row: HBoxContainer = $CurrentQuestModal/Frame/StarsRow
@onready var quest_close_btn: Button = $CurrentQuestModal/Frame/CloseBtn

@onready var discard_modal: Control = $DiscardPileModal
@onready var discard_frame: Panel = $DiscardPileModal/Frame
@onready var discard_title_lbl: Label = $DiscardPileModal/Frame/TitleLabel
@onready var discard_scroll: ScrollContainer = $DiscardPileModal/Frame/Scroll
@onready var discard_grid: GridContainer = $DiscardPileModal/Frame/Scroll/Grid
@onready var discard_empty_lbl: Label = $DiscardPileModal/Frame/EmptyLabel
@onready var discard_close_btn: Button = $DiscardPileModal/Frame/CloseBtn

@onready var leave_modal: Control = $LeaveBattleModal
@onready var leave_quit_btn: Button = $LeaveBattleModal/Frame/Buttons/QuitBtn
@onready var leave_stay_btn: Button = $LeaveBattleModal/Frame/Buttons/StayBtn

@onready var magic_warn_modal: Control = $UnusedMagicModal
@onready var magic_yes_btn: Button = $UnusedMagicModal/Frame/Buttons/YesBtn
@onready var magic_no_btn: Button = $UnusedMagicModal/Frame/Buttons/NoBtn

@onready var replace_modal: Control = $ReplaceModal
@onready var replace_from_lbl: Label = $ReplaceModal/Frame/FromLabel
@onready var replace_to_lbl: Label = $ReplaceModal/Frame/ToLabel
@onready var replace_no_btn: Button = $ReplaceModal/Frame/Buttons/NoBtn
@onready var replace_yes_btn: Button = $ReplaceModal/Frame/Buttons/YesBtn

var _your_turn_anim: AnimationPlayer = null
var _opp_turn_anim: AnimationPlayer = null
var _attack_anim: AnimationPlayer = null
var _defend_anim: AnimationPlayer = null
var _fx_damage_p1_anim: AnimationPlayer = null
var _fx_damage_p2_anim: AnimationPlayer = null
var _turn_seq_id: int = 0
var _waiting_banner_seq: int = -1
var _slide_tween: Tween = null
var _slide_animating: bool = false
var _quest_tween: Tween = null
var _quest_closing: bool = false
var _quest_stars: Array[TextureRect] = []
var _discard_row_box: HBoxContainer = null
var _discard_select_cb: Callable = Callable()
var _discard_press_pos: Vector2 = Vector2.ZERO
var _discard_dragging: bool = false
var _discard_drag_scroll_x: int = 0
var _discard_card_consumed_click: bool = false

signal battle_banner_finished

var _info_backdrop: Control = null
var _card_info_bar: Control = null
var _ci_bg_patch: NinePatchRect = null
var _ci_tween: Tween = null
var _ci_closing: bool = false
var _ci_title: Label = null
var _ci_portrait: TextureRect = null
var _ci_desc: Label = null
var _ci_atk_lbl: Label = null
var _ci_type_lbl: Label = null
var _ci_def_lbl: Label = null
var _ci_type_icon: TextureRect = null
var _ab_bg_tint: NinePatchRect = null

var _ability_banner: Control = null
var _ab_bg_fill: StyleBoxFlat = null
var _ab_header_strip: ColorRect = null
var _ab_footer_strip: ColorRect = null
var _ab_title: Label = null
var _ab_portrait: TextureRect = null
var _ab_desc: Label = null
var _ab_subtitle: Label = null
var _ab_book_badge: TextureRect = null
var _ab_book_lbl: Label = null

var _ability_confirm_bar: Control = null
var _ac_question: Label = null
var _ac_yes_btn: Button = null
var _ac_no_btn: Button = null
var _ac_cost_orb: TextureRect = null
var _ac_cost_lbl: Label = null

const HAND_ZOOM_SIZE := Vector2(432.0, 612.0)
const HAND_ZOOM_DURATION := 0.2
var _hand_zoom_overlay: Control = null
var _hand_zoom_holder: Control = null
var _hand_zoom_tween: Tween = null
var _hand_zoom_tweening: bool = false
var _hand_zoom_source: Control = null
var _ab_tween: Tween = null
var _ac_tween: Tween = null
var _ab_closing: bool = false
var _ac_closing: bool = false
var _loot_collect_overlay: Control = null
var _loot_collect_lbl: Label = null
var _loot_collect_pulse_tw: Tween = null
var _loot_collect_waiting: bool = false


const SFX_UI_SELECT: String = "res://assets/audio/sfx/UI_Select.wav"
const SFX_CANCEL: String = "res://assets/audio/sfx/Cancel.wav"


func _play_ui_sfx(wav_path: String, volume_db: float = -4.0) -> void:
	if Audio and ResourceLoader.exists(wav_path):
		Audio.play_sfx(load(wav_path), volume_db)


func _ready() -> void:
	z_index = 80
	dimmer.visible = false
	_your_turn_anim = _setup_turn_banner_anim(your_turn_banner, CLIP_YOUR_TURN)
	_opp_turn_anim = _setup_turn_banner_anim(opp_turn_banner, CLIP_OPP_TURN)
	_attack_anim = _setup_turn_banner_anim(attack_banner, CLIP_ATTACK, true)
	_defend_anim = _setup_turn_banner_anim(defend_banner, CLIP_DEFEND, true)
	_fx_damage_p1_anim = _setup_damage_burst_anim(fx_damage_p1)
	_fx_damage_p2_anim = _setup_damage_burst_anim(fx_damage_p2)
	_stop_turn_banners()
	quest_modal.visible = false
	discard_modal.visible = false
	_discard_select_cb = Callable()
	leave_modal.visible = false
	magic_warn_modal.visible = false
	if replace_modal:
		replace_modal.visible = false

	quest_close_btn.pressed.connect(func():
		_close_current_quest()
	)
	quest_modal.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_close_current_quest()
	)
	discard_close_btn.pressed.connect(func():
		_play_ui_sfx(SFX_CANCEL)
		close_all_modals()
	)
	leave_stay_btn.pressed.connect(func():
		if _slide_animating:
			return
		_play_ui_sfx(SFX_CANCEL)
		_close_slide_modal(leave_modal)
	)
	leave_quit_btn.pressed.connect(func():
		if _slide_animating:
			return
		_play_ui_sfx(SFX_UI_SELECT)
		close_all_modals()
		quit_battle_confirmed.emit()
	)
	magic_no_btn.pressed.connect(func():
		if _slide_animating:
			return
		_play_ui_sfx(SFX_CANCEL)
		_close_slide_modal(magic_warn_modal)
	)
	magic_yes_btn.pressed.connect(func():
		if _slide_animating:
			return
		_play_ui_sfx(SFX_UI_SELECT)
		_close_slide_modal(magic_warn_modal, func():
			force_battle_confirmed.emit()
		)
	)
	if replace_no_btn:
		replace_no_btn.pressed.connect(func():
			if _slide_animating:
				return
			_play_ui_sfx(SFX_CANCEL)
			_close_slide_modal(replace_modal, func():
				replace_cancelled.emit()
			)
		)
	if replace_yes_btn:
		replace_yes_btn.pressed.connect(func():
			if _slide_animating:
				return
			_play_ui_sfx(SFX_UI_SELECT)
			_close_slide_modal(replace_modal, func():
				replace_confirmed.emit()
			)
		)
	_style_confirm_modals()
	_style_current_quest_modal()
	_style_discard_modal()
	_build_inspection_and_confirm_ui()


func is_any_modal_open() -> bool:
	return quest_modal.visible or discard_modal.visible or leave_modal.visible or magic_warn_modal.visible or (replace_modal != null and replace_modal.visible) or is_hand_zoom_open()


func is_hand_zoom_open() -> bool:
	return _hand_zoom_overlay != null and _hand_zoom_overlay.visible or (_ability_confirm_bar != null and _ability_confirm_bar.visible) or (_ability_banner != null and _ability_banner.visible)


func is_fullscreen_modal_open() -> bool:
	return quest_modal.visible or discard_modal.visible or leave_modal.visible or magic_warn_modal.visible or (replace_modal != null and replace_modal.visible)


func is_inspection_open() -> bool:
	return (_card_info_bar != null and _card_info_bar.visible and not _ci_closing) or (_ability_confirm_bar != null and _ability_confirm_bar.visible) or (_ability_banner != null and _ability_banner.visible)


func _stop_slide_tween() -> void:
	if _slide_tween and _slide_tween.is_valid():
		_slide_tween.kill()
	_slide_tween = null
	_slide_animating = false
	dimmer.modulate.a = 1.0
	leave_modal.position = Vector2.ZERO
	magic_warn_modal.position = Vector2.ZERO
	discard_modal.position = Vector2.ZERO
	if replace_modal:
		replace_modal.position = Vector2.ZERO


func _stop_quest_tween() -> void:
	if _quest_tween and _quest_tween.is_valid():
		_quest_tween.kill()
	_quest_tween = null
	_quest_closing = false
	if quest_frame:
		quest_frame.scale = Vector2.ONE


func close_all_modals() -> void:
	_stop_slide_tween()
	_stop_quest_tween()
	_stop_turn_banners()
	dimmer.visible = false
	quest_modal.visible = false
	discard_modal.visible = false
	_discard_select_cb = Callable()
	leave_modal.visible = false
	magic_warn_modal.visible = false
	if replace_modal:
		replace_modal.visible = false
	close_hand_card_zoom(false)
	dismiss_inspection(false)
	modal_closed.emit()


func _get_confirm_bar_rest_y() -> float:
	var vp_h: float = maxf(get_viewport_rect().size.y, 720.0)
	return vp_h - 140.0


func _get_confirm_bar_offscreen_y() -> float:
	var vp_h: float = maxf(get_viewport_rect().size.y, 720.0)
	return vp_h + 24.0


func _stop_inspect_tweens() -> void:
	if _ab_tween and _ab_tween.is_valid():
		_ab_tween.kill()
	_ab_tween = null
	_ab_closing = false
	if _ac_tween and _ac_tween.is_valid():
		_ac_tween.kill()
	_ac_tween = null
	_ac_closing = false
	if _ability_banner:
		_ability_banner.position.y = 4.0
	if _ability_confirm_bar:
		_ability_confirm_bar.position.y = _get_confirm_bar_rest_y()
	if _ci_tween and _ci_tween.is_valid():
		_ci_tween.kill()
	_ci_tween = null
	_ci_closing = false
	if _card_info_bar:
		var vp_h: float = maxf(get_viewport_rect().size.y, 720.0)
		_card_info_bar.position.y = vp_h - 221.0


func _animate_ability_banner_in() -> void:
	if _ab_tween and _ab_tween.is_valid():
		_ab_tween.kill()
	_ab_closing = false
	if _ability_banner == null:
		return
	_ability_banner.visible = true
	_ability_banner.position.y = -200.0
	_ab_tween = create_tween()
	_ab_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_ab_tween.tween_property(_ability_banner, "position:y", 4.0, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_ab_tween.tween_callback(func(): _ab_tween = null)


func _animate_confirm_bar_in() -> void:
	if _ac_tween and _ac_tween.is_valid():
		_ac_tween.kill()
	_ac_closing = false
	if _ability_confirm_bar == null:
		return
	_ability_confirm_bar.visible = true
	_ability_confirm_bar.position.y = _get_confirm_bar_offscreen_y()
	_ac_tween = create_tween()
	_ac_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	# Matches Unity Q_10_YesNoAbility / Q_2_YesNo: 0.3s delay then 0.3s EaseInOut slide up
	_ac_tween.tween_interval(0.3)
	_ac_tween.tween_property(_ability_confirm_bar, "position:y", _get_confirm_bar_rest_y(), 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_ac_tween.tween_callback(func(): _ac_tween = null)


func _animate_confirm_bar_out() -> void:
	if _ability_confirm_bar == null or not _ability_confirm_bar.visible:
		return
	if _ac_tween and _ac_tween.is_valid():
		_ac_tween.kill()
	_ac_closing = true
	_ac_tween = create_tween()
	_ac_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_ac_tween.tween_property(_ability_confirm_bar, "position:y", _get_confirm_bar_offscreen_y(), 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_ac_tween.tween_callback(func():
		_ac_closing = false
		_ac_tween = null
		if _ability_confirm_bar:
			_ability_confirm_bar.visible = false
			_ability_confirm_bar.position.y = _get_confirm_bar_rest_y()
	)


func dismiss_inspection(emit_signal: bool = true) -> void:
	_stop_inspect_tweens()
	if _info_backdrop:
		_info_backdrop.visible = false
	if _card_info_bar:
		_card_info_bar.visible = false
	if _ability_banner:
		_ability_banner.visible = false
	if _ability_confirm_bar:
		_ability_confirm_bar.visible = false
	if emit_signal:
		info_dismissed.emit()


func dismiss_ability_animated(emit_signal: bool = false) -> void:
	## Slides out top Ability banner & bottom confirm bar matching Unity reverse TweenPosition (0.3s).
	if _info_backdrop:
		_info_backdrop.visible = false
	if _ability_confirm_bar and _ability_confirm_bar.visible and not _ac_closing:
		_animate_confirm_bar_out()
	if _ability_banner and _ability_banner.visible and not _ab_closing:
		if _ab_tween and _ab_tween.is_valid():
			_ab_tween.kill()
		_ab_closing = true
		_ab_tween = create_tween()
		_ab_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_ab_tween.tween_property(_ability_banner, "position:y", -200.0, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_ab_tween.tween_callback(func():
			_ab_closing = false
			_ab_tween = null
			if _ability_banner:
				_ability_banner.visible = false
				_ability_banner.position.y = 4.0
			if emit_signal:
				info_dismissed.emit()
		)
	elif emit_signal:
		info_dismissed.emit()


func hide_ability_confirm_bar_only() -> void:
	## Matches Unity Q_2_YesNo / Q_10_YesNoAbility reverse tween on "Yes" click while keeping top banner visible.
	if _info_backdrop:
		_info_backdrop.visible = false
	_animate_confirm_bar_out()


func _setup_turn_banner_anim(banner_root: Node3D, clip_name: StringName, use_alpha_scissor: bool = false) -> AnimationPlayer:
	if not banner_root:
		return null
	if use_alpha_scissor:
		# Battle_Banners_Atlas.png stores 4-bit alpha (max 240/255 = 0.94), which glTF's default
		# ALPHA_DEPTH_PRE_PASS treats as translucent and fails to depth-cull behind text/sparks.
		for child in banner_root.find_children("*", "MeshInstance3D", true, false):
			var mi := child as MeshInstance3D
			var base_mat := mi.get_active_material(0) as StandardMaterial3D
			if base_mat:
				var mat := base_mat.duplicate() as StandardMaterial3D
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mat.alpha_scissor_threshold = 0.35
				mi.material_override = mat
	var anim_player := banner_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if not anim_player:
		return null
	var anim_res := anim_player.get_animation(clip_name)
	if anim_res:
		anim_res.loop_mode = Animation.LOOP_NONE
	anim_player.animation_finished.connect(_on_turn_banner_anim_finished)
	return anim_player


func _setup_damage_burst_anim(burst_root: Node3D) -> AnimationPlayer:
	if not burst_root:
		return null
	for child in burst_root.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		var base_mat := mi.get_active_material(0) as StandardMaterial3D
		if base_mat:
			var mat := base_mat.duplicate() as StandardMaterial3D
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			mat.alpha_scissor_threshold = 0.25
			mi.material_override = mat
	var anim_player := burst_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if not anim_player:
		return null
	var anim_res := anim_player.get_animation(CLIP_DAMAGE_BURST)
	if anim_res:
		anim_res.loop_mode = Animation.LOOP_NONE
	anim_player.animation_finished.connect(func(_anim_name: StringName):
		burst_root.visible = false
		_refresh_banner_viewport_visibility()
	)
	return anim_player


func _refresh_banner_viewport_visibility() -> void:
	if not turn_banner_viewport:
		return
	var any_vis := false
	for bn in [your_turn_banner, opp_turn_banner, attack_banner, defend_banner, fx_damage_p1, fx_damage_p2]:
		if bn and bn.visible:
			any_vis = true
			break
	turn_banner_viewport.visible = any_vis


func play_damage_burst_3d(target_is_player: bool) -> void:
	## Plays the 3D FxDamageBattle (Take 001_16: Star, Ring, Red Flash, Poof 1..4) on TargetP1 (-3.5) or TargetP2 (+3.5).
	var node: Node3D = fx_damage_p1 if target_is_player else fx_damage_p2
	var ap: AnimationPlayer = _fx_damage_p1_anim if target_is_player else _fx_damage_p2_anim
	if node == null or ap == null or not ap.has_animation(CLIP_DAMAGE_BURST):
		return
	if turn_banner_viewport:
		turn_banner_viewport.visible = true
	node.visible = true
	ap.stop()
	ap.play(CLIP_DAMAGE_BURST)
	ap.seek(0.0, true)


func _stop_turn_banners() -> void:
	_turn_seq_id += 1
	for ap in [_your_turn_anim, _opp_turn_anim, _attack_anim, _defend_anim]:
		if ap:
			ap.stop()
	for bn in [your_turn_banner, opp_turn_banner, attack_banner, defend_banner]:
		if bn:
			bn.visible = false
	_refresh_banner_viewport_visibility()
	if _waiting_banner_seq != -1:
		_waiting_banner_seq = -1
		battle_banner_finished.emit()


func _on_turn_banner_anim_finished(_anim_name: StringName) -> void:
	_stop_turn_banners()


func _play_overlay_banner(banner_node: Node3D, anim_player: AnimationPlayer, clip_name: StringName, sfx_path: String, fallback_secs: float) -> int:
	_stop_turn_banners()
	var seq := _turn_seq_id

	if Audio and ResourceLoader.exists(sfx_path):
		Audio.play_sfx(load(sfx_path), -4.0)

	if turn_banner_viewport:
		turn_banner_viewport.visible = true
	if banner_node:
		banner_node.visible = true

	if banner_node and anim_player and anim_player.has_animation(clip_name):
		anim_player.play(clip_name)
		anim_player.seek(0.0, true)
	else:
		var t := get_tree().create_timer(fallback_secs)
		t.timeout.connect(func():
			if seq == _turn_seq_id:
				_stop_turn_banners()
		)
	return seq


func play_turn_banner(is_player_turn: bool, _include_draw_card: bool = true) -> void:
	var sfx_path := "res://assets/audio/sfx/SFX_Banner_YourTurn.wav" if is_player_turn else "res://assets/audio/sfx/SFX_Banner_OpponentTurn.wav"
	var active_banner: Node3D = your_turn_banner if is_player_turn else opp_turn_banner
	var active_anim: AnimationPlayer = _your_turn_anim if is_player_turn else _opp_turn_anim
	var clip_name: StringName = CLIP_YOUR_TURN if is_player_turn else CLIP_OPP_TURN
	_play_overlay_banner(active_banner, active_anim, clip_name, sfx_path, 1.1)


func play_battle_banner(is_attack: bool) -> void:
	## Plays the authentic Card Wars 3D/atlas ATTACK! (P1BattleBanner) or DEFEND! (P2BattleBanner) banner + SFX and waits until finished.
	var active_banner: Node3D = attack_banner if is_attack else defend_banner
	var active_anim: AnimationPlayer = _attack_anim if is_attack else _defend_anim
	var clip_name: StringName = CLIP_ATTACK if is_attack else CLIP_DEFEND
	var seq := _play_overlay_banner(active_banner, active_anim, clip_name, "res://assets/audio/sfx/SFX_Banner_Battle.wav", 1.0)
	_waiting_banner_seq = seq
	get_tree().create_timer(1.25).timeout.connect(func():
		if _waiting_banner_seq == seq:
			_stop_turn_banners()
	)
	await battle_banner_finished


func _style_current_quest_modal() -> void:
	## Matches Unity BattleScene M_10_QuestInfo: QuestCondition_Box (556x276), GoldPlaque header (554x74), EmptyCardSlot status pill, 3 stars.
	if quest_frame == null:
		return
	var fsize := Vector2(556.0, 276.0)
	quest_frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	quest_frame.pivot_offset = fsize * 0.5

	var box_np := NinePatchRect.new()
	box_np.texture = TEX_QUEST_COND_BOX
	box_np.patch_margin_left = 34
	box_np.patch_margin_top = 34
	box_np.patch_margin_right = 34
	box_np.patch_margin_bottom = 52
	box_np.size = fsize / 0.75
	box_np.scale = Vector2(0.75, 0.75)
	box_np.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box_np.show_behind_parent = true
	quest_frame.add_child(box_np)
	quest_frame.move_child(box_np, 0)

	if quest_plaque:
		quest_plaque.texture = null
		var plaque_np := NinePatchRect.new()
		plaque_np.texture = TEX_GOLD_PLAQUE
		plaque_np.patch_margin_left = 75
		plaque_np.patch_margin_top = 24
		plaque_np.patch_margin_right = 75
		plaque_np.patch_margin_bottom = 24
		plaque_np.size = Vector2(554.0, 74.0) / 0.54
		plaque_np.scale = Vector2(0.54, 0.54)
		plaque_np.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plaque_np.show_behind_parent = true
		quest_plaque.add_child(plaque_np)
		quest_plaque.move_child(plaque_np, 0)

	if quest_pass_pill:
		quest_pass_pill.texture = TEX_EMPTY_CARD_SLOT
		quest_pass_pill.self_modulate = Color(0.0, 0.0, 0.0, 0.71)
		quest_pass_pill.patch_margin_left = 22
		quest_pass_pill.patch_margin_top = 18
		quest_pass_pill.patch_margin_right = 22
		quest_pass_pill.patch_margin_bottom = 18

	_quest_stars.clear()
	if quest_stars_row:
		for c in quest_stars_row.get_children():
			c.queue_free()
		for i in range(3):
			var st := TextureRect.new()
			st.custom_minimum_size = Vector2(52, 50)
			st.texture = TEX_QUEST_STAR_EMPTY
			st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			st.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			st.mouse_filter = Control.MOUSE_FILTER_IGNORE
			quest_stars_row.add_child(st)
			_quest_stars.append(st)


func _close_current_quest() -> void:
	if not quest_modal.visible or _quest_closing:
		return
	if _quest_tween and _quest_tween.is_valid():
		_quest_tween.kill()
	_quest_closing = true
	var dur := 0.7 * clampf(quest_frame.scale.x, 0.1, 1.0)
	_quest_tween = create_tween()
	_quest_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_quest_tween.tween_property(quest_frame, "scale", Vector2.ZERO, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_quest_tween.tween_callback(func():
		close_all_modals()
	)


func open_current_quest(quest_id: String, live_stats: Dictionary, earned_stars_override: int = -1) -> void:
	close_all_modals()
	dimmer.visible = false
	quest_modal.visible = true
	quest_frame.scale = Vector2.ZERO

	var earned_stars: int = clampi(earned_stars_override if earned_stars_override >= 0 else (GameManager.get_quest_stars(quest_id) if GameManager else 0), 0, 3)
	for i in range(_quest_stars.size()):
		_quest_stars[i].texture = TEX_QUEST_STAR_FULL if i < earned_stars else TEX_QUEST_STAR_EMPTY

	var q_data: Dictionary = Database.get_quest(quest_id) if (quest_id != "" and Database) else {}
	var conditions: Array = q_data.get("conditions", [])

	var cond_text := "All Quests Cleared! Tight!"
	var status_text := ""
	var achievable := true

	if earned_stars < 3:
		if conditions.is_empty():
			cond_text = "Beat your opponent to win a star!"
		else:
			var active_idx := clampi(earned_stars, 0, conditions.size() - 1)
			var eval_stats := live_stats.duplicate(true)
			eval_stats["won"] = true
			var audit: Array = StarConditionEvaluator.audit_star_conditions(conditions, eval_stats)
			if active_idx < audit.size():
				var item: Dictionary = audit[active_idx]
				var cond_id := str(item.get("condition_id", ""))
				cond_text = str(item.get("description", "Beat your opponent to win a star!"))
				achievable = bool(item.get("passed", true))
				var detail := str(item.get("detail", ""))
				if cond_id != "JustWin" and detail != "" and detail != "Match Won":
					status_text = detail

	if quest_cond_lbl:
		quest_cond_lbl.text = cond_text
	if quest_status_lbl:
		quest_status_lbl.text = status_text
		quest_status_lbl.visible = (status_text != "")
	if quest_pass_lbl:
		quest_pass_lbl.text = "Achievable" if achievable else "Failed"
		quest_pass_lbl.add_theme_color_override("font_color", Color(0.0, 1.0, 0.0, 1.0) if achievable else Color(1.0, 0.0, 0.0, 1.0))

	_quest_tween = create_tween()
	_quest_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_quest_tween.tween_property(quest_frame, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_quest_tween.tween_callback(func():
		_quest_tween = null
	)


func open_discard_pile(card_ids: Array[String], title_text: String = "Player's Discard Pile") -> void:
	_open_discard_modal(card_ids, title_text, Callable())


func open_discard_selection(card_ids: Array[String], title_text: String, on_selected: Callable) -> void:
	_open_discard_modal(card_ids, title_text, on_selected)


func _open_discard_modal(card_ids: Array[String], title_text: String, on_selected: Callable) -> void:
	_open_slide_modal(discard_modal)
	_discard_select_cb = on_selected
	discard_title_lbl.text = title_text
	if discard_empty_lbl:
		discard_empty_lbl.visible = false
	_populate_discard_cards(card_ids)


func _populate_discard_cards(card_ids: Array[String]) -> void:
	if _discard_row_box == null:
		return
	for c in _discard_row_box.get_children():
		c.queue_free()

	# Unity UIGrid (arrangement = Vertical, maxPerLine = 2): fill 2 rows per column left-to-right.
	var col_box: VBoxContainer = null
	var idx := 0
	var card_size := Vector2(124.0, 176.0)
	for cid in card_ids:
		var c_data := Database.get_card(cid) if Database else {}
		if c_data.is_empty():
			continue
		if idx % 2 == 0:
			col_box = VBoxContainer.new()
			col_box.add_theme_constant_override("separation", 14)
			col_box.mouse_filter = Control.MOUSE_FILTER_PASS
			_discard_row_box.add_child(col_box)
		var cv := CardViewScene.instantiate()
		cv.mouse_filter = Control.MOUSE_FILTER_PASS
		col_box.add_child(cv)
		if cv.has_method("render_card_at_size"):
			cv.render_card_at_size(c_data, card_size)
		else:
			if cv.has_method("render_card"):
				cv.render_card(c_data)
			cv.custom_minimum_size = card_size
		var card_id_copy := str(cid)
		cv.gui_input.connect(func(ev: InputEvent):
			_on_discard_card_gui_input(ev, card_id_copy)
		)
		idx += 1


func _on_discard_card_gui_input(ev: InputEvent, card_id: String) -> void:
	if not (ev is InputEventMouseButton):
		return
	var mb := ev as InputEventMouseButton
	if mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed:
		_discard_press_pos = get_global_mouse_position()
		_discard_dragging = true
		_discard_drag_scroll_x = discard_scroll.scroll_horizontal if discard_scroll else 0
	else:
		var was_tap := _discard_dragging and get_global_mouse_position().distance_to(_discard_press_pos) < 12.0
		_discard_dragging = false
		if was_tap and _discard_select_cb.is_valid() and not _slide_animating:
			_discard_card_consumed_click = true
			var cb := _discard_select_cb
			_discard_select_cb = Callable()
			_play_ui_sfx(SFX_UI_SELECT)
			_close_slide_modal(discard_modal, func():
				cb.call(card_id)
			)


func _on_discard_backdrop_input(ev: InputEvent) -> void:
	if not discard_modal.visible or _slide_animating:
		return
	if ev is InputEventMouseMotion and _discard_dragging and discard_scroll:
		var dx := int(round(_discard_press_pos.x - get_global_mouse_position().x))
		discard_scroll.scroll_horizontal = maxi(0, _discard_drag_scroll_x + dx)
		return
	if not (ev is InputEventMouseButton):
		return
	var mb := ev as InputEventMouseButton
	if mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed:
		_discard_card_consumed_click = false
		_discard_press_pos = get_global_mouse_position()
		_discard_dragging = true
		_discard_drag_scroll_x = discard_scroll.scroll_horizontal if discard_scroll else 0
	else:
		var was_tap := _discard_dragging and get_global_mouse_position().distance_to(_discard_press_pos) < 12.0
		_discard_dragging = false
		if _discard_card_consumed_click:
			_discard_card_consumed_click = false
			return
		# Unity DiscardCloseButton (10x10 fullscreen collider): tap anywhere closes unless selecting a card.
		if was_tap and not _discard_select_cb.is_valid():
			_play_ui_sfx(SFX_CANCEL)
			_close_slide_modal(discard_modal)


func _apply_riveted_btn_skin(btn: Button, tex: Texture2D, btn_size: Vector2, border_scale: float = 0.72) -> void:
	if btn == null or tex == null:
		return
	var empty_sb := StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", empty_sb)
	btn.add_theme_stylebox_override("hover", empty_sb)
	btn.add_theme_stylebox_override("pressed", empty_sb)
	btn.add_theme_stylebox_override("focus", empty_sb)
	btn.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	btn.add_theme_constant_override("shadow_offset_x", 1)
	btn.add_theme_constant_override("shadow_offset_y", 2)
	btn.add_theme_constant_override("outline_size", 3)
	var np := _make_scaled_ninepatch(tex, btn_size, border_scale, 38, 56, 38)
	np.show_behind_parent = true
	btn.add_child(np)


func _apply_riveted_frame_bg(frame: Panel, fsize: Vector2, frame_scale: float = 0.48) -> Control:
	## Applies Unity PopUpSprite_2 backing inside QuestInfo_BG2_Small riveted steel frame and returns the inner clip Control.
	frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())

	var bg_clip := Control.new()
	bg_clip.position = Vector2(12.0, 10.0)
	bg_clip.size = fsize - Vector2(24.0, 20.0)
	bg_clip.clip_contents = true
	bg_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_clip.show_behind_parent = true
	frame.add_child(bg_clip)
	frame.move_child(bg_clip, 0)

	var inner_bg := _make_scaled_ninepatch(TEX_POPUP_BLUE, bg_clip.size + Vector2(30.0, 16.0), 0.72, 28, 28, 36)
	inner_bg.patch_margin_right = 62
	inner_bg.position = Vector2(-2.0, -2.0)
	bg_clip.add_child(inner_bg)

	var outer_frame := NinePatchRect.new()
	outer_frame.texture = TEX_QUEST_SMALL_FRAME
	outer_frame.patch_margin_left = 58
	outer_frame.patch_margin_top = 52
	outer_frame.patch_margin_right = 65
	outer_frame.patch_margin_bottom = 58
	outer_frame.size = fsize / frame_scale
	outer_frame.scale = Vector2(frame_scale, frame_scale)
	outer_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_frame.show_behind_parent = true
	frame.add_child(outer_frame)
	frame.move_child(outer_frame, 1)
	return bg_clip


func _apply_riveted_modal_skin(modal_root: Control, fsize: Vector2, label_names: Array[String], green_btn: Button, red_btn: Button, btn_size: Vector2) -> void:
	## Shared Unity riveted dialog skin (PopUpSprite_2 backing inside QuestInfo_BG2_Small riveted steel frame).
	var frame := modal_root.get_node_or_null("Frame") as Panel
	if frame == null:
		return
	_apply_riveted_frame_bg(frame, fsize, 0.48)

	for lbl_name in label_names:
		var lbl := frame.get_node_or_null(lbl_name) as Label
		if lbl:
			lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
			lbl.add_theme_constant_override("shadow_offset_x", 1)
			lbl.add_theme_constant_override("shadow_offset_y", 2)
			if lbl_name == "Body":
				lbl.add_theme_constant_override("line_spacing", -1)

	_apply_riveted_btn_skin(green_btn, TEX_BTN_GREEN, btn_size, 0.72)
	_apply_riveted_btn_skin(red_btn, TEX_BTN_RED, btn_size, 0.72)


func _style_discard_modal() -> void:
	## Matches Unity P_2_DiscardPile: QuestInfo_BG2_Small over PopUpSprite_2, dark BG_Title header band,
	## un-outlined white HeaderLabel, no visible X button (fullscreen click-to-close), horizontal 2-row grid.
	if discard_frame == null:
		return
	var fsize := Vector2(760.0, 532.0)
	var bg_clip := _apply_riveted_frame_bg(discard_frame, fsize, 0.44)

	# Dark top header strip (Unity BG_Title EmptyCardSlot alpha ~0.39) behind HeaderLabel
	var header_band := ColorRect.new()
	header_band.position = Vector2(0.0, 0.0)
	header_band.size = Vector2(bg_clip.size.x, 98.0)
	header_band.color = Color(0.04, 0.10, 0.14, 0.34)
	header_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_clip.add_child(header_band)

	if discard_title_lbl:
		discard_title_lbl.offset_top = 20.0
		discard_title_lbl.offset_bottom = 100.0
		discard_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		discard_title_lbl.add_theme_font_size_override("font_size", 52)
		discard_title_lbl.add_theme_color_override("font_color", Color.WHITE)
		discard_title_lbl.add_theme_constant_override("outline_size", 0)
		discard_title_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))

	if discard_close_btn:
		discard_close_btn.visible = false
	if discard_empty_lbl:
		discard_empty_lbl.visible = false

	if discard_grid:
		discard_grid.visible = false
	if discard_scroll:
		discard_scroll.offset_left = 30.0
		discard_scroll.offset_top = 114.0
		discard_scroll.offset_right = -30.0
		discard_scroll.offset_bottom = -24.0
		discard_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		discard_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		discard_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
		_discard_row_box = HBoxContainer.new()
		_discard_row_box.name = "RowBox"
		_discard_row_box.add_theme_constant_override("separation", 18)
		_discard_row_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_discard_row_box.mouse_filter = Control.MOUSE_FILTER_PASS
		discard_scroll.add_child(_discard_row_box)

	for target in [dimmer, discard_modal, discard_frame, discard_scroll]:
		if target:
			target.gui_input.connect(_on_discard_backdrop_input)


func _style_confirm_modals() -> void:
	_apply_riveted_modal_skin(leave_modal, Vector2(492.0, 352.0), ["Title", "Body"], leave_quit_btn, leave_stay_btn, Vector2(176, 94))
	if leave_stay_btn:
		leave_stay_btn.add_theme_constant_override("line_spacing", -5)
	_apply_riveted_modal_skin(magic_warn_modal, Vector2(500.0, 290.0), ["Body"], magic_yes_btn, magic_no_btn, Vector2(172, 90))
	if replace_modal:
		_apply_riveted_modal_skin(replace_modal, Vector2(480.0, 420.0), ["ReplaceLabel", "FromLabel", "WithLabel", "ToLabel"], replace_yes_btn, replace_no_btn, Vector2(176, 94))


func _get_modal_offscreen_y() -> float:
	var vp_h: float = maxf(get_viewport_rect().size.y, 720.0)
	return -(vp_h * 0.5 + 320.0)


func _open_slide_modal(modal_root: Control) -> void:
	close_all_modals()
	_slide_animating = true
	dimmer.visible = true
	dimmer.modulate.a = 0.0
	modal_root.visible = true
	modal_root.position = Vector2(0.0, _get_modal_offscreen_y())

	_slide_tween = create_tween()
	_slide_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_slide_tween.set_parallel(true)
	_slide_tween.tween_property(dimmer, "modulate:a", 1.0, 0.1).set_trans(Tween.TRANS_LINEAR)
	_slide_tween.tween_property(modal_root, "position:y", 0.0, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_slide_tween.chain().tween_callback(func():
		_slide_animating = false
		_slide_tween = null
	)


func _close_slide_modal(modal_root: Control, on_closed: Callable = Callable()) -> void:
	if not modal_root.visible or _slide_animating:
		return
	if _slide_tween and _slide_tween.is_valid():
		_slide_tween.kill()
	_slide_animating = true

	_slide_tween = create_tween()
	_slide_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_slide_tween.set_parallel(true)
	_slide_tween.tween_property(dimmer, "modulate:a", 0.0, 0.1).set_trans(Tween.TRANS_LINEAR)
	_slide_tween.tween_property(modal_root, "position:y", _get_modal_offscreen_y(), 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_slide_tween.chain().tween_callback(func():
		close_all_modals()
		if on_closed.is_valid():
			on_closed.call()
	)


func open_leave_battle() -> void:
	_open_slide_modal(leave_modal)


func open_unused_magic_warning() -> void:
	_open_slide_modal(magic_warn_modal)


func open_replace_confirm(from_name: String, to_name: String) -> void:
	if replace_modal == null:
		return
	if replace_from_lbl:
		replace_from_lbl.text = from_name
	if replace_to_lbl:
		replace_to_lbl.text = to_name
	_play_ui_sfx(SFX_UI_SELECT)
	_open_slide_modal(replace_modal)


func show_card_info(card_data: Dictionary, current_atk: int = -1, current_def: int = -1, _max_def: int = -1, _is_flooped: bool = false, allow_dismiss: bool = true) -> void:
	dismiss_inspection(false)
	if card_data.is_empty():
		return
	var c_type := str(card_data.get("type", "CREATURE"))
	var c_fac := str(card_data.get("faction", "Universal"))
	if _ci_bg_patch:
		_ci_bg_patch.texture = _get_summon_panel_tex(c_fac)

	_ci_title.text = str(card_data.get("name", "Card"))
	var desc_txt := str(card_data.get("desc", "")).strip_edges()
	_ci_desc.text = desc_txt

	var tex_path := str(card_data.get("texture_path", ""))
	if tex_path != "" and ResourceLoader.exists(tex_path):
		_ci_portrait.texture = load(tex_path)
	else:
		_ci_portrait.texture = null

	var type_word := "Building" if c_type == "BUILDING" else ("Spell" if c_type == "SPELL" else "Creature")
	_ci_type_lbl.text = type_word
	if _ci_type_icon:
		_ci_type_icon.texture = TEX_TYPE_BUILDING if c_type == "BUILDING" else (TEX_TYPE_SPELL if c_type == "SPELL" else TEX_TYPE_CREATURE)

	if c_type == "CREATURE":
		var atk_val := current_atk if current_atk >= 0 else int(card_data.get("atk", 0))
		var def_val := current_def if current_def >= 0 else int(card_data.get("def", 0))
		_ci_atk_lbl.visible = true
		_ci_def_lbl.visible = true
		_ci_atk_lbl.text = str(atk_val)
		_ci_def_lbl.text = str(def_val)
	else:
		_ci_atk_lbl.visible = false
		_ci_def_lbl.visible = false

	_info_backdrop.visible = allow_dismiss
	_animate_card_info_in()


func _animate_card_info_in() -> void:
	if _ci_tween and _ci_tween.is_valid():
		_ci_tween.kill()
	_ci_closing = false
	if _card_info_bar == null:
		return
	var vp_h: float = maxf(get_viewport_rect().size.y, 720.0)
	var rest_y := vp_h - 221.0
	_card_info_bar.visible = true
	_card_info_bar.position.y = vp_h + 24.0
	_ci_tween = create_tween()
	_ci_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_ci_tween.tween_property(_card_info_bar, "position:y", rest_y, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_ci_tween.tween_callback(func(): _ci_tween = null)


func dismiss_card_info_animated(emit_signal_flag: bool = false) -> void:
	## Slides Q_1_CreatureInfoPanel smoothly back offscreen (Unity TweenPosition reverse, 0.28s).
	if _info_backdrop:
		_info_backdrop.visible = false
	if _card_info_bar == null or not _card_info_bar.visible:
		if emit_signal_flag:
			info_dismissed.emit()
		return
	if _ci_closing:
		return
	if _ci_tween and _ci_tween.is_valid():
		_ci_tween.kill()
	_ci_closing = true
	var vp_h: float = maxf(get_viewport_rect().size.y, 720.0)
	_ci_tween = create_tween()
	_ci_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_ci_tween.tween_property(_card_info_bar, "position:y", vp_h + 24.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_ci_tween.tween_callback(func():
		_ci_closing = false
		_ci_tween = null
		if _card_info_bar:
			_card_info_bar.visible = false
			_card_info_bar.position.y = vp_h - 221.0
	)
	if emit_signal_flag:
		info_dismissed.emit()


func _populate_ability_banner(title_text: String, desc_text: String, tex_path: String, subtitle_text: String) -> void:
	_ab_title.text = title_text
	_ab_desc.text = desc_text if desc_text != "" else "Activate ability."
	_ab_subtitle.text = subtitle_text
	var is_hero := subtitle_text.find("Hero") >= 0 or subtitle_text.find("Leader") >= 0
	if _ab_bg_fill:
		_ab_bg_fill.bg_color = Color(0.86, 0.68, 0.28, 0.88) if is_hero else Color(0.235, 0.784, 0.392, 0.863)
	if _ab_header_strip:
		_ab_header_strip.color = Color(1.0, 0.90, 0.58, 0.60) if is_hero else Color(0.667, 1.0, 0.667, 0.588)
	if _ab_footer_strip:
		_ab_footer_strip.color = Color(1.0, 0.90, 0.58, 0.60) if is_hero else Color(0.667, 1.0, 0.667, 0.588)
	if _ab_book_badge:
		_ab_book_badge.visible = is_hero
		if _ab_book_lbl:
			_ab_book_lbl.text = "0"
	if tex_path != "" and ResourceLoader.exists(tex_path):
		_ab_portrait.texture = load(tex_path)
	else:
		_ab_portrait.texture = null


func show_ability_banner_only(title_text: String, desc_text: String, tex_path: String, subtitle_text: String = "Hero Ability") -> void:
	dismiss_inspection(false)
	_populate_ability_banner(title_text, desc_text, tex_path, subtitle_text)
	_animate_ability_banner_in()


func show_ability_confirmation(title_text: String, desc_text: String, tex_path: String, cost: int, question_text: String, subtitle_text: String = "Floop Ability") -> void:
	dismiss_inspection(false)
	_populate_ability_banner(title_text, desc_text, tex_path, subtitle_text)

	_ac_question.text = question_text
	_ac_question.add_theme_font_size_override("font_size", 50 if question_text.length() <= 12 else 34)
	if cost > 0:
		_ac_cost_orb.visible = true
		_ac_cost_lbl.text = str(cost)
	else:
		_ac_cost_orb.visible = false

	_info_backdrop.visible = true
	_animate_ability_banner_in()
	_animate_confirm_bar_in()


func _get_summon_panel_tex(fac: String) -> Texture2D:
	match fac:
		"Corn": return TEX_SUMMON_CORN
		"Cotton", "Nicelands": return TEX_SUMMON_COTTON
		"Plain", "Plains", "Blue Plains": return TEX_SUMMON_PLAINS
		"Sand", "SandyLands": return TEX_SUMMON_SAND
		"Swamp", "Useless Swamp": return TEX_SUMMON_SWAMP
		_: return TEX_SUMMON_COLORLESS


func _build_inspection_and_confirm_ui() -> void:
	_info_backdrop = Control.new()
	_info_backdrop.name = "InfoBackdrop"
	_info_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_info_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_info_backdrop.visible = false
	_info_backdrop.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			if Audio and ResourceLoader.exists("res://assets/audio/sfx/Cancel.wav"):
				Audio.play_sfx(load("res://assets/audio/sfx/Cancel.wav"), -6.0)
			if _ability_confirm_bar.visible:
				dismiss_inspection(true)
				ability_cancelled.emit()
			elif _card_info_bar and _card_info_bar.visible:
				dismiss_card_info_animated(true)
			else:
				dismiss_inspection(true)
	)
	add_child(_info_backdrop)
	move_child(_info_backdrop, 0)

	# 1. Horizontal Card / Building Info Bar (Unity Q_1_CreatureInfoPanel: 900x372 scaled ~0.567x -> 510x211 bottom-center)
	_card_info_bar = Control.new()
	_card_info_bar.name = "CardInfoBar"
	_card_info_bar.anchor_left = 0.5
	_card_info_bar.anchor_right = 0.5
	_card_info_bar.anchor_top = 1.0
	_card_info_bar.anchor_bottom = 1.0
	_card_info_bar.offset_left = -255
	_card_info_bar.offset_right = 255
	_card_info_bar.offset_top = -221
	_card_info_bar.offset_bottom = -10
	_card_info_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_card_info_bar.visible = false
	add_child(_card_info_bar)

	# SummonPanel*.png (249x224, inner 120/115/120/100) scaled at 0.85x keeps corner faction/ATK/DEF artwork crisp
	_ci_bg_patch = _make_scaled_ninepatch(TEX_SUMMON_CORN, Vector2(510, 211), 0.85, 120, 115, 100)
	_card_info_bar.add_child(_ci_bg_patch)

	var port_border := NinePatchRect.new()
	port_border.texture = TEX_TEXTBOX_BLUE
	port_border.modulate = Color.BLACK
	port_border.patch_margin_left = 12
	port_border.patch_margin_top = 12
	port_border.patch_margin_right = 12
	port_border.patch_margin_bottom = 12
	port_border.position = Vector2(31, 56)
	port_border.size = Vector2(91, 91)
	port_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_info_bar.add_child(port_border)

	_ci_portrait = TextureRect.new()
	_ci_portrait.position = Vector2(34, 59)
	_ci_portrait.size = Vector2(85, 85)
	_ci_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ci_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_ci_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_info_bar.add_child(_ci_portrait)

	_ci_title = Label.new()
	_ci_title.position = Vector2(90, 19)
	_ci_title.size = Vector2(330, 32)
	_ci_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ci_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ci_title.add_theme_font_override("font", FONT_MAIN)
	_ci_title.add_theme_font_size_override("font_size", 27)
	_ci_title.add_theme_color_override("font_color", Color.BLACK)
	_ci_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_info_bar.add_child(_ci_title)

	_ci_desc = Label.new()
	_ci_desc.position = Vector2(132, 54)
	_ci_desc.size = Vector2(280, 102)
	_ci_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_ci_desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ci_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ci_desc.add_theme_font_override("font", FONT_MAIN)
	_ci_desc.add_theme_font_size_override("font_size", 20)
	_ci_desc.add_theme_constant_override("line_spacing", -2)
	_ci_desc.add_theme_color_override("font_color", Color.BLACK)
	_ci_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_info_bar.add_child(_ci_desc)

	_ci_atk_lbl = _make_card_stat_label("3", 21, Color.BLACK)
	_ci_atk_lbl.position = Vector2(20, 163)
	_ci_atk_lbl.size = Vector2(30, 28)
	_ci_atk_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ci_atk_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ci_atk_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_info_bar.add_child(_ci_atk_lbl)

	var type_wrap := HBoxContainer.new()
	type_wrap.position = Vector2(115, 162)
	type_wrap.size = Vector2(280, 30)
	type_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	type_wrap.add_theme_constant_override("separation", 8)
	type_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_info_bar.add_child(type_wrap)

	_ci_type_icon = TextureRect.new()
	_ci_type_icon.custom_minimum_size = Vector2(26, 26)
	_ci_type_icon.texture = TEX_TYPE_CREATURE
	_ci_type_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ci_type_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ci_type_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	type_wrap.add_child(_ci_type_icon)

	_ci_type_lbl = _make_card_stat_label("Creature", 26, Color.BLACK)
	_ci_type_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	type_wrap.add_child(_ci_type_lbl)

	_ci_def_lbl = _make_card_stat_label("3", 21, Color.BLACK)
	_ci_def_lbl.position = Vector2(458, 163)
	_ci_def_lbl.size = Vector2(32, 28)
	_ci_def_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ci_def_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ci_def_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_info_bar.add_child(_ci_def_lbl)

	# 2. Top-center green Floop / Ability Info Banner (Unity Q_3_FloopDescription: crisp 0.5x QuestInfo_BG frame over mint strips)
	_ability_banner = Control.new()
	_ability_banner.name = "AbilityInfoBanner"
	_ability_banner.anchor_left = 0.5
	_ability_banner.anchor_right = 0.5
	_ability_banner.offset_left = -216
	_ability_banner.offset_right = 216
	_ability_banner.offset_top = 4
	_ability_banner.offset_bottom = 181
	_ability_banner.mouse_filter = Control.MOUSE_FILTER_STOP
	_ability_banner.visible = false
	add_child(_ability_banner)

	var ab_bg_clip := Panel.new()
	ab_bg_clip.set_anchors_preset(Control.PRESET_FULL_RECT)
	ab_bg_clip.offset_left = 7
	ab_bg_clip.offset_right = -7
	ab_bg_clip.offset_top = 7
	ab_bg_clip.offset_bottom = -7
	ab_bg_clip.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	ab_bg_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ab_bg_fill = StyleBoxFlat.new()
	_ab_bg_fill.bg_color = Color(0.235, 0.784, 0.392, 0.863)
	_ab_bg_fill.set_corner_radius_all(6)
	ab_bg_clip.add_theme_stylebox_override("panel", _ab_bg_fill)
	_ability_banner.add_child(ab_bg_clip)

	_ab_header_strip = ColorRect.new()
	_ab_header_strip.anchor_left = 0.0
	_ab_header_strip.anchor_right = 1.0
	_ab_header_strip.anchor_top = 0.0
	_ab_header_strip.anchor_bottom = 0.0
	_ab_header_strip.offset_bottom = 36
	_ab_header_strip.color = Color(0.667, 1.0, 0.667, 0.588)
	_ab_header_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ab_bg_clip.add_child(_ab_header_strip)

	_ab_footer_strip = ColorRect.new()
	_ab_footer_strip.anchor_left = 0.0
	_ab_footer_strip.anchor_right = 1.0
	_ab_footer_strip.anchor_top = 1.0
	_ab_footer_strip.anchor_bottom = 1.0
	_ab_footer_strip.offset_top = -34
	_ab_footer_strip.color = Color(0.667, 1.0, 0.667, 0.588)
	_ab_footer_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ab_bg_clip.add_child(_ab_footer_strip)

	# Full corner rivet margins (60x54) scaled to 0.33x give Unity's crisp ~10px thin straight silver rails & small corner rivets
	var ab_frame := _make_scaled_ninepatch(TEX_QUEST_FRAME, Vector2(432, 177), 0.33, 60, 54)
	_ability_banner.add_child(ab_frame)

	_ab_title = _make_outlined_label("Cornball", 24, Color(1.0, 1.0, 0.04), 3)
	_ab_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_ab_title.add_theme_constant_override("shadow_offset_x", 1)
	_ab_title.add_theme_constant_override("shadow_offset_y", 2)
	_ab_title.position = Vector2(18, 11)
	_ab_title.size = Vector2(396, 30)
	_ab_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ab_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ability_banner.add_child(_ab_title)

	var ab_port_frame := ColorRect.new()
	ab_port_frame.position = Vector2(20, 48)
	ab_port_frame.size = Vector2(78, 78)
	ab_port_frame.color = Color.BLACK
	_ability_banner.add_child(ab_port_frame)

	_ab_portrait = TextureRect.new()
	_ab_portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ab_portrait.offset_left = 2
	_ab_portrait.offset_top = 2
	_ab_portrait.offset_right = -2
	_ab_portrait.offset_bottom = -2
	_ab_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ab_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ab_port_frame.add_child(_ab_portrait)

	_ab_desc = _make_outlined_label("+1 Attack.", 20, Color.WHITE, 2)
	_ab_desc.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.90))
	_ab_desc.add_theme_constant_override("shadow_offset_x", 1)
	_ab_desc.add_theme_constant_override("shadow_offset_y", 2)
	_ab_desc.position = Vector2(108, 44)
	_ab_desc.size = Vector2(304, 86)
	_ab_desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ab_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_ab_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ab_desc.add_theme_constant_override("line_spacing", -2)
	_ability_banner.add_child(_ab_desc)

	_ab_book_badge = TextureRect.new()
	_ab_book_badge.position = Vector2(354, 52)
	_ab_book_badge.size = Vector2(56, 66)
	_ab_book_badge.texture = TEX_BOOK
	_ab_book_badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ab_book_badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ab_book_badge.visible = false
	_ability_banner.add_child(_ab_book_badge)

	_ab_book_lbl = _make_outlined_label("0", 24, Color.WHITE)
	_ab_book_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ab_book_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ab_book_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ab_book_badge.add_child(_ab_book_lbl)

	_ab_subtitle = _make_outlined_label("Floop Ability", 22, Color(1.0, 1.0, 0.04), 3)
	_ab_subtitle.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_ab_subtitle.add_theme_constant_override("shadow_offset_x", 1)
	_ab_subtitle.add_theme_constant_override("shadow_offset_y", 2)
	_ab_subtitle.position = Vector2(18, 137)
	_ab_subtitle.size = Vector2(396, 28)
	_ab_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ab_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ability_banner.add_child(_ab_subtitle)

	# 3. Bottom-center Confirm Bar (Unity Q_10_YesNoAbility / Q_2_YesNo, 0.55x Unity layout):
	#    Opaque dark-slate QuestInfo_BG bar (502x112) tucked behind taller No / Yes riveted pills (172x124).
	_ability_confirm_bar = Control.new()
	_ability_confirm_bar.name = "AbilityConfirmBar"
	_ability_confirm_bar.anchor_left = 0.5
	_ability_confirm_bar.anchor_right = 0.5
	_ability_confirm_bar.anchor_top = 1.0
	_ability_confirm_bar.anchor_bottom = 1.0
	_ability_confirm_bar.offset_left = -305
	_ability_confirm_bar.offset_right = 305
	_ability_confirm_bar.offset_top = -144
	_ability_confirm_bar.offset_bottom = -8
	_ability_confirm_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_ability_confirm_bar.visible = false
	add_child(_ability_confirm_bar)

	var ac_center_bar := Control.new()
	ac_center_bar.position = Vector2(54, 7)
	ac_center_bar.size = Vector2(502, 121)
	ac_center_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ability_confirm_bar.add_child(ac_center_bar)

	var ac_bg := Panel.new()
	ac_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	ac_bg.offset_left = 10
	ac_bg.offset_right = -10
	ac_bg.offset_top = 10
	ac_bg.offset_bottom = -12
	var ac_sb := StyleBoxFlat.new()
	ac_sb.bg_color = Color(0.137, 0.224, 0.251, 1.0)
	ac_sb.set_corner_radius_all(6)
	ac_bg.add_theme_stylebox_override("panel", ac_sb)
	ac_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ac_center_bar.add_child(ac_bg)

	var ac_frame := _make_scaled_ninepatch(TEX_QUEST_FRAME, Vector2(502, 121), 0.44, 60, 54)
	ac_center_bar.add_child(ac_frame)

	_ac_question = _make_card_stat_label("Activate?", 50, Color.WHITE)
	_ac_question.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	_ac_question.add_theme_constant_override("shadow_offset_x", 4)
	_ac_question.add_theme_constant_override("shadow_offset_y", 5)
	_ac_question.add_theme_constant_override("line_spacing", -3)
	_ac_question.position = Vector2(182, 9)
	_ac_question.size = Vector2(246, 114)
	_ac_question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ac_question.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ac_question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ability_confirm_bar.add_child(_ac_question)

	var ac_btn_size := Vector2(182, 136)
	_ac_no_btn = Button.new()
	_ac_no_btn.position = Vector2(0, 0)
	_ac_no_btn.size = ac_btn_size
	_ac_no_btn.pressed.connect(func():
		if _ac_closing:
			return
		_play_ui_sfx(SFX_CANCEL)
		dismiss_ability_animated(true)
		ability_cancelled.emit()
	)
	_ability_confirm_bar.add_child(_ac_no_btn)

	var yes_holder := Control.new()
	yes_holder.position = Vector2(428, 0)
	yes_holder.size = ac_btn_size
	_ability_confirm_bar.add_child(yes_holder)

	_ac_yes_btn = Button.new()
	_ac_yes_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ac_yes_btn.pressed.connect(func():
		if _ac_closing:
			return
		_play_ui_sfx(SFX_UI_SELECT)
		hide_ability_confirm_bar_only()
		ability_confirmed.emit()
	)
	yes_holder.add_child(_ac_yes_btn)

	# Match Unity Q_10_YesNoAbility UISlicedSprite + child UILabel (Godot Button ignores font_shadow_color)
	var ac_btn_sb := StyleBoxEmpty.new()
	for pair in [[_ac_no_btn, TEX_BTN_RED, "No"], [_ac_yes_btn, TEX_BTN_GREEN, "Yes"]]:
		var btn: Button = pair[0]
		var tex: Texture2D = pair[1]
		var txt: String = pair[2]
		for st in ["normal", "hover", "pressed", "focus"]:
			btn.add_theme_stylebox_override(st, ac_btn_sb)
		var btn_np := _make_scaled_ninepatch(tex, ac_btn_size, 0.84375, 70, 58, 86)
		btn_np.patch_margin_right = 60
		btn_np.show_behind_parent = true
		btn.add_child(btn_np)
		var lbl := _make_card_stat_label(txt, 56, Color.WHITE)
		lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lbl.offset_bottom = -6
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.42))
		lbl.add_theme_constant_override("shadow_offset_x", 3)
		lbl.add_theme_constant_override("shadow_offset_y", 4)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(lbl)

	_ac_cost_orb = TextureRect.new()
	_ac_cost_orb.texture = TEX_FLOOP_COST
	_ac_cost_orb.custom_minimum_size = Vector2(62, 64)
	_ac_cost_orb.size = Vector2(62, 64)
	_ac_cost_orb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ac_cost_orb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ac_cost_orb.position = Vector2(117, -22)
	_ac_cost_orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	yes_holder.add_child(_ac_cost_orb)

	_ac_cost_lbl = _make_outlined_label("2", 34, Color(0.98, 0.80, 1.0), 2)
	_ac_cost_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.90))
	_ac_cost_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_ac_cost_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_ac_cost_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ac_cost_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ac_cost_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ac_cost_orb.add_child(_ac_cost_lbl)


func _make_scaled_ninepatch(tex: Texture2D, target_size: Vector2, tex_scale: float, margin_px: int, margin_v: int = -1, margin_bot: int = -1) -> NinePatchRect:
	var mv := margin_v if margin_v >= 0 else margin_px
	var mb := margin_bot if margin_bot >= 0 else mv
	var np := NinePatchRect.new()
	np.texture = tex
	np.patch_margin_left = margin_px
	np.patch_margin_top = mv
	np.patch_margin_right = margin_px
	np.patch_margin_bottom = mb
	np.size = target_size / tex_scale
	np.scale = Vector2(tex_scale, tex_scale)
	np.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return np


func _make_card_stat_label(txt: String, size_px: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", FONT_MAIN)
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	return l


func _make_outlined_label(txt: String, size_px: int, col: Color, outline_px: int = 4) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", FONT_MAIN)
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", outline_px)
	return l


func _make_textured_btn(txt: String, tex: Texture2D, min_size: Vector2 = Vector2(140, 68), font_px: int = 24, border_scale: float = 1.0) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = min_size
	b.add_theme_font_override("font", FONT_MAIN)
	b.add_theme_font_size_override("font_size", font_px)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.90))
	b.add_theme_constant_override("outline_size", 2)
	b.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	b.add_theme_constant_override("shadow_offset_x", 1)
	b.add_theme_constant_override("shadow_offset_y", 2)
	if border_scale < 0.99:
		var empty_sb := StyleBoxEmpty.new()
		b.add_theme_stylebox_override("normal", empty_sb)
		b.add_theme_stylebox_override("hover", empty_sb)
		b.add_theme_stylebox_override("pressed", empty_sb)
		b.add_theme_stylebox_override("focus", empty_sb)
		var np := _make_scaled_ninepatch(tex, min_size, border_scale, 38, 56, 38)
		np.show_behind_parent = true
		b.add_child(np)
	else:
		var sb := StyleBoxTexture.new()
		sb.texture = tex
		sb.texture_margin_left = 18
		sb.texture_margin_top = 18
		sb.texture_margin_right = 18
		sb.texture_margin_bottom = 18
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
	return b


func show_loot_collect_banner(visible_flag: bool) -> void:
	## Matches Unity BattleScene P_6_LootOpen ("tap to collect!" FloopPanel_BG bar across top + full-screen tap catcher).
	if _loot_collect_overlay == null:
		_loot_collect_overlay = Control.new()
		_loot_collect_overlay.name = "LootCollectOverlay"
		_loot_collect_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		_loot_collect_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
		_loot_collect_overlay.visible = false
		_loot_collect_overlay.gui_input.connect(func(event: InputEvent):
			if not _loot_collect_waiting:
				return
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				_loot_collect_waiting = false
				loot_collect_tapped.emit()
		)
		add_child(_loot_collect_overlay)

		var bar := NinePatchRect.new()
		bar.name = "LootOpenBG"
		bar.texture = TEX_FLOOP_BG
		bar.patch_margin_left = 20
		bar.patch_margin_top = 16
		bar.patch_margin_right = 20
		bar.patch_margin_bottom = 16
		bar.anchor_left = 0.09
		bar.anchor_right = 0.91
		bar.anchor_top = 0.0
		bar.anchor_bottom = 0.0
		bar.offset_top = 64.0
		bar.offset_bottom = 142.0
		bar.modulate = Color(1.0, 1.0, 1.0, 0.92)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_loot_collect_overlay.add_child(bar)

		_loot_collect_lbl = Label.new()
		_loot_collect_lbl.name = "LootOpenLabel"
		_loot_collect_lbl.text = "tap to collect!"
		_loot_collect_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		_loot_collect_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_loot_collect_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_loot_collect_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_loot_collect_lbl.add_theme_font_override("font", FONT_MAIN)
		_loot_collect_lbl.add_theme_font_size_override("font_size", 42)
		_loot_collect_lbl.add_theme_color_override("font_color", Color.WHITE)
		_loot_collect_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
		_loot_collect_lbl.add_theme_constant_override("outline_size", 4)
		_loot_collect_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.80))
		_loot_collect_lbl.add_theme_constant_override("shadow_offset_x", 2)
		_loot_collect_lbl.add_theme_constant_override("shadow_offset_y", 2)
		bar.add_child(_loot_collect_lbl)

	if _loot_collect_pulse_tw:
		_loot_collect_pulse_tw.kill()
		_loot_collect_pulse_tw = null

	_loot_collect_waiting = visible_flag
	_loot_collect_overlay.visible = visible_flag
	_loot_collect_overlay.mouse_filter = Control.MOUSE_FILTER_STOP if visible_flag else Control.MOUSE_FILTER_IGNORE
	if visible_flag and _loot_collect_lbl:
		_loot_collect_lbl.modulate.a = 1.0
		_loot_collect_pulse_tw = create_tween().set_loops()
		_loot_collect_pulse_tw.tween_property(_loot_collect_lbl, "modulate:a", 0.55, 0.55).set_trans(Tween.TRANS_SINE)
		_loot_collect_pulse_tw.tween_property(_loot_collect_lbl, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE)


func _ensure_hand_zoom_ui() -> void:
	if _hand_zoom_overlay != null:
		return
	_hand_zoom_overlay = Control.new()
	_hand_zoom_overlay.name = "HandCardZoomOverlay"
	_hand_zoom_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hand_zoom_overlay.z_index = 40
	_hand_zoom_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_hand_zoom_overlay.visible = false
	_hand_zoom_overlay.gui_input.connect(_on_hand_zoom_gui_input)
	add_child(_hand_zoom_overlay)

	_hand_zoom_holder = Control.new()
	_hand_zoom_holder.name = "C_1_ZoomCard"
	_hand_zoom_holder.size = HAND_ZOOM_SIZE
	_hand_zoom_holder.pivot_offset = HAND_ZOOM_SIZE * 0.5
	_hand_zoom_holder.mouse_filter = Control.MOUSE_FILTER_STOP
	_hand_zoom_holder.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_hand_zoom_holder.gui_input.connect(_on_hand_zoom_gui_input)
	_hand_zoom_overlay.add_child(_hand_zoom_holder)


func _input(event: InputEvent) -> void:
	if is_hand_zoom_open() and event.is_action_pressed("ui_cancel"):
		close_hand_card_zoom(true)
		get_viewport().set_input_as_handled()


func _on_hand_zoom_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT:
			close_hand_card_zoom(true)
			get_viewport().set_input_as_handled()


func _unity_ease_in_out(t: float) -> float:
	var c := clampf(t, 0.0, 1.0)
	return c - sin(c * TAU) / TAU


func _get_hand_card_zoom_transform(src: Control) -> Dictionary:
	var overlay_sz := _hand_zoom_overlay.size if _hand_zoom_overlay.size != Vector2.ZERO else get_viewport_rect().size
	if overlay_sz == Vector2.ZERO:
		overlay_sz = Vector2(1280.0, 720.0)
	if src == null or not is_instance_valid(src) or not src.is_inside_tree():
		return {
			"pos": overlay_sz * 0.5 - HAND_ZOOM_SIZE * 0.5,
			"scale": Vector2(0.35, 0.35),
		}
	var src_xf: Transform2D = src.get_global_transform_with_canvas()
	var ov_inv: Transform2D = _hand_zoom_overlay.get_global_transform_with_canvas().affine_inverse()
	var local_tl: Vector2 = ov_inv * (src_xf * Vector2.ZERO)
	var local_br: Vector2 = ov_inv * (src_xf * src.size)
	var local_center: Vector2 = (local_tl + local_br) * 0.5
	var local_size: Vector2 = (local_br - local_tl).abs()
	var sx := maxf(0.1, local_size.x / HAND_ZOOM_SIZE.x)
	var sy := maxf(0.1, local_size.y / HAND_ZOOM_SIZE.y)
	return {
		"pos": local_center - HAND_ZOOM_SIZE * 0.5,
		"scale": Vector2(sx, sy),
	}


func open_hand_card_zoom(card_data: Dictionary, source_card: Control = null) -> void:
	if card_data.is_empty():
		return
	_ensure_hand_zoom_ui()
	if _hand_zoom_tween and _hand_zoom_tween.is_valid():
		_hand_zoom_tween.kill()
		_hand_zoom_tween = null

	for ch in _hand_zoom_holder.get_children():
		_hand_zoom_holder.remove_child(ch)
		ch.queue_free()

	var cv := CardViewScene.instantiate() as CardView
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.position = Vector2.ZERO
	_hand_zoom_holder.add_child(cv)
	cv.render_card_at_size(card_data, HAND_ZOOM_SIZE)

	_hand_zoom_source = source_card
	var overlay_sz := _hand_zoom_overlay.size if _hand_zoom_overlay.size != Vector2.ZERO else get_viewport_rect().size
	if overlay_sz == Vector2.ZERO:
		overlay_sz = Vector2(1280.0, 720.0)
	var target_pos := overlay_sz * 0.5 - HAND_ZOOM_SIZE * 0.5
	var target_scale := Vector2.ONE

	var from_tf := _get_hand_card_zoom_transform(source_card)
	var start_pos: Vector2 = from_tf["pos"]
	var start_scale: Vector2 = from_tf["scale"]

	_hand_zoom_overlay.visible = true
	_hand_zoom_holder.visible = true
	_hand_zoom_holder.position = start_pos
	_hand_zoom_holder.scale = start_scale
	_hand_zoom_tweening = true

	_hand_zoom_tween = create_tween()
	_hand_zoom_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_hand_zoom_tween.tween_method(func(raw_t: float):
		var f := _unity_ease_in_out(raw_t)
		_hand_zoom_holder.position = start_pos.lerp(target_pos, f)
		_hand_zoom_holder.scale = start_scale.lerp(target_scale, f)
	, 0.0, 1.0, HAND_ZOOM_DURATION)
	_hand_zoom_tween.tween_callback(func():
		_hand_zoom_holder.position = target_pos
		_hand_zoom_holder.scale = target_scale
		_hand_zoom_tween = null
		_hand_zoom_tweening = false
	)


func close_hand_card_zoom(animated: bool = true) -> void:
	if _hand_zoom_overlay == null or not _hand_zoom_overlay.visible:
		return
	if animated and _hand_zoom_tweening:
		return
	if _hand_zoom_tween and _hand_zoom_tween.is_valid():
		_hand_zoom_tween.kill()
		_hand_zoom_tween = null

	if not animated:
		_hand_zoom_tweening = false
		_hand_zoom_overlay.visible = false
		_hand_zoom_source = null
		if _hand_zoom_holder:
			for ch in _hand_zoom_holder.get_children():
				_hand_zoom_holder.remove_child(ch)
				ch.queue_free()
		return

	var end_tf := _get_hand_card_zoom_transform(_hand_zoom_source)
	var end_pos: Vector2 = end_tf["pos"]
	var end_scale: Vector2 = end_tf["scale"]
	var start_pos: Vector2 = _hand_zoom_holder.position
	var start_scale: Vector2 = _hand_zoom_holder.scale
	_hand_zoom_tweening = true

	_hand_zoom_tween = create_tween()
	_hand_zoom_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_hand_zoom_tween.tween_method(func(raw_t: float):
		var f := _unity_ease_in_out(raw_t)
		_hand_zoom_holder.position = start_pos.lerp(end_pos, f)
		_hand_zoom_holder.scale = start_scale.lerp(end_scale, f)
	, 0.0, 1.0, HAND_ZOOM_DURATION)
	_hand_zoom_tween.tween_callback(func():
		_hand_zoom_tween = null
		_hand_zoom_tweening = false
		if _hand_zoom_overlay:
			_hand_zoom_overlay.visible = false
		if _hand_zoom_holder:
			for ch in _hand_zoom_holder.get_children():
				_hand_zoom_holder.remove_child(ch)
				ch.queue_free()
		_hand_zoom_source = null
		hand_zoom_closed.emit()
	)
