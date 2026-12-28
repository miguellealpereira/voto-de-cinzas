extends Control

signal action(kind: String)
signal turn(amount: float)

var context := ""
var info := ""
var hint := ""
var fighting := false
var boss_name := "Guardião do Eclipse"
var can_light := false
var heading := 0.0
var objective := Vector2.ZERO
var destination := ""
var saved := false
var _camera_id := -1
var _last_x := 0.0

var movement := Vector2.ZERO
var _hp := 1.0
var _energy := 1.0
var _boss := 1.0
var _flasks := 3
var _warning := ""
var _menu := "Voto de Cinzas"
var _stick_id := -1
var _stick := Vector2.ZERO
var _pressed := {}
const GOLD := Color("d6ac69")
const IVORY := Color("fff0cd")
const INK := Color("0a1118ad")
const NAMES := ["Golpe", "Esquiva", "Cura", "Pesado", "Aparar", "Vela"]
const KINDS := ["attack", "dodge", "heal", "heavy", "parry", "candle"]
const RADII := [78.0, 64.0, 53.0, 59.0, 58.0, 53.0]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	set_process_input(true)

func stats(hp: float, stamina: float, boss: float, flasks: int, warning: String) -> void:
	_hp = clampf(hp, 0, 1)
	_energy = clampf(stamina, 0, 1)
	_boss = clampf(boss, 0, 1)
	_flasks = flasks
	_warning = warning
	queue_redraw()

func menu(title: String) -> void:
	_menu = title
	_clear_input()
	queue_redraw()

func _clear_input() -> void:
	_stick_id = -1
	_stick = Vector2.ZERO
	movement = Vector2.ZERO
	_pressed.clear()
	_camera_id = -1

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear_input()

func _process(_delta: float) -> void:
	if not _menu.is_empty():
		return
	var rotation_keys := int(Input.is_key_pressed(KEY_R)) - int(Input.is_key_pressed(KEY_Q))
	if rotation_keys:
		turn.emit(rotation_keys * _delta * 440.0)
	var keys := Vector2(
		int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	movement = (keys + _stick).limit_length()
	if movement.length() < 0.1:
		movement = Vector2.ZERO

func _buttons() -> Array:
	return [
		size - Vector2(138, 171), size - Vector2(310, 106), Vector2(114, size.y - 350),
		size - Vector2(138, 326), size - Vector2(302, 249), Vector2(254, size.y - 350)
	]

func _context_rect() -> Rect2:
	return Rect2(size.x * 0.5 - 214, size.y - 132, 428, 76)

func _center() -> Vector2:
	return Vector2(176, size.y - 165)

func _start_rect() -> Rect2:
	return Rect2(90, size.y * 0.5 + 56, 364, 76)

func _start() -> void:
	_menu = ""
	_clear_input()
	queue_redraw()
	action.emit("start")

func _pointer(id: int, point: Vector2, down: bool, drag: bool = false) -> void:
	if not _menu.is_empty():
		if down and not drag and _start_rect().has_point(point):
			_start()
		return
	if not down:
		_pressed.erase(id)
		if id == _camera_id:
			_camera_id = -1
		if _stick_id == id:
			_stick_id = -1
			_stick = Vector2.ZERO
	elif id == _stick_id or (not drag and point.distance_to(_center()) < 159 and _stick_id == -1):
		_stick_id = id
		_stick = ((point - _center()) / 74).limit_length()
	elif drag and id == _camera_id:
		turn.emit(point.x - _last_x)
		_last_x = point.x
	elif not drag:
		if not context.is_empty() and _context_rect().has_point(point):
			action.emit("interact")
			return
		for i in (6 if can_light else 5):
			if point.distance_to(_buttons()[i]) <= RADII[i] + 10:
				_pressed[id] = i
				queue_redraw()
				action.emit(KINDS[i])
				return
		if _camera_id == -1:
			_camera_id = id
			_last_x = point.x
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if not _menu.is_empty():
			if event.keycode in [KEY_ENTER, KEY_SPACE]:
				_start()
			return
		match event.keycode:
			KEY_J: action.emit("attack")
			KEY_SPACE, KEY_K: action.emit("dodge")
			KEY_E, KEY_L: action.emit("heal")
			KEY_H: action.emit("heavy")
			KEY_P: action.emit("parry")
			KEY_C:
				if can_light: action.emit("candle")
			KEY_F:
				if not context.is_empty(): action.emit("interact")
	elif event is InputEventScreenTouch:
		_pointer(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_pointer(event.index, event.position, true, true)
	elif event is InputEventMouseButton and event.device != -1:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_pointer(-2, event.position, event.pressed)
	elif event is InputEventMouseMotion and event.device != -1 and (_stick_id == -2 or _camera_id == -2):
		_pointer(-2, event.position, true, true)

func _text(t: String, at: Vector2, px: int, color := IVORY, centered := true) -> void:
	var f := ThemeDB.fallback_font
	if centered:
		at.x -= f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / 2
	draw_string_outline(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 5, Color("09080bd9"))
	draw_string(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func _diamond(p: Vector2, r: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2.UP*r, p + Vector2.RIGHT*r, p + Vector2.DOWN*r, p + Vector2.LEFT*r]), color)

func _bar(p: Vector2, w: float, h: float, fraction: float, color: Color) -> void:
	draw_rect(Rect2(p - Vector2(3,3), Vector2(w+6,h+6)), INK)
	draw_rect(Rect2(p - Vector2(2,2), Vector2(w+4,h+4)), GOLD.darkened(.3), false, 1)
	draw_rect(Rect2(p,Vector2(w*fraction,h)),color)
	draw_rect(Rect2(p,Vector2(w*fraction,h*.3)),color.lightened(.22))
	_diamond(p+Vector2(0,h/2),6,GOLD)
	_diamond(p+Vector2(w,h/2),6,GOLD)

func _draw_menu() -> void:
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)]),PackedColorArray([Color("07060afc"),Color("07060a19"),Color("07060a19"),Color("07060afc")]))
	var y := size.y / 2
	_text("S A N T U Á R I O   D O   E C L I P S E", Vector2(90,y-161),18,GOLD,false)
	draw_line(Vector2(90,y-134),Vector2(546,y-134),GOLD,1)
	_diamond(Vector2(90,y-134),6,GOLD)
	_diamond(Vector2(546,y-134),6,GOLD)
	_text(_menu,Vector2(86,y-55),62,IVORY,false)
	var won := _menu == "Voto cumprido"
	_text("O Guardião caiu. O Vale ainda guarda segredos." if won else "Explore o Vale e enfrente o Guardião do Eclipse.",Vector2(90,y+4),24,IVORY,false)
	var box := _start_rect()
	draw_rect(box,Color("411b1b"))
	draw_rect(box,GOLD,false,2)
	draw_rect(box.grow(-6),GOLD.darkened(.35),false,1)
	var caption := "RENASCER"
	if won:
		caption = "EXPLORAR"
	elif _menu == "Voto de Cinzas":
		caption = "CONTINUAR" if saved else "ENTRAR NO VALE"
	_text(caption,box.get_center()+Vector2(0,8),23)
	var mobile := OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	_text("Arraste o controle esquerdo para andar." if mobile else "WASD   Andar      J   Golpe      Espaço   Esquiva      E   Cura",Vector2(90,y+199),19,IVORY,false)
	_text("Arraste a tela para girar a câmera." if mobile else "Q/R   Câmera      H   Pesado      P   Aparar      F   Interagir      C   Vela",Vector2(90,y+231),19,GOLD,false)

func _fit(t: String, at: Vector2, width: float, px: int, color: Color) -> void:
	if t.is_empty(): return
	var font := ThemeDB.fallback_font
	while px > 12 and font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	_text(t, at, px, color)

func _bearing_offset(bearing: float) -> float:
	# Camera yaw increases westward, compass bearings eastward.
	return wrapf(bearing + heading, -PI, PI) * 188.0 / PI

func _compass(mid: float) -> void:
	var base := Vector2(mid, 61)
	draw_line(base - Vector2(190,0), base + Vector2(190,0), INK, 6)
	draw_line(base - Vector2(190,0), base + Vector2(190,0), GOLD, 1)
	for i in 24:
		var point := base + Vector2(_bearing_offset(i * TAU / 24.0), 0)
		var cardinal := i % 6 == 0
		draw_line(point, point - Vector2(0, 8 if cardinal else 4), GOLD, 2)
		if cardinal:
			_text(["N","L","S","O"][i / 6], point - Vector2(0,14), 19, IVORY)
	_diamond(base, 6, IVORY)
	if destination.is_empty():
		return
	var offset := _bearing_offset(atan2(objective.x, -objective.y)) if not objective.is_zero_approx() else 0.0
	var marker := base + Vector2(offset, 13)
	_diamond(marker, 10, INK)
	_diamond(marker, 7, Color("ffbf53"))
	_fit("%s  ·  %d m" % [destination, roundi(objective.length())], Vector2(mid,102), 402, 21, GOLD)

func _draw() -> void:
	if not _menu.is_empty():
		_draw_menu()
		return
	_bar(Vector2(67,48),312,18,_hp,Color("bc303e"))
	_bar(Vector2(67,78),245,11,_energy,Color("458968"))
	var mid := size.x / 2
	if fighting:
		_fit(boss_name,Vector2(mid,49),398,23,IVORY)
		_bar(Vector2(mid-202,68),404,13,_boss,Color("ae2838"))
	else:
		_compass(mid)
	_fit(info.replace(" • +0",""), Vector2(size.x - 222, 65), 368, 21, GOLD)
	_fit(hint, Vector2(mid, 170 if not _warning.is_empty() else 143), size.x - 200, 22, IVORY)
	if not context.is_empty():
		var box := _context_rect()
		draw_rect(box, INK)
		draw_rect(box, GOLD, false, 2)
		_diamond(box.get_center()-Vector2(194,0),6,GOLD)
		_diamond(box.get_center()+Vector2(194,0),6,GOLD)
		_fit(context, box.get_center()+Vector2(0,8), 365, 23, IVORY)
	if not _warning.is_empty():
		_fit(_warning,Vector2(mid,131),size.x - 180,27,Color("ffb581"))
	var center := _center()
	draw_circle(center,110,Color("100d194f"))
	draw_circle(center,110,Color(GOLD,.65),false,2,true)
	for d in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		_diamond(center+d*99,6,GOLD)
	draw_circle(center+movement*74,43,INK)
	draw_circle(center+movement*74,43,GOLD,false,2,true)
	for i in (6 if can_light else 5):
		var p: Vector2 = _buttons()[i]
		var r: float = RADII[i]
		draw_circle(p,r,Color("643729ea") if i in _pressed.values() else INK)
		draw_circle(p,r,Color(GOLD,.7),false,1.5,true)
		draw_circle(p,r-6,Color(GOLD,.25),false,1,true)
		_text(NAMES[i],p+Vector2(0,27),18 if i >= 3 else 20)
		var a := p - Vector2(0,15)
		if i == 0:
			draw_colored_polygon(PackedVector2Array([a+Vector2(-15,7),a+Vector2(14,-22),a+Vector2(26,-26),a+Vector2(22,-14),a+Vector2(-7,15)]),IVORY)
			draw_line(a+Vector2(-23,0),a+Vector2(0,23),GOLD,4,true)
			draw_line(a+Vector2(-12,12),a+Vector2(-24,24),GOLD,6,true)
		elif i == 1:
			for x in [-20,0]:
				draw_polyline(PackedVector2Array([a+Vector2(x,-16),a+Vector2(x+17,0),a+Vector2(x,16)]),IVORY,5,true)
		elif i == 3:
			draw_line(a+Vector2(-14,17),a+Vector2(10,-7),IVORY,6,true)
			draw_line(a+Vector2(-3,-19),a+Vector2(22,6),GOLD,14,true)
		elif i == 4:
			draw_polyline(PackedVector2Array([a+Vector2(-15,-12),a+Vector2(0,-16),a+Vector2(15,-12),a+Vector2(12,6),a+Vector2(0,16),a+Vector2(-12,6),a+Vector2(-15,-12)]),IVORY,3,true)
			_diamond(a,6,GOLD)
		elif i == 5:
			draw_rect(Rect2(a+Vector2(-6,0),Vector2(12,17)),IVORY)
			_diamond(a+Vector2(0,-10),7,GOLD)
		else:
			_text("✚  " + str(_flasks),a+Vector2(0,10),24,Color("a5dec1"))
