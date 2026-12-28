extends Control

signal action(kind: String)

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
const INK := Color("0e0b11da")
const NAMES := ["Golpe", "Esquiva", "Cura"]
const KINDS := ["attack", "dodge", "heal"]
const RADII := [80.0, 64.0, 53.0]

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

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear_input()

func _process(_delta: float) -> void:
	if not _menu.is_empty():
		return
	var keys := Vector2(
		int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	movement = (keys + _stick).limit_length()
	if movement.length() < 0.1:
		movement = Vector2.ZERO

func _buttons() -> Array:
	return [size - Vector2(138, 187), size - Vector2(311, 108), size - Vector2(296, 269)]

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
		if _stick_id == id:
			_stick_id = -1
			_stick = Vector2.ZERO
	elif id == _stick_id or (not drag and point.distance_to(_center()) < 159 and _stick_id == -1):
		_stick_id = id
		_stick = ((point - _center()) / 74).limit_length()
	elif not drag:
		for i in 3:
			if point.distance_to(_buttons()[i]) <= RADII[i] + 10:
				_pressed[id] = i
				action.emit(KINDS[i])
				break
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
	elif event is InputEventScreenTouch:
		_pointer(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_pointer(event.index, event.position, true, true)
	elif event is InputEventMouseButton and event.device != -1:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_pointer(-2, event.position, event.pressed)
	elif event is InputEventMouseMotion and event.device != -1 and _stick_id == -2:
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
	_text("Derrote o Guardião do Eclipse.",Vector2(90,y+4),24,IVORY,false)
	var box := _start_rect()
	draw_rect(box,Color("411b1b"))
	draw_rect(box,GOLD,false,2)
	draw_rect(box.grow(-6),GOLD.darkened(.35),false,1)
	_text("ENTRAR NA ARENA" if _menu == "Voto de Cinzas" else "JOGAR DE NOVO",box.get_center()+Vector2(0,8),23)
	var mobile := OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	_text("Arraste o controle esquerdo para andar." if mobile else "WASD   Andar      J   Golpe      Espaço   Esquiva      E   Cura",Vector2(90,y+199),19,IVORY,false)
	_text("Esquive no instante do golpe para evitar o dano.",Vector2(90,y+231),19,GOLD,false)

func _draw() -> void:
	if not _menu.is_empty():
		_draw_menu()
		return
	_bar(Vector2(67,48),312,18,_hp,Color("bc303e"))
	_bar(Vector2(67,78),245,11,_energy,Color("458968"))
	var mid := size.x / 2
	_text("Guardião do Eclipse",Vector2(mid,49),23)
	_bar(Vector2(mid-202,68),404,13,_boss,Color("ae2838"))
	if not _warning.is_empty():
		_text(_warning,Vector2(mid,136),27,Color("ffb581"))
	var center := _center()
	draw_circle(center,110,Color("100d194f"))
	draw_circle(center,110,Color(GOLD,.65),false,2,true)
	for d in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		_diamond(center+d*99,6,GOLD)
	draw_circle(center+movement*74,43,INK)
	draw_circle(center+movement*74,43,GOLD,false,2,true)
	for i in 3:
		var p: Vector2 = _buttons()[i]
		var r: float = RADII[i]
		draw_circle(p,r,Color("643729ea") if i in _pressed.values() else INK)
		draw_circle(p,r,GOLD,false,2,true)
		draw_circle(p,r-6,Color(GOLD,.45),false,1,true)
		_text(NAMES[i],p+Vector2(0,27),20)
		var a := p - Vector2(0,15)
		if i == 0:
			draw_colored_polygon(PackedVector2Array([a+Vector2(-15,7),a+Vector2(14,-22),a+Vector2(26,-26),a+Vector2(22,-14),a+Vector2(-7,15)]),IVORY)
			draw_line(a+Vector2(-23,0),a+Vector2(0,23),GOLD,4,true)
			draw_line(a+Vector2(-12,12),a+Vector2(-24,24),GOLD,6,true)
		elif i == 1:
			for x in [-20,0]:
				draw_polyline(PackedVector2Array([a+Vector2(x,-16),a+Vector2(x+17,0),a+Vector2(x,16)]),IVORY,5,true)
		else:
			_text("✚  " + str(_flasks),a+Vector2(0,10),24,Color("a5dec1"))
